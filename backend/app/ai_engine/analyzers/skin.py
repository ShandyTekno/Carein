"""Model 6 metrik (MobileNetV3-Large x5, ONNX) hasil training/carein_finetune_v4.ipynb.

Satu kali inferensi menghasilkan semua metrik. Hanya metrik di `enabled` (lolos uji)
dan `experimental` (perkiraan) pada skin_config.json yang dipakai; sisanya tetap OpenCV.
"""
import logging
from typing import Optional

import cv2
import numpy as np

from app.ai_engine.model_loader import get_onnx_session, load_model_config
from app.core.config import SKIN_CONFIG_PATH, SKIN_ONNX_PATH
from app.utils.image_processing import clamp

logger = logging.getLogger("carein.skin")


def _preprocess(face_rgb: np.ndarray, size: int) -> np.ndarray:
    # Harus sama dengan saat pelatihan. Normalisasi ImageNet sudah ada di dalam model.
    interpolation = cv2.INTER_AREA if min(face_rgb.shape[:2]) > size else cv2.INTER_LINEAR
    resized = cv2.resize(face_rgb, (size, size), interpolation=interpolation)
    return resized.astype(np.float32).transpose(2, 0, 1)[None] / 255.0


def predict_skin_onnx(face_rgb: np.ndarray) -> dict[str, dict]:
    """Kembalikan {metrik: {"score": 0-100, "source": ...}}. Kosong jika model belum ada atau gagal."""
    if not SKIN_CONFIG_PATH.exists():
        return {}
    session = get_onnx_session("skin", SKIN_ONNX_PATH)
    cfg = load_model_config("skin", SKIN_CONFIG_PATH)
    if session is None or not cfg.get("outputs") or cfg.get("is_smoke_test"):
        return {}
    try:
        blob = _preprocess(face_rgb, int(cfg["input_size"]))
        scores = session.run(None, {session.get_inputs()[0].name: blob})[0][0]
        if len(scores) != len(cfg["outputs"]) or not np.isfinite(scores).all():
            raise ValueError("keluaran model tidak sesuai skin_config.json")
    except Exception as e:
        logger.warning(f"[skin] Inferensi gagal ({e}). Pakai OpenCV fallback.")
        return {}

    sources = {m: "onnx" for m in cfg.get("enabled", [])}
    sources.update({m: "onnx_experimental" for m in cfg.get("experimental", [])})
    return {
        name: {"score": clamp(float(value) * 100.0), "source": sources[name]}
        for name, value in zip(cfg["outputs"], scores)
        if name in sources
    }


def skin_metric_sources() -> dict[str, str]:
    """Metrik yang ditangani skin.onnx, untuk /health dan /engine-info."""
    if not (SKIN_ONNX_PATH.exists() and SKIN_CONFIG_PATH.exists()):
        return {}
    cfg = load_model_config("skin", SKIN_CONFIG_PATH)
    if cfg.get("is_smoke_test"):
        return {}
    return {
        **{m: "onnx" for m in cfg.get("enabled", [])},
        **{m: "onnx_experimental" for m in cfg.get("experimental", [])},
    }
