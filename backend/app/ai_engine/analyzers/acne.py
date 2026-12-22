import logging
from typing import Any, Optional

import cv2
import numpy as np

from app.ai_engine.model_loader import get_onnx_session, load_model_config
from app.core.config import ACNE_CONFIG_PATH, ACNE_ONNX_PATH
from app.utils.image_processing import clamp

logger = logging.getLogger("carein.acne")


def _preprocess_yolo(face_rgb: np.ndarray, input_size: int) -> np.ndarray:
    """Resize & normalize RGB image to NCHW float32 [0, 1] for YOLOv8 ONNX."""
    resized = cv2.resize(face_rgb, (input_size, input_size), interpolation=cv2.INTER_LINEAR)
    blob = resized.astype(np.float32) / 255.0
    blob = np.transpose(blob, (2, 0, 1))  # HWC -> CHW
    return np.expand_dims(blob, axis=0)


def predict_acne_onnx(face_rgb: np.ndarray) -> Optional[dict[str, Any]]:
    """
    Deteksi jerawat menggunakan model YOLOv8n ONNX via ONNX Runtime (CPU).
    Mengembalikan dict hasil atau None jika acne.onnx belum tersedia.
    """
    session = get_onnx_session("acne", ACNE_ONNX_PATH)
    if session is None:
        return None

    cfg = load_model_config("acne", ACNE_CONFIG_PATH)
    input_size = int(cfg.get("input_size", 640))
    conf_thres = float(cfg.get("conf_threshold", 0.25))
    iou_thres = float(cfg.get("iou_threshold", 0.45))
    max_spots = float(cfg.get("max_spots_for_100", 15))
    max_cov = float(cfg.get("max_coverage_for_100", 0.20))

    input_name = session.get_inputs()[0].name
    blob = _preprocess_yolo(face_rgb, input_size)
    outputs = session.run(None, {input_name: blob})
    preds = outputs[0]

    # Normalize YOLOv8 output shape -> (N, 4 + num_classes)
    if preds.ndim == 3:
        preds = preds[0]
    if preds.shape[0] < preds.shape[1]:
        preds = preds.T

    boxes_xywh = []
    scores = []
    for row in preds:
        class_scores = row[4:]
        conf = float(np.max(class_scores))
        if conf >= conf_thres:
            cx, cy, bw, bh = row[:4]
            boxes_xywh.append([float(cx - bw / 2), float(cy - bh / 2), float(bw), float(bh)])
            scores.append(conf)

    if not boxes_xywh:
        return {"score": clamp(10.0), "detections": 0, "coverage": 0.0, "engine": "YOLOv8n-ONNX", "source": "onnx"}

    indices = cv2.dnn.NMSBoxes(boxes_xywh, scores, conf_thres, iou_thres)
    flat_idx = indices.flatten().tolist() if len(indices) > 0 else []
    n_det = len(flat_idx)
    if n_det == 0:
        return {"score": clamp(10.0), "detections": 0, "coverage": 0.0, "engine": "YOLOv8n-ONNX", "source": "onnx"}

    total_box_area = sum(boxes_xywh[i][2] * boxes_xywh[i][3] for i in flat_idx)
    coverage = min(total_box_area / float(input_size * input_size), 1.0)
    count_score = min(n_det / max_spots, 1.0)
    area_score = min(coverage / max_cov, 1.0)
    acne_score = clamp((count_score * 0.60 + area_score * 0.40) * 100.0)

    logger.info(f"[YOLOv8n-ONNX] detections={n_det}, coverage={coverage:.3f}, score={acne_score:.1f}")
    return {"score": acne_score, "detections": n_det, "coverage": coverage, "engine": "YOLOv8n-ONNX", "source": "onnx"}


def _detect_acne_opencv_fallback(face_rgb: np.ndarray) -> float:
    """Fallback OpenCV HSV Color Segmentation + Connected Components jika acne.onnx belum ada."""
    h, w = face_rgb.shape[:2]
    total_pixels = h * w
    img_bgr = cv2.cvtColor(face_rgb, cv2.COLOR_RGB2BGR)
    hsv = cv2.cvtColor(img_bgr, cv2.COLOR_BGR2HSV)

    mask1 = cv2.inRange(hsv, np.array([0, 50, 50]), np.array([10, 255, 255]))
    mask2 = cv2.inRange(hsv, np.array([165, 50, 50]), np.array([180, 255, 255]))
    mask_red = cv2.bitwise_or(mask1, mask2)

    kernel = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5))
    mask_red = cv2.morphologyEx(mask_red, cv2.MORPH_OPEN, kernel, iterations=2)
    mask_red = cv2.morphologyEx(mask_red, cv2.MORPH_CLOSE, kernel, iterations=2)
    red_pixel_ratio = np.count_nonzero(mask_red) / total_pixels

    gray = cv2.cvtColor(img_bgr, cv2.COLOR_BGR2GRAY)
    blurred = cv2.GaussianBlur(gray, (7, 7), sigmaX=3.5)
    threshold_val = float(np.mean(blurred)) - 0.6 * float(np.std(blurred))
    _, binary = cv2.threshold(blurred, int(threshold_val), 255, cv2.THRESH_BINARY_INV)
    acne_mask = cv2.bitwise_and(binary, mask_red)

    min_area = max(15, int(total_pixels * 0.0002))
    max_area = max(450, int(total_pixels * 0.006))
    num_labels, _, stats, _ = cv2.connectedComponentsWithStats(acne_mask, connectivity=8)
    blob_count = sum(
        1 for i in range(1, num_labels) if min_area <= stats[i, cv2.CC_STAT_AREA] <= max_area
    )

    if blob_count == 0 and red_pixel_ratio < 0.003:
        acne_score = 8.0 + (red_pixel_ratio / 0.003) * 10.0
    else:
        blob_score = min(blob_count / 12.0, 1.0)
        red_score = min(red_pixel_ratio / 0.04, 1.0)
        acne_score = (red_score * 0.50 + blob_score * 0.50) * 100
    return clamp(acne_score)


def analyze_acne(face_rgb: np.ndarray) -> dict[str, Any]:
    """Jalankan YOLOv8n ONNX terlebih dahulu; fallback otomatis ke OpenCV jika belum ada."""
    onnx_res = predict_acne_onnx(face_rgb)
    if onnx_res is not None:
        return onnx_res
    return {
        "score": _detect_acne_opencv_fallback(face_rgb),
        "engine": "HSV+Blob",
        "source": "opencv_fallback",
    }
