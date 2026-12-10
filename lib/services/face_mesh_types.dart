import 'dart:ui';

/// Data hasil deteksi real-time Google ML Kit Face Mesh (468 titik + segitiga 3D).
class LiveFaceMeshData {
  const LiveFaceMeshData({
    required this.points,
    required this.triangles,
    required this.imageSize,
    required this.isFrontCamera,
  });

  /// 468 titik landmark wajah dalam koordinat piksel gambar yang sudah dirotasi.
  final List<Offset> points;

  /// Indeks segitiga [i0, i1, i2] untuk membentuk jaring 3D wajah asli.
  final List<List<int>> triangles;

  /// Ukuran gambar kamera setelah rotasi (width x height dalam orientasi layar).
  final Size imageSize;

  /// True jika menggunakan kamera depan (koordinat X di-mirror agar cocok dengan preview).
  final bool isFrontCamera;

  bool get hasFace => points.isNotEmpty;
}
