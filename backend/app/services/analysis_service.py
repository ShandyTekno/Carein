from app.ai_engine.analyzers.acne import analyze_acne
from app.ai_engine.analyzers.oiliness import analyze_oiliness
from app.ai_engine.analyzers.opencv_legacy import (
    analyze_dark_spots,
    analyze_dullness,
    analyze_redness,
    analyze_texture,
)
from app.ai_engine.analyzers.skin_multi import predict_skin_6param_onnx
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


def _skin_type(oiliness: float, dullness: float, model_skin_type: str | None = None) -> str:
    # Jika model oiliness.onnx cukup yakin, gunakan kelas dominan langsung (Dry/Normal/Combination/Oily)
    if model_skin_type:
        return model_skin_type
    # Fallback OpenCV: pisahkan rentang Normal (25-45) dan Combination (45-65) agar tidak bentrok
    if oiliness >= 65:
        return "Oily"
    if oiliness <= 25 or (oiliness <= 32 and dullness >= 45):
        return "Dry"
    if oiliness <= 45:
        return "Normal"
    return "Combination"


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

    skin_6 = predict_skin_6param_onnx(face_rgb)
    if skin_6 is not None:
        s = skin_6["scores"]
        acne = float(s.get("acne", 15.0))
        oiliness = float(s.get("oiliness", 35.0))
        dullness = float(s.get("dullness", 25.0))
        dark_spot = float(s.get("dark_spot", 20.0))
        redness = float(s.get("redness", 18.0))
        texture = float(s.get("texture", 22.0))
        src_map = {k: "onnx" for k in ["acne", "oiliness", "dullness", "dark_spot", "redness", "texture"]}
        acne_engine_name = skin_6["engine"]
        skin_type_val = _skin_type(oiliness, dullness)
    else:
        acne_res = analyze_acne(face_rgb)
        oil_res = analyze_oiliness(face_rgb)

        acne = float(round(acne_res["score"], 1))
        dullness = float(round(analyze_dullness(face_rgb), 1))
        dark_spot = float(round(analyze_dark_spots(face_rgb), 1))
        redness = float(round(analyze_redness(face_rgb), 1))
        oiliness = float(round(oil_res["oiliness"], 1))
        texture = float(round(analyze_texture(face_rgb), 1))
        src_map = {
            "acne": acne_res["source"],
            "oiliness": oil_res["source"],
            "dullness": "opencv",
            "dark_spot": "opencv",
            "redness": "opencv",
            "texture": "opencv",
        }
        acne_engine_name = acne_res["engine"]
        skin_type_val = _skin_type(oiliness, dullness, oil_res.get("skin_type"))

    score = _calculate_skin_score(acne, dullness, dark_spot, redness, oiliness, texture)
    insight = _generate_insight(skin_type_val, acne, oiliness, dullness, dark_spot, redness)

    return {
        "status": "success",
        "message": "Analisis berhasil",
        "acne_engine": acne_engine_name,
        "engine_sources": src_map,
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
                {"label": "Acne (Jerawat)", "value": acne, "level": level_label(acne), "source": src_map["acne"]},
                {"label": "Oiliness (Minyak)", "value": oiliness, "level": level_label(oiliness), "source": src_map["oiliness"]},
                {"label": "Dullness (Kusam)", "value": dullness, "level": level_label(dullness), "source": src_map["dullness"]},
                {"label": "Dark Spots (Flek Hitam)", "value": dark_spot, "level": level_label(dark_spot), "source": src_map["dark_spot"]},
                {"label": "Redness (Kemerahan)", "value": redness, "level": level_label(redness), "source": src_map["redness"]},
                {"label": "Texture Roughness (Tekstur)", "value": texture, "level": level_label(texture), "source": src_map["texture"]},
            ],
        },
    }
