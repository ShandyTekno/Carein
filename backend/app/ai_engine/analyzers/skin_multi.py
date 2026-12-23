import logging
from typing import Any, Optional

import cv2
import numpy as np

from app.ai_engine.model_loader import get_onnx_session, load_model_config
from app.core.config import SKIN_CONFIG_PATH, SKIN_ONNX_PATH
from app.utils.image_processing import clamp

logger = logging.getLogger("carein.skin_multi")


def _preprocess_skin(face_rgb: np.ndarray, size: int, norm: str, mean: list[float], std: list[float]) -> np.ndarray:
    resized = cv2.resize(face_rgb, (size, size), interpolation=cv2.INTER_LINEAR)
    arr = resized.astype(np.float32) / 255.0
    if norm == "imagenet":
        arr = (arr - np.array(mean, dtype=np.float32)) / np.array(std, dtype=np.float32)
    arr = np.transpose(arr, (2, 0, 1))
    return np.expand_dims(arr, axis=0)


def predict_skin_6param_onnx(face_rgb: np.ndarray) -> Optional[dict[str, Any]]:
    """
    Jalankan inferensi 1 model ONNX (skin.onnx) untuk 6 parameter sekaligus:
    Input: images [1, 3, 384, 384] float32
    Output: scores [1, 6] float32
    """
    session = get_onnx_session("skin", SKIN_ONNX_PATH)
    if session is None:
        return None

    cfg = load_model_config("skin", SKIN_CONFIG_PATH)
    size = int(cfg.get("input_size", 384))
    norm = str(cfg.get("normalization", "imagenet")).lower()
    mean = cfg.get("mean", [0.485, 0.456, 0.406])
    std = cfg.get("std", [0.229, 0.224, 0.225])
    order = cfg.get("output_order", ["acne", "oiliness", "dullness", "dark_spot", "redness", "texture"])
    auto_scale = bool(cfg.get("auto_scale_unit_to_100", True))

    input_name = session.get_inputs()[0].name
    blob = _preprocess_skin(face_rgb, size, norm, mean, std)
    outputs = session.run(None, {input_name: blob})
    raw = np.squeeze(outputs[0]).astype(np.float64)

    # Jika output berada di rentang 0..1, skalakan ke 0..100
    if auto_scale and np.max(np.abs(raw)) <= 1.5 and np.min(raw) >= 0.0:
        raw = raw * 100.0

    scores = {}
    for idx, key in enumerate(order):
        if idx < len(raw):
            scores[key] = round(clamp(float(raw[idx])), 1)

    logger.info(f"[Skin-6Param-ONNX] scores={scores}")
    return {
        "scores": scores,
        "engine": cfg.get("model_name", "Carein Unified 6-Param ONNX"),
        "source": "onnx",
    }
