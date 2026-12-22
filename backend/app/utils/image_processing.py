import io
import cv2
import numpy as np
from PIL import Image

from app.core.config import MAX_IMAGE_DIM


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
    pil_img = Image.open(io.BytesIO(data)).convert("RGB")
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
