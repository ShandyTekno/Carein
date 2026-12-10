import io
import os
import logging
import numpy as np
from collections import deque
from pathlib import Path

import cv2
from fastapi import FastAPI, UploadFile, File, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from PIL import Image

logger = logging.getLogger("carein")

# ─────────────────────────────────────────────────────────────────────────────
# YOLO — Lazy-load YOLOv8 untuk deteksi jerawat
# Dijalankan hanya jika 'ultralytics' sudah di-install dan model tersedia.
# Jika tidak ada, otomatis fallback ke HSV+Blob Detection.
# ─────────────────────────────────────────────────────────────────────────────

_yolo_model = None
_YOLO_MODEL_PATH = Path(__file__).parent / "models" / "acne_yolov8n.pt"
_YOLO_ENABLED = False

def _try_load_yolo():
    """Coba muat model YOLO saat startup. Gagal = fallback otomatis."""
    global _yolo_model, _YOLO_ENABLED
    try:
        from ultralytics import YOLO  # noqa
        if _YOLO_MODEL_PATH.exists():
            _yolo_model = YOLO(str(_YOLO_MODEL_PATH))
            _YOLO_ENABLED = True
            logger.info(f"✅ YOLO model loaded: {_YOLO_MODEL_PATH}")
        else:
            logger.info(
                f"ℹ️  YOLO model tidak ditemukan di {_YOLO_MODEL_PATH}. "
                "Acne detection menggunakan HSV+Blob fallback."
            )
    except ImportError:
        logger.info(
            "ℹ️  ultralytics tidak terinstall. "
            "Jalankan: pip install ultralytics  untuk mengaktifkan YOLO acne detection."
        )

_try_load_yolo()

# ─────────────────────────────────────────────────────────────────────────────
# Inisialisasi FastAPI
# ─────────────────────────────────────────────────────────────────────────────

app = FastAPI(
    title="Carein API",
    description="API Backend analisis kondisi kulit wajah — Carein",
    version="4.0.0",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


# ─────────────────────────────────────────────────────────────────────────────
# Utilitas dasar
# ─────────────────────────────────────────────────────────────────────────────

def _clamp(value: float, lo: float = 0.0, hi: float = 100.0) -> float:
    return float(max(lo, min(hi, float(value))))


def _level(value: float) -> str:
    """Konversi nilai 0–100 ke level teks."""
    if value < 35:
        return "Low"
    elif value < 65:
        return "Moderate"
    else:
        return "High"


def _load_image_from_bytes(data: bytes) -> np.ndarray:
    """Baca gambar dari bytes via PIL → array RGB uint8 (maks 800px)."""
    pil_img = Image.open(io.BytesIO(data)).convert("RGB")
    max_dim = 800
    w, h = pil_img.size
    scale = min(max_dim / w, max_dim / h, 1.0)
    if scale < 1.0:
        pil_img = pil_img.resize((int(w * scale), int(h * scale)), Image.LANCZOS)
    return np.array(pil_img, dtype=np.uint8)


# ─────────────────────────────────────────────────────────────────────────────
# Primitive image processing helpers (pure NumPy — tanpa OpenCV external)
# ─────────────────────────────────────────────────────────────────────────────

def _to_grayscale(img_rgb: np.ndarray) -> np.ndarray:
    return (0.299 * img_rgb[:, :, 0] + 0.587 * img_rgb[:, :, 1] + 0.114 * img_rgb[:, :, 2]).astype(np.uint8)


def _rgb_to_hsv(img_rgb: np.ndarray) -> np.ndarray:
    """Konversi RGB ke HSV format OpenCV-style (H:0-180, S:0-255, V:0-255)."""
    img_f = img_rgb.astype(np.float32) / 255.0
    r, g, b = img_f[:, :, 0], img_f[:, :, 1], img_f[:, :, 2]
    maxc = np.maximum(np.maximum(r, g), b)
    minc = np.minimum(np.minimum(r, g), b)
    delta = maxc - minc
    v = maxc
    s = np.where(maxc > 0, delta / maxc, 0.0)
    h = np.zeros_like(r)
    mask = delta > 0
    mr = mask & (maxc == r)
    h[mr] = (60.0 * ((g[mr] - b[mr]) / delta[mr])) % 360.0
    mg = mask & (maxc == g) & ~mr
    h[mg] = 60.0 * ((b[mg] - r[mg]) / delta[mg] + 2.0)
    mb = mask & ~mr & ~mg
    h[mb] = 60.0 * ((r[mb] - g[mb]) / delta[mb] + 4.0)
    h = h % 360.0
    return np.stack([h / 2.0, s * 255.0, v * 255.0], axis=2).astype(np.uint8)


def _in_range(arr: np.ndarray, lower: np.ndarray, upper: np.ndarray) -> np.ndarray:
    mask = np.ones(arr.shape[:2], dtype=bool)
    for c in range(arr.shape[2]):
        mask &= (arr[:, :, c] >= lower[c]) & (arr[:, :, c] <= upper[c])
    return mask.astype(np.uint8) * 255


def _gaussian_blur(img: np.ndarray, sigma: float) -> np.ndarray:
    size = max(3, int(6 * sigma + 1))
    if size % 2 == 0:
        size += 1
    x = np.arange(size, dtype=np.float32) - size // 2
    kernel = np.exp(-x ** 2 / (2 * sigma ** 2)).astype(np.float32)
    kernel /= kernel.sum()
    img_f = img.astype(np.float32)
    result = np.apply_along_axis(lambda row: np.convolve(row, kernel, mode='same'), 1, img_f)
    result = np.apply_along_axis(lambda col: np.convolve(col, kernel, mode='same'), 0, result)
    return result


def _dilate(mask: np.ndarray, size: int) -> np.ndarray:
    half = size // 2
    binary = mask.astype(bool)
    h, w = binary.shape
    padded = np.pad(binary, half, mode='constant', constant_values=False)
    result = np.zeros((h, w), dtype=bool)
    for di in range(size):
        for dj in range(size):
            result |= padded[di:di + h, dj:dj + w]
    return result.astype(np.uint8) * 255


def _erode(mask: np.ndarray, size: int) -> np.ndarray:
    half = size // 2
    binary = mask.astype(bool)
    h, w = binary.shape
    padded = np.pad(binary, half, mode='constant', constant_values=True)
    result = np.ones((h, w), dtype=bool)
    for di in range(size):
        for dj in range(size):
            result &= padded[di:di + h, dj:dj + w]
    return result.astype(np.uint8) * 255


def _morph_open(mask: np.ndarray, size: int = 5) -> np.ndarray:
    return _dilate(_erode(mask, size), size)


def _morph_close(mask: np.ndarray, size: int = 5) -> np.ndarray:
    return _erode(_dilate(mask, size), size)


def _adaptive_threshold(gray: np.ndarray, block_size: int = 31, C: int = 15) -> np.ndarray:
    gray_f = gray.astype(np.float32)
    pad = block_size // 2
    padded = np.pad(gray_f, pad, mode='reflect')
    integral = padded.cumsum(axis=0).cumsum(axis=1)
    h, w = gray.shape
    bs = block_size
    local_sum = (
        integral[bs:bs + h, bs:bs + w]
        - integral[:h, bs:bs + w]
        - integral[bs:bs + h, :w]
        + integral[:h, :w]
    )
    local_mean = local_sum / (bs * bs)
    return (gray_f < local_mean - C).astype(np.uint8) * 255


def _count_blobs(binary: np.ndarray, min_area: int, max_area: int) -> int:
    h, w = binary.shape
    visited = np.zeros((h, w), dtype=bool)
    binary_bool = binary.astype(bool)
    blob_count = 0
    ys, xs = np.where(binary_bool)
    for start_idx in range(len(ys)):
        i, j = int(ys[start_idx]), int(xs[start_idx])
        if visited[i, j]:
            continue
        queue = deque([(i, j)])
        visited[i, j] = True
        area = 0
        while queue:
            ci, cj = queue.popleft()
            area += 1
            for di, dj in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                ni, nj = ci + di, cj + dj
                if 0 <= ni < h and 0 <= nj < w and binary_bool[ni, nj] and not visited[ni, nj]:
                    visited[ni, nj] = True
                    queue.append((ni, nj))
        if min_area <= area <= max_area:
            blob_count += 1
    return blob_count


# ─────────────────────────────────────────────────────────────────────────────
# Face region
# ─────────────────────────────────────────────────────────────────────────────

def _detect_face_region(img_rgb: np.ndarray) -> np.ndarray:
    """Potong area wajah jika terdeteksi agar background/baju tidak mengotori analisis."""
    try:
        if hasattr(cv2, "CascadeClassifier") and hasattr(cv2, "data"):
            cascade_path = cv2.data.haarcascades + "haarcascade_frontalface_default.xml"
            face_cascade = cv2.CascadeClassifier(cascade_path)
            gray = cv2.cvtColor(img_rgb, cv2.COLOR_RGB2GRAY)
            faces = face_cascade.detectMultiScale(
                gray, scaleFactor=1.1, minNeighbors=4, minSize=(100, 100)
            )
            if len(faces) > 0:
                faces = sorted(faces, key=lambda f: f[2] * f[3], reverse=True)
                x, y, w, h = faces[0]
                pad_x = int(w * 0.06)
                pad_y = int(h * 0.06)
                x1 = max(0, x - pad_x)
                y1 = max(0, y - pad_y)
                x2 = min(img_rgb.shape[1], x + w + pad_x)
                y2 = min(img_rgb.shape[0], y + h + pad_y)
                return img_rgb[y1:y2, x1:x2]
    except Exception as e:
        logger.warning(f"Face crop fallback: {e}")

    # Smart center-face crop fallback (aman untuk OpenCV 5.x tanpa CascadeClassifier)
    h, w = img_rgb.shape[:2]
    if h >= 120 and w >= 120:
        return img_rgb[int(h * 0.14):int(h * 0.86), int(w * 0.14):int(w * 0.86)]
    return img_rgb


# ─────────────────────────────────────────────────────────────────────────────
# Deteksi jerawat (Acne)
# ─────────────────────────────────────────────────────────────────────────────

def _detect_acne(face_rgb: np.ndarray) -> float:
    """
    Deteksi jerawat menggunakan pendekatan DUAL-ENGINE:

    ENGINE 1 — YOLOv8 Object Detection (jika model tersedia):
      Mendeteksi lokasi bounding-box setiap jerawat/pustul secara individual
      dengan akurasi tinggi berkat neural network yang dilatih khusus pada
      dataset medis jerawat.
      Model: acne_yolov8n.pt (YOLOv8 Nano, ringan ~6 MB)

    ENGINE 2 — HSV Color Segmentation + Blob Counting (fallback otomatis):
      Jika model YOLO belum tersedia, secara otomatis menggunakan pendekatan
      klasik Computer Vision:
        1. Segmentasi warna merah di ruang warna HSV
        2. Morphological Opening/Closing untuk menghilangkan noise
        3. BFS Connected Components untuk menghitung bintik jerawat
    """
    # ── ENGINE 1: YOLO Object Detection ──────────────────────────────────────
    if _YOLO_ENABLED and _yolo_model is not None:
        try:
            # Jalankan inferensi YOLO pada gambar (confidence threshold 0.25)
            results = _yolo_model.predict(
                source=face_rgb,
                conf=0.25,
                iou=0.45,
                verbose=False,
            )
            h, w = face_rgb.shape[:2]
            total_area = h * w

            if results and len(results) > 0 and results[0].boxes is not None:
                boxes = results[0].boxes
                n_detections = len(boxes)
                if n_detections == 0:
                    return _clamp(10.0)  # tidak ada jerawat terdeteksi

                # Hitung total area coverage bounding box jerawat
                xyxy = boxes.xyxy.cpu().numpy() if hasattr(boxes.xyxy, 'cpu') else boxes.xyxy
                total_box_area = sum(
                    (x2 - x1) * (y2 - y1) for x1, y1, x2, y2 in xyxy
                )
                coverage_ratio = min(total_box_area / total_area, 1.0)

                # Skor gabungan: jumlah deteksi + coverage area
                count_score = min(n_detections / 15.0, 1.0)  # maks 15 bintik = 100%
                area_score = coverage_ratio / 0.20             # maks 20% coverage = 100%
                acne_score = (count_score * 0.60 + area_score * 0.40) * 100
                logger.info(f"[YOLO] Acne deteksi: {n_detections} bintik, coverage={coverage_ratio:.3f}, skor={acne_score:.1f}")
                return _clamp(acne_score)
            else:
                return _clamp(10.0)  # tidak ada jerawat
        except Exception as e:
            logger.warning(f"[YOLO] Inferensi gagal ({e}), fallback ke HSV Blob.")

    # ── ENGINE 2 (Fallback): HSV Color Segmentation + BFS Blob Counting ──────
    h, w = face_rgb.shape[:2]
    total_pixels = h * w

    # Konversi ke HSV menggunakan OpenCV (lebih akurat dari pure NumPy)
    img_bgr = cv2.cvtColor(face_rgb, cv2.COLOR_RGB2BGR)
    hsv = cv2.cvtColor(img_bgr, cv2.COLOR_BGR2HSV)

    # Merah di HSV terbagi dua rentang (0-10 dan 170-180)
    mask1 = cv2.inRange(hsv, np.array([0, 50, 50]),   np.array([10, 255, 255]))
    mask2 = cv2.inRange(hsv, np.array([165, 50, 50]), np.array([180, 255, 255]))
    mask_red = cv2.bitwise_or(mask1, mask2)

    # Morphological cleaning dengan OpenCV (lebih cepat dan presisi)
    kernel = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5))
    mask_red = cv2.morphologyEx(mask_red, cv2.MORPH_OPEN,  kernel, iterations=2)
    mask_red = cv2.morphologyEx(mask_red, cv2.MORPH_CLOSE, kernel, iterations=2)

    red_pixel_ratio = np.count_nonzero(mask_red) / total_pixels

    # Blob counting pada area merah menggunakan OpenCV connectedComponents
    gray = cv2.cvtColor(img_bgr, cv2.COLOR_BGR2GRAY)
    blurred = cv2.GaussianBlur(gray, (7, 7), sigmaX=3.5)
    threshold_val = float(np.mean(blurred)) - 0.6 * float(np.std(blurred))
    _, binary = cv2.threshold(blurred, int(threshold_val), 255, cv2.THRESH_BINARY_INV)

    # Intersect binary dengan mask_red agar HANYA bintik merah jerawat yang dihitung
    acne_mask = cv2.bitwise_and(binary, mask_red)

    min_area = max(15, int(total_pixels * 0.0002))
    max_area = max(450, int(total_pixels * 0.006))
    num_labels, labels, stats, _ = cv2.connectedComponentsWithStats(acne_mask, connectivity=8)
    blob_count = sum(
        1 for i in range(1, num_labels)
        if min_area <= stats[i, cv2.CC_STAT_AREA] <= max_area
    )

    if blob_count == 0 and red_pixel_ratio < 0.003:
        acne_score = 8.0 + (red_pixel_ratio / 0.003) * 10.0
    else:
        blob_score = min(blob_count / 12.0, 1.0)
        red_score  = min(red_pixel_ratio / 0.04, 1.0)
        acne_score = (red_score * 0.50 + blob_score * 0.50) * 100
    logger.info(f"[HSV+Blob] Acne blobs={blob_count}, red_ratio={red_pixel_ratio:.4f}, skor={acne_score:.1f}")
    return _clamp(acne_score)


# ─────────────────────────────────────────────────────────────────────────────
# Deteksi keremangan kulit (Dullness) — Analisis HSV/LAB
# ─────────────────────────────────────────────────────────────────────────────

def _detect_dullness(face_rgb: np.ndarray) -> float:
    """Kulit kusam: kecerahan rendah + saturasi rendah menggunakan HSV dan LAB."""
    img_bgr = cv2.cvtColor(face_rgb, cv2.COLOR_RGB2BGR)
    hsv = cv2.cvtColor(img_bgr, cv2.COLOR_BGR2HSV).astype(np.float32)
    lab = cv2.cvtColor(img_bgr, cv2.COLOR_BGR2LAB).astype(np.float32)

    # Kecerahan dari channel V (HSV)
    mean_v   = float(np.mean(hsv[:, :, 2])) / 255.0
    # Saturasi dari channel S (HSV)
    mean_s   = float(np.mean(hsv[:, :, 1])) / 255.0
    # Luminance dari channel L (LAB, skala 0-100 dalam OpenCV dibagi 255 → 0-1)
    mean_l   = float(np.mean(lab[:, :, 0])) / 255.0

    brightness_dull = max(0.0, 0.70 - mean_v) / 0.70
    saturation_dull = max(0.0, 0.50 - mean_s) / 0.50
    luminance_dull  = max(0.0, 0.65 - mean_l) / 0.65

    return _clamp((brightness_dull * 0.40 + saturation_dull * 0.30 + luminance_dull * 0.30) * 100)


# ─────────────────────────────────────────────────────────────────────────────
# Deteksi bintik gelap (Dark Spots) — Image Segmentation + Analisis Warna
# ─────────────────────────────────────────────────────────────────────────────

def _detect_dark_spots(face_rgb: np.ndarray) -> float:
    """
    Dark Spots menggunakan Image Segmentation OpenCV:
    1. Konversi ke LAB (channel L untuk luminance lebih akurat dari grayscale)
    2. Gaussian Blur untuk mereduksi noise
    3. Adaptive Thresholding untuk menemukan area lebih gelap dari sekitarnya
    4. Morphological Opening untuk menyaring artefak kecil
    """
    img_bgr = cv2.cvtColor(face_rgb, cv2.COLOR_RGB2BGR)

    # Gunakan channel L dari LAB (lebih sensitif terhadap bintik hiperpigmentasi)
    lab = cv2.cvtColor(img_bgr, cv2.COLOR_BGR2LAB)
    l_channel = lab[:, :, 0]

    h, w = l_channel.shape
    total_pixels = h * w

    blurred = cv2.GaussianBlur(l_channel, (9, 9), sigmaX=4.5)

    # Adaptive threshold: temukan area yang lebih gelap dari rata-rata lokal
    thresh = cv2.adaptiveThreshold(
        blurred, 255,
        cv2.ADAPTIVE_THRESH_GAUSSIAN_C,
        cv2.THRESH_BINARY_INV,
        blockSize=31, C=12,
    )

    # Bersihkan noise kecil
    kernel = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (3, 3))
    thresh = cv2.morphologyEx(thresh, cv2.MORPH_OPEN, kernel, iterations=1)

    dark_ratio = np.count_nonzero(thresh) / total_pixels
    return _clamp(min(dark_ratio / 0.12, 1.0) * 100)


# ─────────────────────────────────────────────────────────────────────────────
# Deteksi kemerahan (Redness) — Analisis RGB + HSV
# ─────────────────────────────────────────────────────────────────────────────

def _detect_redness(face_rgb: np.ndarray) -> float:
    """
    Kemerahan difus (erythema/inflamasi) menggunakan dual analisis:
    1. Erythema Index di atas baseline warna kulit normal
    2. Validasi area merah pekat dari ruang warna HSV
    """
    img_bgr = cv2.cvtColor(face_rgb, cv2.COLOR_RGB2BGR)
    img_f   = face_rgb.astype(np.float32)
    r, g, b = img_f[:, :, 0], img_f[:, :, 1], img_f[:, :, 2]

    # Erythema Index (Dawson formula)
    with np.errstate(divide='ignore', invalid='ignore'):
        redness_index = np.where(
            (g + b) > 0,
            (r - (g + b) / 2) / np.maximum(r, 1),
            0,
        )
    ei_score = float(np.mean(np.clip(redness_index, 0, 1)))

    # Kemerahan inflamasi di HSV (bukan warna kulit alami yang bernilai H 8-25)
    hsv = cv2.cvtColor(img_bgr, cv2.COLOR_BGR2HSV)
    h_pix, w_pix = hsv.shape[:2]
    mask_r1 = cv2.inRange(hsv, np.array([0, 70, 70]),   np.array([7, 255, 255]))
    mask_r2 = cv2.inRange(hsv, np.array([170, 70, 70]), np.array([180, 255, 255]))
    mask_red = cv2.bitwise_or(mask_r1, mask_r2)
    hsv_red_ratio = float(np.count_nonzero(mask_red)) / (h_pix * w_pix)

    # Kalibrasi: kulit normal memiliki baseline ei_score ~0.08-0.14
    ei_calibrated = max(0.0, ei_score - 0.08) / 0.18
    red_calibrated = max(0.0, hsv_red_ratio) / 0.06

    combined = (ei_calibrated * 0.60 + min(red_calibrated, 1.0) * 0.40)
    score = 10.0 + min(combined, 1.0) * 85.0
    return _clamp(score)


# ─────────────────────────────────────────────────────────────────────────────
# Deteksi oiliness (Minyak) — OpenCV + Specular Highlight Analysis
# ─────────────────────────────────────────────────────────────────────────────

def _detect_oiliness(face_rgb: np.ndarray) -> float:
    """
    Kulit berminyak terdeteksi dari:
    1. Specular highlights > 220 pada grayscale (pantulan cahaya berminyak)
    2. HSV Value channel yang sangat tinggi (kilap saturasi tinggi)
    """
    img_bgr = cv2.cvtColor(face_rgb, cv2.COLOR_RGB2BGR)
    gray    = cv2.cvtColor(img_bgr, cv2.COLOR_BGR2GRAY)

    # Metode 1: Highlight ratio > 220
    highlight_ratio = float((gray > 220).sum()) / gray.size

    # Metode 2: HSV — area dengan value sangat tinggi & saturation rendah (kilap)
    hsv = cv2.cvtColor(img_bgr, cv2.COLOR_BGR2HSV).astype(np.float32)
    # Kilap: V tinggi (>200) dan S rendah (<60) = sorotan cahaya specular
    mask_glare = ((hsv[:, :, 2] > 200) & (hsv[:, :, 1] < 60)).astype(np.uint8)
    glare_ratio = float(np.count_nonzero(mask_glare)) / mask_glare.size

    combined = highlight_ratio * 0.60 + glare_ratio * 0.40
    return _clamp(min(combined / 0.08, 1.0) * 100)


# ─────────────────────────────────────────────────────────────────────────────
# Deteksi tekstur (Texture Roughness) — OpenCV + LBP (Local Binary Patterns)
# ─────────────────────────────────────────────────────────────────────────────

def _lbp_numpy(gray: np.ndarray, radius: int = 1, n_points: int = 8) -> np.ndarray:
    """
    Local Binary Patterns (LBP) implementasi pure NumPy + OpenCV.

    Prinsip LBP:
    - Untuk setiap piksel tengah, bandingkan dengan n_points tetangga
      yang tersebar melingkar pada radius tertentu.
    - Jika nilai tetangga >= nilai tengah → bit = 1, lainnya bit = 0.
    - Bit-bit ini membentuk angka biner 8-bit (0–255) = kode LBP.
    - Kulit kasar (pori-pori besar, kerutan) → distribusi LBP lebih variatif.
    - Kulit halus → distribusi LBP lebih seragam (nilai mendekati 0 atau 255).
    """
    h, w = gray.shape
    gray_f = gray.astype(np.float64)
    lbp = np.zeros((h, w), dtype=np.uint32)

    # Offset koordinat n_points tetangga melingkar pada radius r
    for i in range(n_points):
        angle = 2 * np.pi * i / n_points
        # Koordinat tetangga (floating point)
        yi = -radius * np.sin(angle)
        xi =  radius * np.cos(angle)

        # Bilinear interpolation koordinat tetangga (akurat sub-pixel)
        yi0, yi1 = int(np.floor(yi)), int(np.ceil(yi))
        xi0, xi1 = int(np.floor(xi)), int(np.ceil(xi))
        dy, dx = yi - yi0, xi - xi0

        def _shift(r_off: int, c_off: int) -> np.ndarray:
            """Geser gambar lalu padding untuk tetap sama ukuran."""
            return np.roll(np.roll(gray_f, r_off, axis=0), c_off, axis=1)

        # Interpolasi bilinear dari empat piksel tetangga
        neighbor = (
            (1 - dy) * (1 - dx) * _shift(yi0, xi0) +
            (1 - dy) *      dx  * _shift(yi0, xi1) +
                 dy  * (1 - dx) * _shift(yi1, xi0) +
                 dy  *      dx  * _shift(yi1, xi1)
        )

        # Set bit ke-i pada LBP jika tetangga >= piksel tengah (aman NumPy 2.x)
        bit = (neighbor >= gray_f).astype(np.uint32) << np.uint32(i)
        lbp = lbp | bit

    return lbp


def _detect_texture(face_rgb: np.ndarray) -> float:
    """
    Texture Roughness menggunakan OpenCV + Local Binary Patterns (LBP):

    Langkah-langkah:
    1. Konversi ke grayscale dengan OpenCV
    2. Hitung LBP pada setiap piksel (radius=2, 16 tetangga)
    3. Buat histogram distribusi LBP (256 bin)
    4. Hitung entropy Shannon dari histogram LBP:
       - Entropy tinggi → tekstur kasar / variatif (pori besar, kerutan)
       - Entropy rendah → tekstur halus / seragam (kulit mulus)
    5. Kombinasikan dengan Laplacian Variance dari OpenCV untuk validasi
    """
    img_bgr = cv2.cvtColor(face_rgb, cv2.COLOR_RGB2BGR)
    gray    = cv2.cvtColor(img_bgr, cv2.COLOR_BGR2GRAY)

    # ── Langkah 1: Gaussian Blur ringan untuk mereduksi sensor noise ──────────
    blurred = cv2.GaussianBlur(gray, (5, 5), sigmaX=1.5)

    # ── Langkah 2: Hitung LBP (radius=2, 16 tetangga untuk detail lebih halus) ─
    lbp = _lbp_numpy(blurred, radius=2, n_points=16)

    # ── Langkah 3: Histogram LBP (256 bin, 0–255) ────────────────────────────
    hist = np.bincount(lbp.flatten(), minlength=256).astype(np.float64)
    hist_norm = hist / (hist.sum() + 1e-10)

    # ── Langkah 4: Shannon Entropy dari distribusi LBP ───────────────────────
    # Kalibrasi: kulit mulus ber-entropy ~4.6-5.4 bit, pori kasar & kerutan > 6.8 bit
    entropy = -np.sum(hist_norm[hist_norm > 0] * np.log2(hist_norm[hist_norm > 0] + 1e-10))
    entropy_normalized = _clamp((entropy - 4.5) / 2.8, 0.0, 1.0)

    # ── Langkah 5: Validasi dengan Laplacian Variance (OpenCV) ───────────────
    laplacian = cv2.Laplacian(blurred, cv2.CV_64F)
    lap_var = float(np.var(laplacian))
    lap_normalized = _clamp((lap_var - 80.0) / 1400.0, 0.0, 1.0)

    # Gabungkan: LBP entropy 70% + Laplacian 30%
    texture_score = 10.0 + (entropy_normalized * 0.70 + lap_normalized * 0.30) * 85.0
    logger.info(f"[LBP] entropy={entropy:.2f} bits (norm={entropy_normalized:.3f}), "
                f"lap_var={lap_var:.1f}, skor={texture_score:.1f}")
    return _clamp(texture_score)


# ─────────────────────────────────────────────────────────────────────────────
# Skin score & tipe kulit
# ─────────────────────────────────────────────────────────────────────────────

def _calculate_skin_score(acne: float, dullness: float, dark_spot: float,
                           redness: float, oiliness: float, texture: float) -> int:
    """Skin Score: 100 dikurangi rata-rata tertimbang semua metrik masalah."""
    weighted = (
        acne      * 0.28 +
        oiliness  * 0.16 +
        dullness  * 0.14 +
        dark_spot * 0.16 +
        redness   * 0.14 +
        texture   * 0.12
    )
    return max(35, min(96, round(100 - weighted)))


def _skin_type(oiliness: float, dullness: float) -> str:
    if oiliness >= 65:
        return "Oily"
    elif oiliness <= 30 and dullness >= 40:
        return "Dry"
    elif 30 < oiliness < 65:
        return "Combination"
    else:
        return "Normal"


# ─────────────────────────────────────────────────────────────────────────────
# Generate AI Insight
# ─────────────────────────────────────────────────────────────────────────────

def _generate_insight(skin_type: str, acne: float, oiliness: float,
                       dullness: float, dark_spot: float, redness: float) -> str:
    parts = []
    if acne >= 55:
        parts.append("terdeteksi jerawat aktif yang cukup signifikan")
    elif acne >= 30:
        parts.append("ada sedikit jerawat atau komedo")
    if oiliness >= 60:
        parts.append("kulit tampak cukup berminyak terutama di area T-zone")
    if dullness >= 50:
        parts.append("warna kulit terlihat kurang cerah dan kusam")
    if dark_spot >= 45:
        parts.append("terdapat bintik gelap atau bekas jerawat yang terlihat")
    if redness >= 45:
        parts.append("terdeteksi kemerahan di beberapa area wajah")

    if not parts:
        return (
            f"Kondisi kulit Anda ({skin_type.lower()}) secara keseluruhan terlihat baik. "
            "Pertahankan rutinitas perawatan dan jaga kelembapan kulit."
        )

    base = f"Analisis menunjukkan kulit {skin_type.lower()}: " + ", ".join(parts) + ". "
    tips = {
        "Oily":        "Gunakan pembersih berbasis salicylic acid dan hindari pelembap berbasis minyak.",
        "Dry":         "Prioritaskan hidrasi dengan ceramide dan hindari produk beralkohol tinggi.",
        "Combination": "Seimbangkan rutinitas dengan pembersih lembut dan pelembap ringan oil-free.",
        "Normal":      "Jaga rutinitas yang ada dan pertimbangkan sunscreen setiap pagi.",
    }
    return base + tips.get(skin_type, "")


# ─────────────────────────────────────────────────────────────────────────────
# Endpoint
# ─────────────────────────────────────────────────────────────────────────────

@app.get("/")
def read_root():
    yolo_status = "aktif ✅" if _YOLO_ENABLED else "fallback HSV ⚡"
    return {
        "status": "success",
        "message": f"Carein API v4.0 berjalan | Acne Engine: YOLO {yolo_status} | Texture Engine: LBP+Laplacian ✅"
    }


@app.get("/health")
def health_check():
    return {
        "status": "ok",
        "acne_engine": "YOLOv8" if _YOLO_ENABLED else "HSV+Blob",
        "texture_engine": "LBP+Laplacian (OpenCV)",
    }


@app.get("/engine-info")
def engine_info():
    """Informasi detail engine yang digunakan untuk setiap parameter."""
    return {
        "engines": {
            "acne":    "YOLOv8 Object Detection" if _YOLO_ENABLED else "HSV Segmentation + BFS Blob Detection",
            "oiliness": "OpenCV Specular Highlight Analysis (HSV V-channel)",
            "dullness": "OpenCV HSV + LAB Color Space Analysis",
            "dark_spot": "OpenCV Adaptive Thresholding + LAB Segmentation",
            "redness":  "RGB Erythema Index + HSV Color Validation",
            "texture":  "LBP (Local Binary Patterns) + Laplacian Variance (OpenCV)",
        },
        "yolo_model_path": str(_YOLO_MODEL_PATH),
        "yolo_model_exists": _YOLO_MODEL_PATH.exists(),
        "yolo_enabled": _YOLO_ENABLED,
    }


@app.post("/analyze")
async def analyze_face(file: UploadFile = File(...)):
    """
    Analisis kondisi kulit wajah dari foto yang diunggah.
    Mendeteksi 6 parameter: Jerawat (YOLO/HSV), Minyak, Kusam, Flek Hitam, Kemerahan, Tekstur (LBP).
    """
    try:
        contents = await file.read()
        if not contents or len(contents) == 0:
            raise HTTPException(status_code=400, detail="File foto kosong atau tidak ditemukan.")
        img_rgb = _load_image_from_bytes(contents)
    except Exception as e:
        raise HTTPException(status_code=422, detail=f"Gagal membaca format gambar: {e}")

    try:
        face_rgb = _detect_face_region(img_rgb)

        acne      = float(round(_detect_acne(face_rgb), 1))
        dullness  = float(round(_detect_dullness(face_rgb), 1))
        dark_spot = float(round(_detect_dark_spots(face_rgb), 1))
        redness   = float(round(_detect_redness(face_rgb), 1))
        oiliness  = float(round(_detect_oiliness(face_rgb), 1))
        texture   = float(round(_detect_texture(face_rgb), 1))

    except Exception as e:
        raise HTTPException(status_code=422, detail=f"Gagal memproses analisis gambar: {e}")

    skin_type_val = _skin_type(oiliness, dullness)
    score   = _calculate_skin_score(acne, dullness, dark_spot, redness, oiliness, texture)
    insight = _generate_insight(skin_type_val, acne, oiliness, dullness, dark_spot, redness)

    return {
        "status":  "success",
        "message": "Analisis berhasil",
        "acne_engine": "YOLOv8" if _YOLO_ENABLED else "HSV+Blob",
        "analysis": {
            "score":     score,
            "skin_type": skin_type_val,
            "acne":      acne,
            "dullness":  dullness,
            "dark_spot": dark_spot,
            "redness":   redness,
            "oiliness":  oiliness,
            "texture":   texture,
            "insight":   insight,
            "metrics": [
                {"label": "Acne (Jerawat)",              "value": acne,      "level": _level(acne)},
                {"label": "Oiliness (Minyak)",           "value": oiliness,  "level": _level(oiliness)},
                {"label": "Dullness (Kusam)",            "value": dullness,  "level": _level(dullness)},
                {"label": "Dark Spots (Flek Hitam)",     "value": dark_spot, "level": _level(dark_spot)},
                {"label": "Redness (Kemerahan)",         "value": redness,   "level": _level(redness)},
                {"label": "Texture Roughness (Tekstur)", "value": texture,   "level": _level(texture)},
            ],
        },
    }


if __name__ == "__main__":
    import uvicorn
    uvicorn.run("main:app", host="0.0.0.0", port=8000, reload=True)
