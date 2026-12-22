import json
import logging
from pathlib import Path
from typing import Any, Optional

logger = logging.getLogger("carein.ai_engine")

_SESSIONS: dict[str, Any] = {}
_CONFIGS: dict[str, dict[str, Any]] = {}


def load_model_config(name: str, config_path: Path) -> dict[str, Any]:
    """Load JSON inference config for a parameter model once and cache it."""
    if name in _CONFIGS:
        return _CONFIGS[name]
    if config_path.exists():
        try:
            with config_path.open("r", encoding="utf-8") as f:
                _CONFIGS[name] = json.load(f)
                return _CONFIGS[name]
        except Exception as e:
            logger.warning(f"[{name}] Gagal membaca config {config_path}: {e}")
    _CONFIGS[name] = {}
    return _CONFIGS[name]


def get_onnx_session(name: str, model_path: Path) -> Optional[Any]:
    """
    Lazy-load dan cache onnxruntime.InferenceSession (CPU) agar hemat RAM
    pada container cloud gratis (512 MB).
    """
    if name in _SESSIONS:
        return _SESSIONS[name]

    if not model_path.exists():
        logger.info(f"[{name}] Model ONNX belum ditemukan di {model_path}. Pakai OpenCV fallback.")
        return None

    try:
        import onnxruntime as ort

        opts = ort.SessionOptions()
        opts.intra_op_num_threads = 2
        opts.inter_op_num_threads = 1
        opts.graph_optimization_level = ort.GraphOptimizationLevel.ORT_ENABLE_ALL

        session = ort.InferenceSession(
            str(model_path),
            sess_options=opts,
            providers=["CPUExecutionProvider"],
        )
        _SESSIONS[name] = session
        logger.info(f"[{name}] ONNX Runtime session aktif: {model_path.name}")
        return session
    except ImportError:
        logger.info(f"[{name}] onnxruntime belum terinstall. Pakai OpenCV fallback.")
        return None
    except Exception as e:
        logger.warning(f"[{name}] Gagal memuat ONNX model ({e}). Pakai OpenCV fallback.")
        return None
