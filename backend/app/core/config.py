from pathlib import Path

BASE_DIR = Path(__file__).resolve().parents[2]
MODELS_DIR = BASE_DIR / "models"

ACNE_ONNX_PATH = MODELS_DIR / "acne.onnx"
ACNE_CONFIG_PATH = MODELS_DIR / "acne_config.json"

OILINESS_ONNX_PATH = MODELS_DIR / "oiliness.onnx"
OILINESS_CONFIG_PATH = MODELS_DIR / "oiliness_config.json"

MAX_IMAGE_DIM = 800
API_VERSION = "4.1.0"
