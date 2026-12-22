import cv2
import numpy as np

from app.utils.image_processing import clamp


def analyze_dullness(face_rgb: np.ndarray) -> float:
    img_bgr = cv2.cvtColor(face_rgb, cv2.COLOR_RGB2BGR)
    hsv = cv2.cvtColor(img_bgr, cv2.COLOR_BGR2HSV).astype(np.float32)
    lab = cv2.cvtColor(img_bgr, cv2.COLOR_BGR2LAB).astype(np.float32)

    mean_v = float(np.mean(hsv[:, :, 2])) / 255.0
    mean_s = float(np.mean(hsv[:, :, 1])) / 255.0
    mean_l = float(np.mean(lab[:, :, 0])) / 255.0

    brightness_dull = max(0.0, 0.70 - mean_v) / 0.70
    saturation_dull = max(0.0, 0.50 - mean_s) / 0.50
    luminance_dull = max(0.0, 0.65 - mean_l) / 0.65
    return clamp((brightness_dull * 0.40 + saturation_dull * 0.30 + luminance_dull * 0.30) * 100)


def analyze_dark_spots(face_rgb: np.ndarray) -> float:
    img_bgr = cv2.cvtColor(face_rgb, cv2.COLOR_RGB2BGR)
    lab = cv2.cvtColor(img_bgr, cv2.COLOR_BGR2LAB)
    l_channel = lab[:, :, 0]
    total_pixels = l_channel.shape[0] * l_channel.shape[1]

    blurred = cv2.GaussianBlur(l_channel, (9, 9), sigmaX=4.5)
    thresh = cv2.adaptiveThreshold(
        blurred, 255, cv2.ADAPTIVE_THRESH_GAUSSIAN_C, cv2.THRESH_BINARY_INV, blockSize=31, C=12
    )
    kernel = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (3, 3))
    thresh = cv2.morphologyEx(thresh, cv2.MORPH_OPEN, kernel, iterations=1)
    dark_ratio = np.count_nonzero(thresh) / total_pixels
    return clamp(min(dark_ratio / 0.12, 1.0) * 100)


def analyze_redness(face_rgb: np.ndarray) -> float:
    img_bgr = cv2.cvtColor(face_rgb, cv2.COLOR_RGB2BGR)
    img_f = face_rgb.astype(np.float32)
    r, g, b = img_f[:, :, 0], img_f[:, :, 1], img_f[:, :, 2]

    with np.errstate(divide="ignore", invalid="ignore"):
        redness_index = np.where((g + b) > 0, (r - (g + b) / 2) / np.maximum(r, 1), 0)
    ei_score = float(np.mean(np.clip(redness_index, 0, 1)))

    hsv = cv2.cvtColor(img_bgr, cv2.COLOR_BGR2HSV)
    mask_r1 = cv2.inRange(hsv, np.array([0, 70, 70]), np.array([7, 255, 255]))
    mask_r2 = cv2.inRange(hsv, np.array([170, 70, 70]), np.array([180, 255, 255]))
    mask_red = cv2.bitwise_or(mask_r1, mask_r2)
    hsv_red_ratio = float(np.count_nonzero(mask_red)) / (hsv.shape[0] * hsv.shape[1])

    ei_cal = max(0.0, ei_score - 0.08) / 0.18
    red_cal = max(0.0, hsv_red_ratio) / 0.06
    combined = ei_cal * 0.60 + min(red_cal, 1.0) * 0.40
    return clamp(10.0 + min(combined, 1.0) * 85.0)


def analyze_oiliness(face_rgb: np.ndarray) -> float:
    img_bgr = cv2.cvtColor(face_rgb, cv2.COLOR_RGB2BGR)
    gray = cv2.cvtColor(img_bgr, cv2.COLOR_BGR2GRAY)
    highlight_ratio = float((gray > 220).sum()) / gray.size

    hsv = cv2.cvtColor(img_bgr, cv2.COLOR_BGR2HSV).astype(np.float32)
    mask_glare = ((hsv[:, :, 2] > 200) & (hsv[:, :, 1] < 60)).astype(np.uint8)
    glare_ratio = float(np.count_nonzero(mask_glare)) / mask_glare.size

    combined = highlight_ratio * 0.60 + glare_ratio * 0.40
    return clamp(min(combined / 0.08, 1.0) * 100)


def _lbp_numpy(gray: np.ndarray, radius: int = 2, n_points: int = 16) -> np.ndarray:
    h, w = gray.shape
    gray_f = gray.astype(np.float64)
    lbp = np.zeros((h, w), dtype=np.uint32)
    for i in range(n_points):
        angle = 2 * np.pi * i / n_points
        yi, xi = -radius * np.sin(angle), radius * np.cos(angle)
        yi0, yi1 = int(np.floor(yi)), int(np.ceil(yi))
        xi0, xi1 = int(np.floor(xi)), int(np.ceil(xi))
        dy, dx = yi - yi0, xi - xi0
        neighbor = (
            (1 - dy) * (1 - dx) * np.roll(np.roll(gray_f, yi0, axis=0), xi0, axis=1)
            + (1 - dy) * dx * np.roll(np.roll(gray_f, yi0, axis=0), xi1, axis=1)
            + dy * (1 - dx) * np.roll(np.roll(gray_f, yi1, axis=0), xi0, axis=1)
            + dy * dx * np.roll(np.roll(gray_f, yi1, axis=0), xi1, axis=1)
        )
        lbp |= ((neighbor >= gray_f).astype(np.uint32) << np.uint32(i))
    return lbp


def analyze_texture(face_rgb: np.ndarray) -> float:
    img_bgr = cv2.cvtColor(face_rgb, cv2.COLOR_RGB2BGR)
    gray = cv2.cvtColor(img_bgr, cv2.COLOR_BGR2GRAY)
    blurred = cv2.GaussianBlur(gray, (5, 5), sigmaX=1.5)

    lbp = _lbp_numpy(blurred, radius=2, n_points=16)
    hist = np.bincount(lbp.flatten(), minlength=256).astype(np.float64)
    hist_norm = hist / (hist.sum() + 1e-10)
    entropy = -np.sum(hist_norm[hist_norm > 0] * np.log2(hist_norm[hist_norm > 0] + 1e-10))
    entropy_norm = clamp((entropy - 4.5) / 2.8, 0.0, 1.0)

    lap_var = float(np.var(cv2.Laplacian(blurred, cv2.CV_64F)))
    lap_norm = clamp((lap_var - 80.0) / 1400.0, 0.0, 1.0)
    return clamp(10.0 + (entropy_norm * 0.70 + lap_norm * 0.30) * 85.0)
