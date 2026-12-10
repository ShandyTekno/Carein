import 'package:camera/camera.dart';

import 'face_mesh_types.dart';

/// Stub untuk platform Web / non-IO (Chrome memakai panduan kanonikal).
class FaceMeshTracker {
  bool get isSupported => false;

  Future<LiveFaceMeshData?> processCameraImage(
    CameraImage image,
    CameraDescription camera,
  ) async {
    return null;
  }

  Future<void> dispose() async {}
}
