from fastapi import APIRouter

from app.ai_engine.analyzers.skin import skin_metric_sources
from app.core.config import ACNE_ONNX_PATH, API_VERSION, OILINESS_ONNX_PATH, SKIN_ONNX_PATH

router = APIRouter()


@router.get("/")
def read_root():
    acne_mode = "YOLOv8n-ONNX ✅" if ACNE_ONNX_PATH.exists() else "OpenCV HSV+Blob ⚡"
    return {
        "status": "success",
        "message": f"Carein Hybrid AI API v{API_VERSION} berjalan | Acne: {acne_mode}",
    }


@router.get("/health")
def health_check():
    skin = skin_metric_sources()
    unified = "Unified-6Param-ONNX (skin)"
    return {
        "status": "ok",
        "unified_skin_onnx": bool(skin),
        "acne_engine": unified if "acne" in skin else (
            f"YOLOv8n-ONNX ({ACNE_ONNX_PATH.stem})" if ACNE_ONNX_PATH.exists() else "HSV+Blob"
        ),
        "oiliness_engine": unified if "oiliness" in skin else (
            "MobileNetV3-Small-ONNX" if OILINESS_ONNX_PATH.exists() else "OpenCV Specular"
        ),
        "texture_engine": unified if "texture" in skin else "LBP+Laplacian (OpenCV)",
        "onnx_ready": bool(skin) or ACNE_ONNX_PATH.exists(),
        "skin_metrics": skin,
    }


@router.get("/engine-info")
def engine_info():
    skin_names = {"onnx": "MobileNetV3-Large x5 (ONNX Runtime CPU)", "onnx_experimental": "MobileNetV3-Large x5 (perkiraan)"}
    skin_engines = {m: skin_names[src] for m, src in skin_metric_sources().items()}
    return {
        "architecture": "FastAPI + ONNX Runtime (CPU) + OpenCV Hybrid",
        "engines": {
            "acne": "YOLOv8n (ONNX Runtime CPU)" if ACNE_ONNX_PATH.exists() else "OpenCV HSV+Blob (fallback)",
            "oiliness": "MobileNetV3-Small (ONNX Runtime CPU)" if OILINESS_ONNX_PATH.exists() else "OpenCV Specular Highlight Analysis (temporary)",
            "dullness": "OpenCV HSV + LAB Color Space (temporary)",
            "dark_spot": "OpenCV Adaptive Thresholding + LAB (temporary)",
            "redness": "OpenCV RGB Erythema + HSV (temporary)",
            "texture": "OpenCV LBP + Laplacian Variance (temporary)",
            **skin_engines,
        },
        "models": {
            "acne": {"path": str(ACNE_ONNX_PATH), "exists": ACNE_ONNX_PATH.exists()},
            "oiliness": {"path": str(OILINESS_ONNX_PATH), "exists": OILINESS_ONNX_PATH.exists()},
            "skin": {"path": str(SKIN_ONNX_PATH), "exists": SKIN_ONNX_PATH.exists(), "metrics": skin_metric_sources()},
        },
    }
