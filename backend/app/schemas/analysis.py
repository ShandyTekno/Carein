from pydantic import BaseModel


class MetricItem(BaseModel):
    label: str
    value: float
    level: str
    source: str = "opencv"


class AnalysisDetail(BaseModel):
    score: int
    skin_type: str
    acne: float
    dullness: float
    dark_spot: float
    redness: float
    oiliness: float
    texture: float
    insight: str
    metrics: list[MetricItem]


class AnalysisResponse(BaseModel):
    status: str
    message: str
    acne_engine: str
    engine_sources: dict[str, str]
    analysis: AnalysisDetail
