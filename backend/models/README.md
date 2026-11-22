# Folder Models — YOLO Acne Detection

Letakkan file model YOLO terlatih di folder ini untuk mengaktifkan
deteksi jerawat berbasis Deep Learning (YOLOv8 Object Detection).

## File yang dibutuhkan

```
backend/models/acne_yolov8n.pt
```

## Cara mendapatkan model

### Opsi 1: Gunakan model pre-trained dari Roboflow Universe (Gratis)
Cari dataset jerawat yang sudah ada modelnya:
- https://universe.roboflow.com/search?q=acne+detection+yolov8
- Download model YOLOv8n yang sudah dilatih
- Simpan file `.pt` sebagai `acne_yolov8n.pt` di folder ini

### Opsi 2: Latih model sendiri dengan dataset khusus
```bash
# Install ultralytics
pip install ultralytics

# Latih model YOLOv8n dengan dataset jerawat Anda
yolo train model=yolov8n.pt data=acne_dataset.yaml epochs=100 imgsz=640

# Setelah selesai, salin file best.pt ke folder ini:
cp runs/detect/train/weights/best.pt backend/models/acne_yolov8n.pt
```

### Opsi 3: Aktifkan tanpa YOLO (default)
Jika model tidak ditemukan, sistem otomatis menggunakan
fallback HSV+Blob Detection yang sudah berjalan dengan baik.

## Install ultralytics (jika ingin YOLO)
```bash
cd backend
venv\Scripts\activate
pip install ultralytics>=8.0.0
```

## Verifikasi engine aktif
Setelah server berjalan, buka: http://localhost:8000/engine-info
untuk melihat engine mana yang aktif untuk setiap parameter.

