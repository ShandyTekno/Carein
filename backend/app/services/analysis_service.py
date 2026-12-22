from app.ai_engine.analyzers.acne import analyze_acne
from app.ai_engine.analyzers.opencv_legacy import (
    analyze_dark_spots,
    analyze_dullness,
    analyze_oiliness,
    analyze_redness,
    analyze_texture,
)
from app.utils.image_processing import detect_face_region, level_label, load_image_from_bytes


def _calculate_skin_score(
    acne: float, dullness: float, dark_spot: float, redness: float, oiliness: float, texture: float
) -> int:
    weighted = (
        acne * 0.28
        + oiliness * 0.16
        + dullness * 0.14
        + dark_spot * 0.16
        + redness * 0.14
        + texture * 0.12
    )
    return max(35, min(96, round(100 - weighted)))


def _skin_type(oiliness: float, dullness: float) -> str:
    if oiliness >= 65:
        return "Oily"
    if oiliness <= 30 and dullness >= 40:
        return "Dry"
    if 30 < oiliness < 65:
        return "Combination"
    return "Normal"


def _generate_insight(
    skin_type: str, acne: float, oiliness: float, dullness: float, dark_spot: float, redness: float
) -> str:
    parts = []
    if acne >= 55:
        parts.append("terdeteksi jerawat aktif yang cukup signifikan")
    elif acne >= 30:
        parts.append("ada sedikit jerawat atau komedo")
    if oiliness >= 60:
        parts.append("kulit tampak cukup berminyak terutama di area T-zone")
    if dullness >= 50:
        parts.append("warna kulit terlihat kurang cerah dan kusam")
    if dark_spot >= 45:
        parts.append("terdapat bintik gelap atau bekas jerawat yang terlihat")
    if redness >= 45:
        parts.append("terdeteksi kemerahan di beberapa area wajah")

    if not parts:
        return (
            f"Kondisi kulit Anda ({skin_type.lower()}) secara keseluruhan terlihat baik. "
            "Pertahankan rutinitas perawatan dan jaga kelembapan kulit. (Skrining visual non-medis)"
        )

    base = f"Analisis menunjukkan kulit {skin_type.lower()}: " + ", ".join(parts) + ". "
    tips = {
        "Oily": "Gunakan pembersih berbasis salicylic acid dan hindari pelembap berbasis minyak.",
        "Dry": "Prioritaskan hidrasi dengan ceramide dan hindari produk beralkohol tinggi.",
        "Combination": "Seimbangkan rutinitas dengan pembersih lembut dan pelembap ringan oil-free.",
        "Normal": "Jaga rutinitas yang ada dan pertimbangkan sunscreen setiap pagi.",
    }
    return base + tips.get(skin_type, "") + " (Skrining visual non-medis)"


def run_skin_analysis(image_bytes: bytes) -> dict:
    """Jalankan pipeline Hybrid AI Engine (ONNX Runtime + OpenCV)."""
    img_rgb = load_image_from_bytes(image_bytes)
    face_rgb = detect_face_region(img_rgb)

    acne_res = analyze_acne(face_rgb)
    acne = float(round(acne_res["score"], 1))
    dullness = float(round(analyze_dullness(face_rgb), 1))
    dark_spot = float(round(analyze_dark_spots(face_rgb), 1))
    redness = float(round(analyze_redness(face_rgb), 1))
    oiliness = float(round(analyze_oiliness(face_rgb), 1))
    texture = float(round(analyze_texture(face_rgb), 1))

    skin_type_val = _skin_type(oiliness, dullness)
    score = _calculate_skin_score(acne, dullness, dark_spot, redness, oiliness, texture)
    insight = _generate_insight(skin_type_val, acne, oiliness, dullness, dark_spot, redness)

    engine_sources = {
        "acne": acne_res["source"],
        "oiliness": "opencv",
        "dullness": "opencv",
        "dark_spot": "opencv",
        "redness": "opencv",
        "texture": "opencv",
    }

    return {
        "status": "success",
        "message": "Analisis berhasil",
        "acne_engine": acne_res["engine"],
        "engine_sources": engine_sources,
        "analysis": {
            "score": score,
            "skin_type": skin_type_val,
            "acne": acne,
            "dullness": dullness,
            "dark_spot": dark_spot,
            "redness": redness,
            "oiliness": oiliness,
            "texture": texture,
            "insight": insight,
            "metrics": [
                {"label": "Acne (Jerawat)", "value": acne, "level": level_label(acne), "source": acne_res["source"]},
                {"label": "Oiliness (Minyak)", "value": oiliness, "level": level_label(oiliness), "source": "opencv"},
                {"label": "Dullness (Kusam)", "value": dullness, "level": level_label(dullness), "source": "opencv"},
                {"label": "Dark Spots (Flek Hitam)", "value": dark_spot, "level": level_label(dark_spot), "source": "opencv"},
                {"label": "Redness (Kemerahan)", "value": redness, "level": level_label(redness), "source": "opencv"},
                {"label": "Texture Roughness (Tekstur)", "value": texture, "level": level_label(texture), "source": "opencv"},
            ],
        },
    }
