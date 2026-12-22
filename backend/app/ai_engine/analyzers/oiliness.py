import logging
from typing import Any, Optional

import cv2
import numpy as np

from app.ai_engine.analyzers.opencv_legacy import analyze_oiliness as _opencv_oiliness
from app.ai_engine.model_loader import get_onnx_session, load_model_config
from app.core.config import OILINESS_CONFIG_PATH, OILINESS_ONNX_PATH
from app.utils.image_processing import clamp

logger = logging.getLogger("carein.oiliness")

_SKIN_LABELS = {
    "dry": "Dry",
    "normal": "Normal",
    "combination": "Combination",
    "oily": "Oily",
}


def _softmax(logits: np.ndarray) -> np.ndarray:
    x = logits.astype(np.float64)
    e = np.exp(x - np.max(x))
    return e / np.sum(e)


def _preprocess_mobilenet(face_rgb: np.ndarray, size: int, mean: list[float], std: list[float]) -> np.ndarray:
    resized = cv2.resize(face_rgb, (size, size), interpolation=cv2.INTER_LINEAR)
    arr = resized.astype(np.float32) / 255.0
    mean_arr = np.array(mean, dtype=np.float32)
    std_arr = np.array(std, dtype=np.float32)
    arr = (arr - mean_arr) / std_arr
    arr = np.transpose(arr, (2, 0, 1))
    return np.expand_dims(arr, axis=0)


def predict_oiliness_onnx(face_rgb: np.ndarray) -> Optional[dict[str, Any]]:
    """
    Prediksi 4 kelas (dry, normal, combination, oily) dengan MobileNetV3-Small ONNX,
    lalu konversi ke skor oiliness 5-95 dan skin_type dominan.
    """
    session = get_onnx_session("oiliness", OILINESS_ONNX_PATH)
    if session is None:
        return None

    cfg = load_model_config("oiliness", OILINESS_CONFIG_PATH)
    input_size = int(cfg.get("input_size", 224))
    mean = cfg.get("mean", [0.485, 0.456, 0.406])
    std = cfg.get("std", [0.229, 0.224, 0.225])
    classes = cfg.get("classes", ["dry", "normal", "combination", "oily"])
    weights = cfg.get("weights", {"dry": 5, "normal": 28, "combination": 55, "oily": 95})
    min_conf = float(cfg.get("min_confidence", 0.45))

    input_name = session.get_inputs()[0].name
    blob = _preprocess_mobilenet(face_rgb, input_size, mean, std)
    outputs = session.run(None, {input_name: blob})
    probs_arr = _softmax(np.squeeze(outputs[0]))

    probabilities = {
        cls_name: round(float(probs_arr[i]), 4)
        for i, cls_name in enumerate(classes)
        if i < len(probs_arr)
    }

    oiliness_score = clamp(
        sum(probabilities.get(c, 0.0) * float(weights.get(c, 0.0)) for c in classes)
    )

    top_cls = max(probabilities, key=probabilities.get)
    confidence = probabilities[top_cls]
    skin_type = _SKIN_LABELS.get(top_cls, "Normal") if confidence >= min_conf else None

    logger.info(
        f"[Oiliness-ONNX] score={oiliness_score:.2f}, top={top_cls} ({confidence:.2f}), skin_type={skin_type}"
    )

    return {
        "oiliness": round(oiliness_score, 2),
        "skin_type": skin_type,
        "confidence": round(confidence, 4),
        "probabilities": probabilities,
        "model": cfg.get("model_name", "Carein Oiliness V1"),
        "engine": cfg.get("architecture", "MobileNetV3-Small"),
        "source": "onnx",
    }


def analyze_oiliness(face_rgb: np.ndarray) -> dict[str, Any]:
    """Jalankan MobileNetV3-Small ONNX; fallback otomatis ke OpenCV jika oiliness.onnx belum ada."""
    onnx_res = predict_oiliness_onnx(face_rgb)
    if onnx_res is not None:
        return onnx_res
    return {
        "oiliness": _opencv_oiliness(face_rgb),
        "skin_type": None,
        "confidence": None,
        "probabilities": None,
        "engine": "OpenCV Specular Highlight",
        "source": "opencv_fallback",
    }
