from pathlib import Path

BASE_DIR = Path(__file__).resolve().parents[2]
MODELS_DIR = BASE_DIR / "models"

SKIN_ONNX_PATH = MODELS_DIR / "skin.onnx"
SKIN_CONFIG_PATH = MODELS_DIR / "skin_config.json"

ACNE_ONNX_PATH = (
    MODELS_DIR / "acne_v2.onnx"
    if (MODELS_DIR / "acne_v2.onnx").exists()
    else MODELS_DIR / "acne.onnx"
)
ACNE_CONFIG_PATH = MODELS_DIR / "acne_config.json"

OILINESS_ONNX_PATH = MODELS_DIR / "oiliness.onnx"
OILINESS_CONFIG_PATH = MODELS_DIR / "oiliness_config.json"

MAX_IMAGE_DIM = 800
MIN_SKIN_RATIO = 0.5  # tanpa wajah terdeteksi, bagian tengah foto minimal separuhnya warna kulit
API_VERSION = "4.2.0"
