# 🧴 Panduan Penempatan Gambar Produk Skincare Carein

Simpan seluruh file gambar produk ke dalam folder ini:
📁 **`d:\EL\Pemobile2\aiskin_flutter_frontend\assets\products\`**

Folder ini sudah terdaftar di `pubspec.yaml`, sehingga setiap gambar yang ditaruh di sini otomatis langsung terbaca oleh aplikasi.

---

## 📸 Daftar Gambar Produk Berdasarkan Tingkat Skor Analisis Wajah

### 🔴 Tier 1: Skor Rendah (< 60, misal Skor 45 — Perawatan Intensif Pemulihan)
Rekomendasi berfokus pada **pemulihan skin barrier, pereda peradangan jerawat, dan soothing**:

| Nama File Gambar | Nama Produk | Brand | Kategori | Keterangan Status File |
|---|---|---|---|---|
| `cerave_cleanser.png` | Blemish Control Cleanser | CeraVe | Cleanser | ✅ *Sudah Ada* |
| `anua_heartleaf_toner.png` | Heartleaf 77% Soothing Toner | Anua | Toner | 📌 *Siap Ditaruh* |
| `facetology_sunscreen.png` | Triple Care Sunscreen SPF 40 | Facetology | Sunscreen | 📌 *Siap Ditaruh* |
| `somethinc_cleanser.png` | Low pH Gentle Jelly Cleanser | Somethinc | Cleanser | 📌 *Siap Ditaruh* |
| `ordinary_serum.png` | Niacinamide 10% + Zinc 1% | The Ordinary | Serum | ✅ *Sudah Ada* |
| `skintific_moisturizer.png` | 5X Ceramide Barrier Repair Gel | Skintific | Moisturizer | ✅ *Sudah Ada* |

---

### 🟡 Tier 2: Skor Sedang (60 – 79, misal Skor 67 — Penyeimbang Sebum & Noda)
Rekomendasi berfokus pada **kontrol minyak zona-T, eksfoliasi pori lembut, dan pudar noda**:

| Nama File Gambar | Nama Produk | Brand | Kategori | Keterangan Status File |
|---|---|---|---|---|
| `cetaphil_gentle_cleanser.png` | Oily Skin Cleanser | Cetaphil | Cleanser | 📌 *Siap Ditaruh* |
| `cosrx_moisturizer.png` | Oil-Free Ultra-Moisturizing Lotion | COSRX | Moisturizer | ✅ *Sudah Ada* |
| `biore_uv_aqua_rich.png` | UV Aqua Rich Watery Essence SPF 50+ | Biore | Sunscreen | 📌 *Siap Ditaruh* |
| `ordinary_cleanser.png` | Salicylic Acid 2% Masque Cleanser | The Ordinary | Cleanser | ✅ *Sudah Ada* |
| `ordinary_serum.png` | Niacinamide 10% + Zinc 1% Oil Control | The Ordinary | Serum | ✅ *Sudah Ada* |
| `skintific_symwhite_serum.png` | SymWhite 377 Dark Spot Serum | Skintific | Serum | 📌 *Siap Ditaruh* |
| `carasun_sunscreen.png` | Solar Smart UV Protector SPF 45 | Carasun | Sunscreen | 📌 *Siap Ditaruh* |

---

### 🟢 Tier 3: Skor Tinggi (80 – 100, misal Skor 80 — Rutinitas Minimalis & Glow Maintenance)
Rekomendasi **Less is More** (hanya 4 produk esensial) agar kulit prima tidak over-skincare:

| Nama File Gambar | Nama Produk | Brand | Kategori | Keterangan Status File |
|---|---|---|---|---|
| `hada_labo_cleanser.png` | Gokujyun Ultimate Moisturizing Wash | Hada Labo | Cleanser | 📌 *Siap Ditaruh* |
| `skin_aqua_sunscreen.png` | UV Moisture Milk SPF 50+ PA++++ | Skin Aqua | Sunscreen | ✅ *Sudah Ada* |
| `cosrx_snail_essence.png` | Advanced Snail 96 Mucin Power Essence | COSRX | Essence | 📌 *Siap Ditaruh* |
| `skintific_moisturizer.png` | 5X Ceramide Barrier Moisture Gel | Skintific | Moisturizer | ✅ *Sudah Ada* |

---

### 💡 Alternatif Kasus Kulit Kering Parah (< 60 Dehidrasi)
| Nama File Gambar | Nama Produk | Brand | Kategori | Keterangan Status File |
|---|---|---|---|---|
| `pyunkang_yul_essence.png` | Essence Toner Deep Hydration | Pyunkang Yul | Toner | 📌 *Siap Ditaruh* |
| `illiyoon_ceramide_cream.png` | Ceramide Ato Concentrate Cream | Illiyoon | Night Cream | 📌 *Siap Ditaruh* |

---

## 💡 Spesifikasi Gambar yang Direkomendasikan:
* **Format File:** `.png` (latar transparan atau putih) atau `.jpg`
* **Rasio Aspek:** 1:1 (persegi, misalnya 500x500 pixel atau 800x800 pixel)
* **Kerapian:** Jika ada file gambar yang belum Anda masukkan, aplikasi **tidak akan error atau force-close**, melainkan otomatis menampilkan kartu ikon produk bergradien warna yang elegan.
