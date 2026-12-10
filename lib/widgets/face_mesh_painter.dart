import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../services/face_mesh_types.dart';

/// Model titik landmark 2D ternormalisasi (0.0 - 1.0)
class MeshPoint {
  final double x;
  final double y;
  final String region; // 'oval', 'eye', 'eyebrow', 'nose', 'mouth', 'cheek', 'forehead', 'chin'

  const MeshPoint(this.x, this.y, [this.region = 'cheek']);
}

/// Helper yang menghasilkan 468 titik koordinat MediaPipe Face Mesh kanonikal
class MediaPipeFaceMeshGenerator {
  MediaPipeFaceMeshGenerator._();

  static List<MeshPoint>? _cachedPoints;
  static List<List<int>>? _cachedConnections;

  static List<MeshPoint> getCanonicalLandmarks() {
    if (_cachedPoints != null) return _cachedPoints!;

    final points = <MeshPoint>[];

    // ── 1. Face Oval Contour (36 titik keliling wajah & rahang) ─────────────
    for (int i = 0; i < 36; i++) {
      final angle = (i / 36.0) * 2 * math.pi - math.pi / 2;
      final rx = 0.32;
      final ry = angle > 0 && angle < math.pi ? 0.38 : 0.33;
      final x = 0.50 + rx * math.cos(angle);
      final y = 0.50 + ry * math.sin(angle);
      points.add(MeshPoint(x, y, 'oval'));
    }

    // ── 2. Alis Kiri & Kanan (masing-masing 10 titik = 20 titik) ────────────
    for (int i = 0; i < 10; i++) {
      final t = i / 9.0;
      final x = 0.25 + t * 0.18;
      final y = 0.32 - math.sin(t * math.pi) * 0.045 + (i % 2 == 1 ? 0.015 : 0.0);
      points.add(MeshPoint(x, y, 'eyebrow'));
    }
    for (int i = 0; i < 10; i++) {
      final t = i / 9.0;
      final x = 0.57 + t * 0.18;
      final y = 0.32 - math.sin(t * math.pi) * 0.045 + (i % 2 == 1 ? 0.015 : 0.0);
      points.add(MeshPoint(x, y, 'eyebrow'));
    }

    // ── 3. Mata Kiri & Kanan (masing-masing 16 titik = 32 titik) ────────────
    for (int i = 0; i < 16; i++) {
      final angle = (i / 16.0) * 2 * math.pi;
      final x = 0.34 + 0.070 * math.cos(angle);
      final y = 0.39 + 0.038 * math.sin(angle);
      points.add(MeshPoint(x, y, 'eye'));
    }
    for (int i = 0; i < 16; i++) {
      final angle = (i / 16.0) * 2 * math.pi;
      final x = 0.66 + 0.070 * math.cos(angle);
      final y = 0.39 + 0.038 * math.sin(angle);
      points.add(MeshPoint(x, y, 'eye'));
    }

    // ── 4. Hidung: Batang, Jembatan & Cuping (24 titik) ──────────────────────
    for (int i = 0; i < 8; i++) {
      final t = i / 7.0;
      final y = 0.35 + t * 0.19;
      points.add(MeshPoint(0.50, y, 'nose'));
    }
    for (int i = 0; i < 16; i++) {
      final t = i / 15.0;
      final angle = (t - 0.5) * math.pi;
      final x = 0.50 + 0.080 * math.sin(angle);
      final y = 0.53 + 0.032 * math.cos(angle) * (i % 2 == 0 ? 1 : 0.85);
      points.add(MeshPoint(x, y, 'nose'));
    }

    // ── 5. Bibir Luar & Dalam (40 titik) ────────────────────────────────────
    for (int i = 0; i < 20; i++) {
      final angle = (i / 20.0) * 2 * math.pi;
      final x = 0.50 + 0.12 * math.cos(angle);
      final y = 0.69 + (angle > 0 && angle < math.pi ? 0.052 : 0.036) * math.sin(angle);
      points.add(MeshPoint(x, y, 'mouth'));
    }
    for (int i = 0; i < 20; i++) {
      final angle = (i / 20.0) * 2 * math.pi;
      final x = 0.50 + 0.08 * math.cos(angle);
      final y = 0.69 + (angle > 0 && angle < math.pi ? 0.026 : 0.020) * math.sin(angle);
      points.add(MeshPoint(x, y, 'mouth'));
    }

    // ── 6. Dahi (Forehead Grid 5 baris x 13 titik = 65 titik) ────────────────
    for (int row = 0; row < 5; row++) {
      final ry = 0.18 + row * 0.028;
      for (int col = 0; col < 13; col++) {
        final cx = 0.28 + (col / 12.0) * 0.44;
        final curve = math.sin((col / 12.0) * math.pi) * 0.028;
        points.add(MeshPoint(cx, ry - curve, 'forehead'));
      }
    }

    // ── 7. Pipi Kiri & Kanan (Cheeks Dense Grid - 220 titik) ─────────────────
    for (int r = 0; r < 10; r++) {
      for (int c = 0; c < 11; c++) {
        final cx = 0.20 + (c / 10.0) * 0.24;
        final cy = 0.42 + (r / 9.0) * 0.28;
        final distToNose = math.sqrt(math.pow(cx - 0.50, 2) + math.pow(cy - 0.54, 2));
        if (distToNose > 0.065) {
          points.add(MeshPoint(cx, cy, 'cheek'));
        }
      }
    }
    for (int r = 0; r < 10; r++) {
      for (int c = 0; c < 11; c++) {
        final cx = 0.56 + (c / 10.0) * 0.24;
        final cy = 0.42 + (r / 9.0) * 0.28;
        final distToNose = math.sqrt(math.pow(cx - 0.50, 2) + math.pow(cy - 0.54, 2));
        if (distToNose > 0.065) {
          points.add(MeshPoint(cx, cy, 'cheek'));
        }
      }
    }

    // ── 8. Dagu & Rahang Interior (Chin Grid) ────────────────────────────────
    const targetTotal = 468;
    int remaining = targetTotal - points.length;

    if (remaining > 0) {
      for (int i = 0; i < remaining; i++) {
        final t = i / remaining;
        final x = 0.36 + 0.28 * math.sin(t * math.pi * 3.5).abs();
        final y = 0.74 + (t * 0.12);
        points.add(MeshPoint(x.clamp(0.24, 0.76), y.clamp(0.72, 0.88), 'chin'));
      }
    } else if (points.length > targetTotal) {
      points.removeRange(targetTotal, points.length);
    }

    _cachedPoints = points;
    return points;
  }

  /// Menghasilkan pasangan indeks (edge) untuk menggambar wireframe mesh triangulasi
  static List<List<int>> getMeshConnections() {
    if (_cachedConnections != null) return _cachedConnections!;

    final connections = <List<int>>[];
    final pts = getCanonicalLandmarks();
    final count = pts.length;

    // 1. Oval line loop
    for (int i = 0; i < 35; i++) {
      connections.add([i, i + 1]);
    }
    connections.add([35, 0]);

    // 2. Hubungkan titik terdekat berdasarkan jarak Euclidean (K-Nearest Neighbors)
    // untuk membentuk wireframe segitiga & kurva topologi wajah
    for (int i = 0; i < count; i++) {
      final p1 = pts[i];
      final candidates = <MapEntry<int, double>>[];
      for (int j = 0; j < count; j++) {
        if (i == j) continue;
        final p2 = pts[j];
        final dist = math.sqrt((p1.x - p2.x) * (p1.x - p2.x) + (p1.y - p2.y) * (p1.y - p2.y));
        if (dist > 0.012 && dist < 0.065) {
          candidates.add(MapEntry(j, dist));
        }
      }
      candidates.sort((a, b) => a.value.compareTo(b.value));
      for (var k = 0; k < math.min(3, candidates.length); k++) {
        final pair = [math.min(i, candidates[k].key), math.max(i, candidates[k].key)];
        if (!connections.any((c) => c[0] == pair[0] && c[1] == pair[1])) {
          connections.add(pair);
        }
      }
    }

    _cachedConnections = connections;
    return connections;
  }
}

/// CustomPainter untuk menggambar 468 titik MediaPipe Face Mesh,
/// jaring wireframe putih futuristik, sudut cyan neon (Cyber Brackets),
/// data telemetri biner, dan sinar laser pemindai.
class FaceMeshOverlayPainter extends CustomPainter {
  final double scanProgress; // 0.0 s.d 1.0 (posisi laser scan)
  final double meshRevealProgress; // 0.0 s.d 1.0 (persen titik terbuka)
  final double pulseValue; // 0.0 s.d 1.0 (efek kedip)
  final bool showBoundingBoxes;
  final bool showCornerBrackets;
  final bool showScanBeam;
  final String activeZone; // 'T-ZONE', 'CHEEKS', 'CHIN', 'OVERALL'
  final LiveFaceMeshData? liveMesh; // Data real-time 468 titik dari Google ML Kit

  FaceMeshOverlayPainter({
    required this.scanProgress,
    required this.meshRevealProgress,
    required this.pulseValue,
    this.showBoundingBoxes = true,
    this.showCornerBrackets = true,
    this.showScanBeam = true,
    this.activeZone = 'OVERALL',
    this.liveMesh,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final scanY = size.height * scanProgress;

    if (liveMesh != null && liveMesh!.hasFace) {
      _paintLiveMlKitMesh(canvas, size, liveMesh!, scanY);
    } else {
      _paintCanonicalMesh(canvas, size, scanY);
    }

    // ── 3. Garis Laser Pemindai (Cyber Scan Beam Cyan) ──────────────────────
    if (showScanBeam) {
      _drawScanBeam(canvas, size, scanY);
    }

    // ── 4. Bold Cyan Viewfinder Corner Brackets ─────────────────────────────
    if (showCornerBrackets) {
      _drawCyberCornerBrackets(canvas, size);
    }
  }

  /// Menggambar 468 titik & jaring segitiga 3D REAL-TIME dari Google ML Kit Face Mesh
  /// yang benar-benar menempel dan mengikuti gerak wajah di kamera.
  void _paintLiveMlKitMesh(
    Canvas canvas,
    Size size,
    LiveFaceMeshData mesh,
    double scanY,
  ) {
    final imgW = mesh.imageSize.width;
    final imgH = mesh.imageSize.height;
    if (imgW <= 0 || imgH <= 0) return;

    // Mapping koordinat tepat sesuai BoxFit.cover pada CameraPreview
    final scale = math.max(size.width / imgW, size.height / imgH);
    final dx = (size.width - imgW * scale) / 2.0;
    final dy = (size.height - imgH * scale) / 2.0;

    final mapped = List<Offset>.generate(mesh.points.length, (i) {
      final pt = mesh.points[i];
      final mx = mesh.isFrontCamera ? (imgW - pt.dx) : pt.dx;
      return Offset(mx * scale + dx, pt.dy * scale + dy);
    });

    final revealLimitY = size.height * (meshRevealProgress + 0.12);

    // 1. Gambar jaring segitiga 3D asli dari ML Kit
    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.45 * meshRevealProgress)
      ..strokeWidth = 0.75
      ..style = PaintingStyle.stroke;

    final activeLinePaint = Paint()
      ..color = const Color(0xFF00E5FF).withValues(alpha: 0.90 * meshRevealProgress)
      ..strokeWidth = 1.15
      ..style = PaintingStyle.stroke;

    for (final tri in mesh.triangles) {
      final i0 = tri[0];
      final i1 = tri[1];
      final i2 = tri[2];
      if (i0 >= mapped.length || i1 >= mapped.length || i2 >= mapped.length) {
        continue;
      }
      final p0 = mapped[i0];
      final p1 = mapped[i1];
      final p2 = mapped[i2];

      final maxY = math.max(p0.dy, math.max(p1.dy, p2.dy));
      if (maxY > revealLimitY) continue;

      final isNearScan = showScanBeam &&
          ((p0.dy - scanY).abs() < 24 ||
              (p1.dy - scanY).abs() < 24 ||
              (p2.dy - scanY).abs() < 24);
      final paint = isNearScan ? activeLinePaint : linePaint;

      canvas.drawLine(p0, p1, paint);
      canvas.drawLine(p1, p2, paint);
      canvas.drawLine(p2, p0, paint);
    }

    // 2. Gambar 468 titik landmark wajah real-time
    final dotPaint = Paint()..style = PaintingStyle.fill;
    final glowPaint = Paint()..style = PaintingStyle.fill;

    for (int i = 0; i < mapped.length; i++) {
      final pt = mapped[i];
      if (pt.dy > revealLimitY) continue;

      final distToScan = (pt.dy - scanY).abs();
      final isScanActive = showScanBeam && distToScan < 28.0;

      if (isScanActive) {
        final glowFactor = (1.0 - (distToScan / 28.0)).clamp(0.0, 1.0);
        final radius = 1.8 + glowFactor * 1.5;
        dotPaint.color =
            Color.lerp(Colors.white, const Color(0xFF00E5FF), glowFactor)!;
        glowPaint.color =
            const Color(0xFF00E5FF).withValues(alpha: 0.45 * glowFactor);
        canvas.drawCircle(pt, radius * 2.2, glowPaint);
        canvas.drawCircle(pt, radius, dotPaint);
      } else {
        dotPaint.color = Colors.white.withValues(alpha: 0.85 * meshRevealProgress);
        canvas.drawCircle(pt, 1.25, dotPaint);
      }
    }
  }

  /// Fallback panduan kanonikal saat wajah belum terdeteksi atau di Web (Chrome).
  void _paintCanonicalMesh(Canvas canvas, Size size, double scanY) {
    final landmarks = MediaPipeFaceMeshGenerator.getCanonicalLandmarks();
    final connections = MediaPipeFaceMeshGenerator.getMeshConnections();

    // ── 1. Gambar Wireframe Mesh Lines (PUTIH ELEGAN sesuai referensi) ───────
    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.70 * meshRevealProgress)
      ..strokeWidth = 0.95
      ..style = PaintingStyle.stroke;

    final activeLinePaint = Paint()
      ..color = const Color(0xFF00E5FF).withValues(alpha: 0.95 * meshRevealProgress)
      ..strokeWidth = 1.3
      ..style = PaintingStyle.stroke;

    for (final conn in connections) {
      if (conn[0] < landmarks.length && conn[1] < landmarks.length) {
        final p1 = landmarks[conn[0]];
        final p2 = landmarks[conn[1]];

        final pt1 = Offset(p1.x * size.width, p1.y * size.height);
        final pt2 = Offset(p2.x * size.width, p2.y * size.height);

        final maxPtY = math.max(pt1.dy, pt2.dy);
        if (maxPtY <= size.height * (meshRevealProgress + 0.12)) {
          final isNearScan = showScanBeam &&
              ((pt1.dy - scanY).abs() < 24 || (pt2.dy - scanY).abs() < 24);
          canvas.drawLine(pt1, pt2, isNearScan ? activeLinePaint : linePaint);
        }
      }
    }

    // ── 2. Gambar 468 Titik Landmark Putih Bersinar (Node Vertices) ──────────
    final dotPaint = Paint()..style = PaintingStyle.fill;
    final glowPaint = Paint()..style = PaintingStyle.fill;

    for (int i = 0; i < landmarks.length; i++) {
      final p = landmarks[i];
      final px = p.x * size.width;
      final py = p.y * size.height;

      final distToScan = (py - scanY).abs();
      final isScanActive = showScanBeam && distToScan < 30.0;

      final revealThreshold = p.y;
      if (revealThreshold > meshRevealProgress + 0.10) continue;

      double radius = 1.8;
      Color dotColor = Colors.white.withValues(alpha: 0.92);

      if (isScanActive) {
        // Efek bersinar neon cyan saat dilewati laser
        final glowFactor = (1.0 - (distToScan / 30.0)).clamp(0.0, 1.0);
        radius = 2.4 + glowFactor * 1.8;
        dotColor = Color.lerp(Colors.white, const Color(0xFF00E5FF), glowFactor)!;

        glowPaint.color = const Color(0xFF00E5FF).withValues(alpha: 0.50 * glowFactor);
        canvas.drawCircle(Offset(px, py), radius * 2.4, glowPaint);
      } else {
        if (p.region == 'eye' || p.region == 'nose' || p.region == 'mouth') {
          radius = 2.0;
          dotColor = Colors.white;
        } else {
          radius = 1.6;
          dotColor = Colors.white.withValues(alpha: 0.85);
        }
      }

      dotPaint.color = dotColor;
      canvas.drawCircle(Offset(px, py), radius, dotPaint);
    }
  }

  void _drawScanBeam(Canvas canvas, Size size, double scanY) {
    final beamHeight = 4.0;
    final beamRect = Rect.fromLTWH(0, scanY - beamHeight / 2, size.width, beamHeight);

    final beamPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          Colors.transparent,
          const Color(0xFF00E5FF).withValues(alpha: 0.7),
          const Color(0xFF38BDF8),
          Colors.white,
          const Color(0xFF38BDF8),
          const Color(0xFF00E5FF).withValues(alpha: 0.7),
          Colors.transparent,
        ],
        stops: const [0.0, 0.15, 0.38, 0.50, 0.62, 0.85, 1.0],
      ).createShader(beamRect);

    canvas.drawRect(beamRect, beamPaint);

    final trailRect = Rect.fromLTWH(0, scanY - 24, size.width, 48);
    final trailPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.transparent,
          const Color(0xFF00E5FF).withValues(alpha: 0.18),
          const Color(0xFF38BDF8).withValues(alpha: 0.30),
          const Color(0xFF00E5FF).withValues(alpha: 0.18),
          Colors.transparent,
        ],
      ).createShader(trailRect);

    canvas.drawRect(trailRect, trailPaint);
  }

  /// Menggambar 4 sudut bracket siku warna cyan terang tebal (#00E5FF)
  /// dan kode telemetri digital vertikal seperti pada gambar referensi pengguna.
  void _drawCyberCornerBrackets(Canvas canvas, Size size) {
    const marginX = 14.0;
    const marginY = 14.0;
    const bracketLen = 42.0;
    const bracketStroke = 4.5;
    const cyanColor = Color(0xFF00E5FF);

    final bracketPaint = Paint()
      ..color = cyanColor
      ..strokeWidth = bracketStroke
      ..strokeCap = StrokeCap.square
      ..style = PaintingStyle.stroke;

    final glowPaint = Paint()
      ..color = cyanColor.withValues(alpha: 0.40)
      ..strokeWidth = bracketStroke + 3.0
      ..strokeCap = StrokeCap.square
      ..style = PaintingStyle.stroke;

    final left = marginX;
    final top = marginY;
    final right = size.width - marginX;
    final bottom = size.height - marginY;

    // Helper untuk menggambar bracket + glow
    void drawBracket(Offset p1, Offset corner, Offset p2) {
      final path = Path()
        ..moveTo(p1.dx, p1.dy)
        ..lineTo(corner.dx, corner.dy)
        ..lineTo(p2.dx, p2.dy);
      canvas.drawPath(path, glowPaint);
      canvas.drawPath(path, bracketPaint);
    }

    // Top-Left (┌)
    drawBracket(
      Offset(left, top + bracketLen),
      Offset(left, top),
      Offset(left + bracketLen, top),
    );

    // Top-Right (┐)
    drawBracket(
      Offset(right - bracketLen, top),
      Offset(right, top),
      Offset(right, top + bracketLen),
    );

    // Bottom-Left (└)
    drawBracket(
      Offset(left, bottom - bracketLen),
      Offset(left, bottom),
      Offset(left + bracketLen, bottom),
    );

    // Bottom-Right (┘)
    drawBracket(
      Offset(right - bracketLen, bottom),
      Offset(right, bottom),
      Offset(right, bottom - bracketLen),
    );

    // ── Telemetri Digital Vertikal di Sisi Kiri (seperti di gambar referensi)
    final textPainter = TextPainter(textDirection: TextDirection.ltr);
    final binaryLines = ['1', '0', '0', '1', '1', '0', '1'];
    final startY = bottom - bracketLen - 70;

    for (int i = 0; i < binaryLines.length; i++) {
      textPainter.text = TextSpan(
        text: binaryLines[i],
        style: TextStyle(
          color: cyanColor.withValues(alpha: 0.75),
          fontSize: 9.0,
          fontWeight: FontWeight.w900,
          fontFamily: 'monospace',
          letterSpacing: 1.0,
        ),
      );
      textPainter.layout();
      textPainter.paint(canvas, Offset(left + 2, startY + (i * 9.5)));
    }
  }

  @override
  bool shouldRepaint(covariant FaceMeshOverlayPainter oldDelegate) {
    return oldDelegate.scanProgress != scanProgress ||
        oldDelegate.meshRevealProgress != meshRevealProgress ||
        oldDelegate.pulseValue != pulseValue ||
        oldDelegate.activeZone != activeZone ||
        oldDelegate.showScanBeam != showScanBeam ||
        oldDelegate.liveMesh != liveMesh;
  }
}
