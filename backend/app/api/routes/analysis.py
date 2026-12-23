from fastapi import APIRouter, File, HTTPException, UploadFile

from app.schemas.analysis import AnalysisResponse
from app.services.analysis_service import run_skin_analysis
from app.utils.image_processing import FaceNotFoundError

router = APIRouter()


@router.post("/analyze", response_model=AnalysisResponse)
async def analyze_face(file: UploadFile = File(...)):
    contents = await file.read()
    if not contents:
        raise HTTPException(status_code=400, detail="File foto kosong atau tidak ditemukan.")
    try:
        return run_skin_analysis(contents)
    except FaceNotFoundError as e:
        raise HTTPException(status_code=422, detail={"code": "NO_FACE", "message": str(e)})
    except Exception as e:
        raise HTTPException(status_code=422, detail=f"Gagal memproses analisis gambar: {e}")
