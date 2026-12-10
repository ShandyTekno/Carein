# Carein — AI Skin Analysis & Personalized Skincare Platform

**Carein** adalah aplikasi analisis kondisi kulit wajah berbasis AI (*Computer Vision + Deep Learning*) dan rekomendasi rutinitas skincare personal (AM/PM) yang dibangun menggunakan **Flutter**, **FastAPI (Python)**, **Google ML Kit Face Mesh**, dan **Supabase**.

Didesain dengan gaya antarmuka **Aurora Glassmorphism** yang responsif untuk **Android/iOS** maupun **Web Desktop (Chrome)**, serta dilengkapi arsitektur **Hybrid AI Engine** agar aplikasi tetap berjalan lancar baik saat terhubung ke server maupun secara offline.

---

## Fitur Utama Aplikasi

1. **Splash & Onboarding 3 Slide**
   - Pengenalan fitur utama Carein sebelum login dengan desain Aurora Glassmorphism.
2. **Autentikasi & Cloud Sinkronisasi (Supabase)**
   - Mendukung login/registrasi **Email & Password** serta **Google OAuth (Gmail)**.
3. **Live AI Face Scanner (Android/iOS & Chrome Webcam)**
   - **Real-Time 468-Point Google ML Kit Face Mesh** yang menempel mengikuti gerakan wajah di Android/iOS.
   - **Auto Retina Flash 100% Brightness** (kamera depan) & **LED Torch Flash** (kamera belakang) otomatis saat memindai.
   - Mendukung pengambilan foto langsung dari kamera maupun unggah foto dari **Galeri**.
4. **Hasil Analisis Kulit (Skin Report — 6 Parameter)**
   - Menampilkan **Skor Kesehatan Kulit (0–100)**, **Tipe Kulit** (*Oily, Dry, Combination, Normal*), **Interactive Facial Landmark Pins**, **Iridescent Score Bar**, **6 Partial-Border Metric Cards**, dan **AI Insight**:
     - `Acne (Jerawat)`
     - `Oiliness (Minyak)`
     - `Dullness (Kusam / Hidrasi)`
     - `Dark Spots (Flek Hitam)`
     - `Redness (Kemerahan)`
     - `Texture Roughness (Tekstur / Pori)`
5. **Kurasi Skincare & Rutinitas Harian AM/PM**
   - Rekomendasi produk personal berdasarkan 6 metrik kulit dengan filter concern (*Jerawat, Hidrasi, Noda Gelap, Minyak, Prima*).
   - Checklist **Rutinitas Pagi (AM)** & **Malam (PM)** yang **tersimpan permanen** dan **otomatis reset tiap ganti hari**, plus fitur **Tambah / Hapus Rutinitas Kustom**.
6. **Notifikasi Lokal Terjadwal Harian**
   - Pengingat otomatis tiap hari untuk Rutinitas Pagi (`06:00 WIB`), Re-apply Sunscreen (`12:30 WIB`), Rutinitas Malam (`21:00 WIB`), dan Scan Mingguan (jadwal dapat diubah + tersedia tombol tes notifikasi langsung).
7. **Riwayat & Grafik Tren + Kontrol Privasi**
   - Grafik tren perkembangan skor kulit dari waktu ke waktu.
   - Pilihan penyimpanan foto di **Pengaturan Aplikasi**: **Cloud Supabase** (sinkron antar perangkat) atau **Lokal HP Saja** (foto tidak diunggah ke server).
8. **Tema & Tampilan Dinamis**
   - Mendukung **Light Mode / Dark Mode**, 7 palet warna (*Aurora Glass, Rose Blush, Ocean Teal, Royal Indigo, Emerald Sage, Sunset Glow, Cyber Sky*), skala teks, dan haptic feedback.

---

## Arsitektur & Cara Kerja Model AI Saat Ini

Carein menggunakan arsitektur **Dual-Engine Hybrid** agar hasil analisis maksimal sekaligus tahan terhadap gangguan jaringan:

### 1. Engine Utama — Backend Python FastAPI (`backend/main.py`)
Saat server Python aktif dan terjangkau, foto dikirim ke endpoint `POST /analyze` dengan resolusi hingga `800px`:

| Parameter | Metode / Model Aktif |
| :--- | :--- |
| **Acne (Jerawat)** | **Dual-Mode:** otomatis memakai **YOLOv8** (`backend/models/acne_yolov8n.pt`) jika tersedia; jika belum ada, otomatis fallback ke **OpenCV HSV Segmentation + Morphological Filter + BFS Blob Counting** |
| **Oiliness (Minyak)** | Deteksi *specular highlights* (pantulan cahaya berlebih) pada area kulit |
| **Dullness (Kusam)** | Analisis distribusi *luminance* dan saturasi warna wajah |
| **Dark Spots (Flek Hitam)** | *Adaptive thresholding* & kontras melanin lokal |
| **Redness (Kemerahan)** | Segmentasi kanal warna kemerahan (erythema) ruang warna HSV |
| **Texture Roughness** | **Local Binary Patterns (LBP)** 16-titik + Laplacian OpenCV |

### 2. Engine Cadangan — On-Device Computer Vision (`lib/services/api_service.dart`)
Jika backend Python sedang mati atau perangkat sedang offline (timeout ping `/health` < `1.2` detik), aplikasi otomatis beralih ke **On-Device AI Vision Engine** berbasis Dart yang memproses piksel foto asli langsung di perangkat sehingga fitur scan wajah tetap 100% berfungsi.

---

## Cara Memasang Model YOLOv8 Custom (Opsional)

Jika kamu memiliki model deteksi jerawat hasil training **YOLOv8** (misalnya dari Roboflow / Ultralytics):

1. Salin file model hasil training (`best.pt`) dan ganti namanya menjadi:
   ```text
   backend/models/acne_yolov8n.pt
   ```
2. Install library `ultralytics` di environment Python backend:
   ```powershell
   pip install ultralytics
   ```
3. Jalankan ulang `python start_backend.py`. Jika berhasil, terminal akan menampilkan log:
   ```text
   ✅ YOLO model loaded: .../backend/models/acne_yolov8n.pt
   ```
   Cek juga di `http://127.0.0.1:8000/health` → field `"acne_engine"` akan berubah menjadi `"YOLOv8"`.

---

## Cara Menjalankan Project

### Prasyarat
- **Flutter SDK** (`>= 3.5.0`)
- **Python** (`3.10` / `3.11+`)
- **Android SDK / HP Android** (USB Debugging aktif) atau **Google Chrome** untuk Web

### 1. Menjalankan Backend Python (Terminal 1)

```powershell
# Masuk ke folder project
cd carein_flutter_frontend

# Install dependensi Python (cukup sekali)
pip install -r backend/requirements.txt

# Jalankan server backend + otomatis ADB reverse ke HP USB
python start_backend.py
```

Jika HP Android terhubung lewat kabel USB, terminal akan menampilkan:
```text
[ADB] ✅ Berhasil reverse port 8000 ke HP Android (USB).
```
> **Dokumentasi Interaktif API (Swagger):** buka `http://127.0.0.1:8000/docs` di browser.

### 2. Menjalankan Aplikasi Flutter di HP Android (Terminal 2)

```powershell
# Install dependensi Flutter
flutter pub get

# Jalankan langsung ke HP Android yang terhubung USB
flutter run
```

### 3. Menjalankan Aplikasi Flutter di Browser Chrome / Laptop

```powershell
flutter run -d web-server --web-port 8080
```
Lalu buka **`http://localhost:8080`** di Google Chrome dan izinkan akses webcam.

### 4. Build APK Release (Android)

```powershell
flutter build apk --release
```
Hasil APK akan tersedia di `build/app/outputs/flutter-apk/app-release.apk`.

---

## Daftar Endpoint Backend API

| Method | Endpoint | Fungsi |
| :--- | :--- | :--- |
| `GET` | `/` | Informasi dasar Carein API |
| `GET` | `/health` | Cek status server & engine aktif (`YOLOv8` / `HSV+Blob`, `LBP+Laplacian`) |
| `GET` | `/engine` | Detail spesifikasi engine analisis yang aktif |
| `POST` | `/analyze` | Unggah foto wajah (`multipart/form-data`, field `file`) → hasil skor, 6 metrik, tipe kulit, dan insight |
| `GET` | `/docs` | Swagger UI untuk pengujian API interaktif |

---

## Struktur Singkat Project

```text
carein_flutter_frontend/
├── assets/
│   ├── carein_logo.png            # Logo resmi HD Carein
│   └── products/                  # Gambar produk skincare kurasi
├── backend/
│   ├── main.py                    # FastAPI server (YOLOv8 / OpenCV HSV+Blob + LBP)
│   ├── requirements.txt           # Dependensi Python backend
│   └── models/                    # Tempat meletakkan model acne_yolov8n.pt
├── docs/
│   ├── RANCANGAN_SISTEM_CAREIN.md # Dokumentasi rancangan sistem
│   └── supabase_schema.sql        # Skema tabel & RLS Supabase
├── lib/
│   ├── core/supabase_config.dart  # Konfigurasi Supabase Cloud
│   ├── screens/                   # Splash, Onboarding, Login, Home, Scanner, Report, Routine, Produk, Riwayat, Profil
│   ├── services/                  # API Dual-Engine, ML Kit Face Mesh, Auth, Analysis, Routine, Notification, Settings
│   ├── theme/                     # Aurora Glassmorphism & Dynamic Theme Controller
│   └── widgets/                   # Komponen Aurora Glass, Face Mesh Painter, Settings Sheets
├── start_backend.py               # Launcher backend + auto ADB reverse
└── pubspec.yaml                   # Dependensi Flutter
```

---

## Catatan Etika & Legalitas (Non-Medis)

Carein dirancang sebagai alat bantu edukasi dan skrining visual awal kondisi kulit wajah. Hasil analisis dan rekomendasi skincare yang dihasilkan **bukan merupakan diagnosis medis** dan tidak menggantikan konsultasi dengan dokter spesialis kulit (Sp.KK / Dermatologis).
