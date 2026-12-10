import 'dart:io';
import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_face_mesh_detection/google_mlkit_face_mesh_detection.dart';

import 'face_mesh_types.dart';

/// Detektor real-time 468 titik wajah menggunakan Google ML Kit Face Mesh
/// khusus untuk Android & iOS.
class FaceMeshTracker {
  FaceMeshTracker() {
    if (isSupported) {
      _detector = FaceMeshDetector(option: FaceMeshDetectorOptions.faceMesh);
    }
  }

  FaceMeshDetector? _detector;
  bool _isDisposed = false;

  bool get isSupported => Platform.isAndroid || Platform.isIOS;

  Future<LiveFaceMeshData?> processCameraImage(
    CameraImage image,
    CameraDescription camera,
  ) async {
    if (_isDisposed || _detector == null) return null;

    final inputImage = _toInputImage(image, camera);
    if (inputImage == null) return null;

    try {
      final meshes = await _detector!.processImage(inputImage);
      if (meshes.isEmpty) return null;

      // Ambil wajah utama (terbesar) yang terdeteksi
      final mesh = meshes.first;
      if (mesh.points.isEmpty) return null;

      // Susun titik berdasarkan index 0..467
      int maxIndex = 0;
      for (final p in mesh.points) {
        if (p.index > maxIndex) maxIndex = p.index;
      }

      final orderedPoints = List<Offset>.filled(maxIndex + 1, Offset.zero);
      for (final p in mesh.points) {
        orderedPoints[p.index] = Offset(p.x.toDouble(), p.y.toDouble());
      }

      final triangles = <List<int>>[];
      for (final tri in mesh.triangles) {
        if (tri.points.length == 3) {
          triangles.add([
            tri.points[0].index,
            tri.points[1].index,
            tri.points[2].index,
          ]);
        }
      }

      // Hitung ukuran gambar setelah rotasi sensor kamera
      final rotation = inputImage.metadata?.rotation;
      final isRotated = rotation == InputImageRotation.rotation90deg ||
          rotation == InputImageRotation.rotation270deg;
      final rotatedSize = isRotated
          ? Size(image.height.toDouble(), image.width.toDouble())
          : Size(image.width.toDouble(), image.height.toDouble());

      return LiveFaceMeshData(
        points: orderedPoints,
        triangles: triangles,
        imageSize: rotatedSize,
        isFrontCamera: camera.lensDirection == CameraLensDirection.front,
      );
    } catch (e) {
      debugPrint('[FaceMeshTracker] Gagal memproses frame: $e');
      return null;
    }
  }

  InputImage? _toInputImage(CameraImage image, CameraDescription camera) {
    final rotation = InputImageRotationValue.fromRawValue(
      camera.sensorOrientation,
    );
    if (rotation == null) return null;

    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (format == null) return null;

    // Android biasanya NV21 (1 plane) atau YUV420 (3 planes), iOS BGRA8888 (1 plane)
    if (Platform.isAndroid &&
        format != InputImageFormat.nv21 &&
        format != InputImageFormat.yuv_420_888) {
      return null;
    }
    if (Platform.isIOS && format != InputImageFormat.bgra8888) {
      return null;
    }

    if (image.planes.isEmpty) return null;

    final bytes = image.planes.length == 1
        ? image.planes.first.bytes
        : _concatenatePlanes(image.planes);

    final effectiveFormat = (Platform.isAndroid && image.planes.length > 1)
        ? InputImageFormat.nv21
        : format;

    return InputImage.fromBytes(
      bytes: bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: effectiveFormat,
        bytesPerRow: image.planes.first.bytesPerRow,
      ),
    );
  }

  Uint8List _concatenatePlanes(List<Plane> planes) {
    final buffer = WriteBuffer();
    for (final plane in planes) {
      buffer.putUint8List(plane.bytes);
    }
    return buffer.done().buffer.asUint8List();
  }

  Future<void> dispose() async {
    _isDisposed = true;
    await _detector?.close();
    _detector = null;
  }
}
