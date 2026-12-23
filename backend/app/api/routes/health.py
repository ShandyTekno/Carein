from fastapi import APIRouter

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
    skin_ready = SKIN_ONNX_PATH.exists()
    acne_label = (
        "Unified-6Param-ONNX (skin)"
        if skin_ready
        else (f"YOLOv8n-ONNX ({ACNE_ONNX_PATH.stem})" if ACNE_ONNX_PATH.exists() else "HSV+Blob")
    )
    return {
        "status": "ok",
        "unified_skin_onnx": skin_ready,
        "acne_engine": acne_label,
        "oiliness_engine": "Unified-6Param-ONNX (skin)" if skin_ready else ("MobileNetV3-Small-ONNX" if OILINESS_ONNX_PATH.exists() else "OpenCV Specular"),
        "texture_engine": "Unified-6Param-ONNX (skin)" if skin_ready else "LBP+Laplacian (OpenCV)",
        "onnx_ready": skin_ready or ACNE_ONNX_PATH.exists(),
    }


@router.get("/engine-info")
def engine_info():
    return {
        "architecture": "FastAPI + ONNX Runtime (CPU) + OpenCV Hybrid",
        "engines": {
            "acne": "YOLOv8n (ONNX Runtime CPU)" if ACNE_ONNX_PATH.exists() else "OpenCV HSV+Blob (fallback)",
            "oiliness": "MobileNetV3-Small (ONNX Runtime CPU)" if OILINESS_ONNX_PATH.exists() else "OpenCV Specular Highlight Analysis (temporary)",
            "dullness": "OpenCV HSV + LAB Color Space (temporary)",
            "dark_spot": "OpenCV Adaptive Thresholding + LAB (temporary)",
            "redness": "OpenCV RGB Erythema + HSV (temporary)",
            "texture": "OpenCV LBP + Laplacian Variance (temporary)",
        },
        "models": {
            "acne": {"path": str(ACNE_ONNX_PATH), "exists": ACNE_ONNX_PATH.exists()},
            "oiliness": {"path": str(OILINESS_ONNX_PATH), "exists": OILINESS_ONNX_PATH.exists()},
        },
    }
