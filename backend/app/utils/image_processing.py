import io
import cv2
import numpy as np
from PIL import Image, ImageOps

from app.core.config import MAX_IMAGE_DIM, MIN_SKIN_RATIO


def clamp(value: float, lo: float = 0.0, hi: float = 100.0) -> float:
    return float(max(lo, min(hi, float(value))))


def level_label(value: float) -> str:
    if value < 35:
        return "Low"
    if value < 65:
        return "Moderate"
    return "High"


def load_image_from_bytes(data: bytes) -> np.ndarray:
    """Baca gambar dari bytes via PIL -> array RGB uint8 (maks 800px)."""
    # Foto HP sering disimpan miring dengan penanda EXIF, jadi tegakkan dulu.
    pil_img = ImageOps.exif_transpose(Image.open(io.BytesIO(data))).convert("RGB")
    w, h = pil_img.size
    scale = min(MAX_IMAGE_DIM / w, MAX_IMAGE_DIM / h, 1.0)
    if scale < 1.0:
        pil_img = pil_img.resize((int(w * scale), int(h * scale)), Image.LANCZOS)
    return np.array(pil_img, dtype=np.uint8)


def detect_face_region(img_rgb: np.ndarray) -> np.ndarray:
    """Deteksi dan crop ROI wajah memakai OpenCV Haar Cascade (fallback: 60% tengah)."""
    h, w = img_rgb.shape[:2]
    gray = cv2.cvtColor(img_rgb, cv2.COLOR_RGB2GRAY)

    cascade_path = cv2.data.haarcascades + "haarcascade_frontalface_default.xml"
    face_cascade = cv2.CascadeClassifier(cascade_path)
    faces = face_cascade.detectMultiScale(
        gray, scaleFactor=1.1, minNeighbors=5, minSize=(int(w * 0.15), int(h * 0.15))
    )
    if len(faces) > 0:
        x, y, fw, fh = max(faces, key=lambda b: b[2] * b[3])
        pad_x, pad_y = int(fw * 0.08), int(fh * 0.08)
        x1, y1 = max(0, x - pad_x), max(0, y - pad_y)
        x2, y2 = min(w, x + fw + pad_x), min(h, y + fh + pad_y)
        return img_rgb[y1:y2, x1:x2]

    # Fallback: crop 60% bagian tengah wajah
    x1, x2 = int(w * 0.20), int(w * 0.80)
    y1, y2 = int(h * 0.15), int(h * 0.85)
    return img_rgb[y1:y2, x1:x2]


class FaceNotFoundError(ValueError):
    """Foto tidak memuat wajah atau kulit yang cukup untuk dianalisis."""


def _skin_ratio(img_rgb: np.ndarray) -> float:
    """Porsi piksel berwarna kulit pada bagian tengah foto."""
    h, w = img_rgb.shape[:2]
    center = img_rgb[int(h * 0.2):int(h * 0.8), int(w * 0.2):int(w * 0.8)]
    ycrcb = cv2.cvtColor(center, cv2.COLOR_RGB2YCrCb)
    skin = cv2.inRange(ycrcb, np.array([25, 133, 77]), np.array([255, 185, 135]))
    return np.count_nonzero(skin) / skin.size


def _has_face(img_rgb: np.ndarray) -> bool:
    gray = cv2.equalizeHist(cv2.cvtColor(img_rgb, cv2.COLOR_RGB2GRAY))
    h, w = gray.shape
    min_size = (int(w * 0.15), int(h * 0.15))
    for name in ("frontalface_default", "frontalface_alt2", "profileface"):
        cascade = cv2.CascadeClassifier(f"{cv2.data.haarcascades}haarcascade_{name}.xml")
        for view in (gray, cv2.flip(gray, 1)) if name == "profileface" else (gray,):
            if len(cascade.detectMultiScale(view, scaleFactor=1.1, minNeighbors=5, minSize=min_size)):
                return True
    return False


def ensure_face(img_rgb: np.ndarray) -> None:
    """
    Tolak foto yang jelas bukan wajah. Haar Cascade sering melewatkan wajah yang difoto
    sangat dekat atau dari samping, jadi foto yang didominasi warna kulit tetap diterima.
    """
    skin = _skin_ratio(img_rgb)
    if skin >= MIN_SKIN_RATIO or (skin >= 0.05 and _has_face(img_rgb)):
        return
    raise FaceNotFoundError("Wajah tidak terdeteksi. Ambil foto wajah dari depan dengan cahaya cukup.")
