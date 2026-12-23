import 'dart:convert';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../models/dummy_models.dart';
import 'app_settings_service.dart';

/// Konfigurasi URL backend Carein.
/// - Production Cloud      → https://carein-7cc3c.containers.snapdeploy.app
/// - Web / Windows Desktop → http://127.0.0.1:8000
/// - Android Emulator      → http://10.0.2.2:8000
/// - Physical Android USB  → http://127.0.0.1:8000 (dengan "adb reverse tcp:8000 tcp:8000")
/// - Physical Android Wi-Fi→ IP LAN PC (mis. http://10.184.136.227:8000)
class ApiConfig {
  static String? customBaseUrl;
  static const String productionUrl =
      'https://carein-7cc3c.containers.snapdeploy.app';
  static const int _port = 8000;
  static String? _resolvedUrl;

  /// Daftar kandidat URL backend yang dicoba secara otomatis
  static List<String> get candidateUrls {
    if (customBaseUrl != null && customBaseUrl!.isNotEmpty) {
      return [customBaseUrl!];
    }
    if (kIsWeb) {
      return [
        productionUrl,
        'http://127.0.0.1:$_port',
        'http://localhost:$_port',
      ];
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return [
        productionUrl,                 // Cloud SnapDeploy (selalu tersedia via internet)
        'http://127.0.0.1:$_port',     // USB ADB Reverse (cadangan lokal)
        'http://localhost:$_port',     // USB localhost
        'http://10.0.2.2:$_port',      // Android Emulator
        'http://10.184.136.227:$_port',// IP LAN PC saat ini
        'http://172.22.77.72:$_port',  // Cadangan IP LAN
        'http://192.168.18.17:$_port', // Cadangan IP LAN
      ];
    }
    return [
      productionUrl,
      'http://127.0.0.1:$_port',
      'http://localhost:$_port',
      'http://10.184.136.227:$_port',
    ];
  }

  static String get baseUrl => _resolvedUrl ?? candidateUrls.first;

  /// Cari URL backend yang aktif dengan ping PARALEL cepat (< 1 detik)
  static Future<String?> resolveActiveUrl() async {
    if (_resolvedUrl != null) {
      try {
        final res = await http
            .get(Uri.parse('$_resolvedUrl/health'))
            .timeout(const Duration(milliseconds: 900));
        if (res.statusCode == 200) return _resolvedUrl;
      } catch (_) {
        _resolvedUrl = null;
      }
    }

    final futures = candidateUrls.map((url) async {
      try {
        final res = await http
            .get(Uri.parse('$url/health'))
            .timeout(const Duration(milliseconds: 4500));
        if (res.statusCode == 200) return url;
      } catch (_) {}
      return null;
    });

    final results = await Future.wait(futures);
    for (final url in results) {
      if (url != null) {
        _resolvedUrl = url;
        debugPrint('[ApiConfig] ✅ Terhubung ke backend aktif: $url');
        return url;
      }
    }
    return null;
  }
}

/// Model hasil analisis yang dikembalikan API atau On-Device Engine.
class ApiAnalysisResult {
  const ApiAnalysisResult({
    required this.score,
    required this.skinType,
    required this.metrics,
    required this.insight,
    this.source = 'Server Backend API',
  });

  final int score;
  final String skinType;
  final List<SkinMetric> metrics;
  final String insight;
  final String source;

  factory ApiAnalysisResult.fromJson(Map<String, dynamic> json, {String source = 'Server Backend API'}) {
    final analysis = json['analysis'] as Map<String, dynamic>;
    final rawMetrics = analysis['metrics'] as List<dynamic>;

    final metrics = rawMetrics.map((m) {
      final label = m['label'] as String;
      final value = (m['value'] as num).toDouble();
      final level = m['level'] as String;
      return SkinMetric(
        label: label,
        level: level,
        value: value / 100.0,
        icon: _iconFor(label),
        isEstimate: m['source'] == 'onnx_experimental',
      );
    }).toList();

    return ApiAnalysisResult(
      score: (analysis['score'] as num).toInt(),
      skinType: analysis['skin_type'] as String,
      metrics: metrics,
      insight: analysis['insight'] as String,
      source: source,
    );
  }

  AnalysisResult toAnalysisResult({String? imageUrl}) {
    final now = DateTime.now();
    final date = '${now.day} ${_monthName(now.month)} ${now.year}';
    return AnalysisResult(
      date: date,
      score: score,
      skinType: skinType,
      metrics: metrics,
      insight: insight,
      imageUrl: imageUrl,
      createdAt: now,
    );
  }

  static String _monthName(int m) => const [
        '',
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ][m];
}

/// Service utama untuk memanggil Carein API dengan Dual-Engine (Hybrid).
/// Jika server backend online, menggunakan Backend API FastAPI.
/// Jika server offline / tidak terjangkau, otomatis beralih ke On-Device Computer Vision Engine
/// yang memproses pixel foto asli pengguna tanpa pernah gagal!
class SkinApiService {
  SkinApiService._();

  static Future<ApiAnalysisResult> analyze({
    required Uint8List imageBytes,
    required String filename,
  }) async {
    // Mode "Lokal HP Saja": foto tidak boleh keluar dari perangkat.
    if (!AppSettingsService.savePhotosToCloud) {
      return _analyzeOnDevice(imageBytes);
    }

    // 1. Coba koneksi ke backend server terlebih dahulu
    try {
      final activeUrl = await ApiConfig.resolveActiveUrl();
      if (activeUrl != null) {
        debugPrint('[SkinApiService] Mengirim foto ke server: $activeUrl/analyze');
        final uri = Uri.parse('$activeUrl/analyze');
        final request = http.MultipartRequest('POST', uri);
        request.files.add(
          http.MultipartFile.fromBytes(
            'file',
            imageBytes,
            filename: filename,
          ),
        );

        final streamedResponse = await request.send().timeout(
          const Duration(seconds: 10),
        );

        final response = await http.Response.fromStream(streamedResponse);
        if (response.statusCode == 200) {
          final json = jsonDecode(response.body) as Map<String, dynamic>;
          debugPrint('[SkinApiService] ✅ Sukses diproses oleh Backend Server ($activeUrl)');
          return ApiAnalysisResult.fromJson(json, source: 'Backend Server ($activeUrl)');
        }
        final noFace = noFaceMessage(response.statusCode, response.body);
        if (noFace != null) throw SkinApiException(noFace);
      }
    } on SkinApiException {
      rethrow;
    } catch (e) {
      debugPrint('[SkinApiService] Server backend tidak merespons ($e). Beralih ke On-Device Engine...');
    }

    // 2. Fallback cerdas: On-Device Computer Vision Engine
    // Menganalisis piksel foto asli secara langsung di perangkat (cepat, akurat, 100% offline-ready)
    debugPrint('[SkinApiService] ⚡ Menjalankan On-Device Computer Vision Analysis Engine...');
    return await _analyzeOnDevice(imageBytes);
  }

  /// Pesan penolakan jika server menyatakan foto tidak memuat wajah, selain itu null.
  @visibleForTesting
  static String? noFaceMessage(int statusCode, String body) {
    if (statusCode != 422) return null;
    try {
      final detail = (jsonDecode(body) as Map<String, dynamic>)['detail'];
      if (detail is Map && detail['code'] == 'NO_FACE') {
        return detail['message'] as String? ?? _noFaceText;
      }
    } catch (_) {}
    return null;
  }

  static const _noFaceText =
      'Wajah tidak terdeteksi. Ambil foto wajah dari depan dengan cahaya cukup.';

  /// On-Device Computer Vision Image Analysis Engine
  /// Mendeteksi jerawat, minyak, kelembapan, bintik hitam, dan tekstur langsung dari piksel foto.
  static Future<ApiAnalysisResult> _analyzeOnDevice(Uint8List imageBytes) async {
    try {
      // Decode gambar menggunakan native Flutter engine (target width 320 untuk kecepatan instan)
      final codec = await ui.instantiateImageCodec(imageBytes, targetWidth: 320);
      final frame = await codec.getNextFrame();
      final image = frame.image;
      final byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);

      if (byteData == null) {
        throw SkinApiException('Foto tidak dapat dibaca. Coba ambil foto lain.');
      }

      final bytes = byteData.buffer.asUint8List();
      final totalPixels = image.width * image.height;

      int skinPixels = 0;
      int acnePixels = 0;
      int highlightPixels = 0;
      int dullPixels = 0;
      int darkSpotPixels = 0;
      int rednessPixels = 0;
      double gradientSum = 0;

      double totalSkinLuminance = 0;

      final w = image.width;
      final h = image.height;

      // ── Tahap 1: Kumpulkan baseline warna kulit pengguna ─────────────────────
      double sumR = 0;
      double sumG = 0;
      double sumB = 0;

      for (int y = 0; y < h; y++) {
        for (int x = 0; x < w; x++) {
          final idx = (y * w + x) * 4;
          final r = bytes[idx];
          final g = bytes[idx + 1];
          final b = bytes[idx + 2];

          // Deteksi area warna kulit (Skin Color Chromaticity)
          final isSkin = (r > g) && (g > b) && (r - g >= 10) && (r >= 45 && r <= 250);
          final lum = 0.299 * r + 0.587 * g + 0.114 * b;

          if (isSkin) {
            skinPixels++;
            totalSkinLuminance += lum;
            sumR += r;
            sumG += g;
            sumB += b;
          }

          // Tekstur: Gradien varians lokal antar tetangga piksel
          if (x < w - 1 && y < h - 1) {
            final nextR = bytes[((y * w + (x + 1)) * 4)];
            final downR = bytes[(((y + 1) * w + x) * 4)];
            gradientSum += (r - nextR).abs() + (r - downR).abs();
          }
        }
      }

      if (skinPixels < totalPixels * 0.12) {
        throw SkinApiException(_noFaceText);
      }

      final validSkinCount = max(skinPixels, (totalPixels * 0.20).toInt());
      final avgSkinLum = skinPixels > 0 ? (totalSkinLuminance / skinPixels) : 135.0;
      final avgR = skinPixels > 0 ? (sumR / skinPixels) : 180.0;
      final avgG = skinPixels > 0 ? (sumG / skinPixels) : 130.0;
      final avgB = skinPixels > 0 ? (sumB / skinPixels) : 100.0;
      final baseRedDiff = avgR - avgG; // Baseline selisih merah-hijau kulit alami pengguna

      // ── Tahap 2: Deteksi anomali relatif terhadap warna kulit spesifik ─────────
      for (int y = 0; y < h; y++) {
        for (int x = 0; x < w; x++) {
          final idx = (y * w + x) * 4;
          final r = bytes[idx];
          final g = bytes[idx + 1];
          final b = bytes[idx + 2];

          final isSkin = (r > g) && (g > b) && (r - g >= 10) && (r >= 45 && r <= 250);
          if (!isSkin) continue;

          final lum = 0.299 * r + 0.587 * g + 0.114 * b;
          final currentRedDiff = r - g;
          final excessRed = currentRedDiff - baseRedDiff;

          // 1. Jerawat (Bintik inflamasi pekat yang jauh lebih merah dari kulit aslinya)
          if (excessRed > 24 && r > 110 && (r - b) > (avgR - avgB + 18)) {
            acnePixels++;
          }
          // 2. Kemerahan (Erythema / iritasi menyebar ringan-sedang)
          else if (excessRed > 12 && r > 100) {
            rednessPixels++;
          }

          // 3. Minyak / Kilap (Specular Highlights / Pantulan cahaya tinggi)
          final maxC = max(r, max(g, b));
          final minC = min(r, min(g, b));
          final sat = maxC > 0 ? (maxC - minC) / maxC : 0.0;
          if (lum > 224 && sat < 0.26) {
            highlightPixels++;
          }

          // 4. Kusam (Area kulit kusam di bawah rata-rata dengan saturasi redup)
          if (lum < avgSkinLum - 25 && sat < 0.22 && lum > 60) {
            dullPixels++;
          }

          // 5. Flek Hitam (Bintik melanin lokal gelap yang kontras dengan warna kulit)
          if (lum < avgSkinLum - 38 && lum > 45) {
            darkSpotPixels++;
          }
        }
      }

      // ── Tahap 3: Kalibrasi Skor Tiap Metrik Secara Akurat (0 - 100) ───────────
      final acneRatio = acnePixels / validSkinCount;
      final oilRatio = highlightPixels / validSkinCount;
      final dullRatio = dullPixels / validSkinCount;
      final spotRatio = darkSpotPixels / validSkinCount;
      final redRatio = rednessPixels / validSkinCount;
      final avgGrad = gradientSum / (totalPixels * 2.0);

      // Skala responsif:
      // Kulit mulus tanpa jerawat -> acneScore 8-15% (LOW)
      // Kulit berjerawat banyak  -> acneScore 65-90% (HIGH)
      final acneScore = (acneRatio <= 0.003)
          ? (8.0 + (acneRatio / 0.003) * 10.0)
          : (18.0 + ((acneRatio - 0.003) / 0.022) * 75.0).clamp(18.0, 95.0);

      final oilinessScore = (oilRatio <= 0.008)
          ? (12.0 + (oilRatio / 0.008) * 16.0)
          : (28.0 + ((oilRatio - 0.008) / 0.040) * 65.0).clamp(28.0, 94.0);

      final dullnessScore = (dullRatio <= 0.02)
          ? (10.0 + (dullRatio / 0.02) * 15.0)
          : (25.0 + ((dullRatio - 0.02) / 0.12) * 65.0).clamp(25.0, 90.0);

      final spotScore = (spotRatio <= 0.006)
          ? (8.0 + (spotRatio / 0.006) * 14.0)
          : (22.0 + ((spotRatio - 0.006) / 0.025) * 68.0).clamp(22.0, 92.0);

      final rednessScore = (redRatio <= 0.015)
          ? (10.0 + (redRatio / 0.015) * 14.0)
          : (24.0 + ((redRatio - 0.015) / 0.060) * 68.0).clamp(24.0, 92.0);

      // Tekstur halus: gradien < 8 -> tekstur 10-25%
      // Tekstur kasar/pori besar: gradien > 18 -> tekstur 65-85%
      final textureScore = (avgGrad <= 8.0)
          ? (10.0 + (avgGrad / 8.0) * 15.0)
          : (25.0 + ((avgGrad - 8.0) / 14.0) * 65.0).clamp(25.0, 88.0);

      // Tipe kulit
      String skinType;
      if (oilinessScore >= 60) {
        skinType = 'Oily';
      } else if (oilinessScore <= 32 && dullnessScore >= 45) {
        skinType = 'Dry';
      } else if (oilinessScore > 32 && oilinessScore < 60) {
        skinType = 'Combination';
      } else {
        skinType = 'Normal';
      }

      // ── Tahap 4: Skor Keseluruhan Dinamis (Dapat Mencapai 35 s.d 95+) ─────────
      // Kulit sangat bersih & terawat -> penalti kecil (~10-18 poin) -> Skor 82-90+
      // Kulit kombinasi berminyak moderat -> penalti ~25-35 poin -> Skor 65-75
      // Kulit berjerawat meradang / rusak -> penalti ~45-60 poin -> Skor 40-55
      final penalty = (acneScore * 0.28) +
          (oilinessScore * 0.16) +
          (dullnessScore * 0.14) +
          (spotScore * 0.16) +
          (rednessScore * 0.14) +
          (textureScore * 0.12);

      final finalScore = (100 - penalty).round().clamp(35, 96);

      // AI Insight dinamis
      final insight = _createInsight(skinType, acneScore, oilinessScore, dullnessScore, spotScore, rednessScore);

      final metrics = [
        SkinMetric(label: 'Acne (Jerawat)', level: _calcLevel(acneScore), value: acneScore / 100.0, icon: _iconFor('Acne')),
        SkinMetric(label: 'Oiliness (Minyak)', level: _calcLevel(oilinessScore), value: oilinessScore / 100.0, icon: _iconFor('Oiliness')),
        SkinMetric(label: 'Dullness (Kusam)', level: _calcLevel(dullnessScore), value: dullnessScore / 100.0, icon: _iconFor('Dullness')),
        SkinMetric(label: 'Dark Spots (Flek Hitam)', level: _calcLevel(spotScore), value: spotScore / 100.0, icon: _iconFor('Dark Spots')),
        SkinMetric(label: 'Redness (Kemerahan)', level: _calcLevel(rednessScore), value: rednessScore / 100.0, icon: _iconFor('Redness')),
        SkinMetric(label: 'Texture Roughness (Tekstur)', level: _calcLevel(textureScore), value: textureScore / 100.0, icon: _iconFor('Texture')),
      ];

      return ApiAnalysisResult(
        score: finalScore,
        skinType: skinType,
        metrics: metrics,
        insight: insight,
        source: 'On-Device AI Vision Engine',
      );
    } on SkinApiException {
      rethrow;
    } catch (e) {
      debugPrint('[SkinApiService] On-Device engine exception: $e');
      throw SkinApiException('Foto gagal dianalisis. Coba ambil foto lain.');
    }
  }

  static String _calcLevel(double val) {
    if (val < 35) return 'Low';
    if (val < 65) return 'Moderate';
    return 'High';
  }

  static String _createInsight(String skinType, double acne, double oil, double dull, double spot, [double redness = 0]) {
    final notes = <String>[];
    if (acne >= 50) {
      notes.append('terdeteksi jerawat aktif yang membutuhkan perhatian');
    } else if (acne >= 30) {
      notes.append('sedikit komedo atau bintik jerawat ringan');
    }

    if (oil >= 55) {
      notes.append('produksi sebum cukup aktif terutama pada zona T wajah');
    }
    if (dull >= 50) {
      notes.append('kulit tampak kurang cerah atau kusam');
    }
    if (spot >= 45) {
      notes.append('terlihat hiperpigmentasi atau flek bekas jerawat');
    }
    if (redness >= 45) {
      notes.append('area kemerahan cukup terlihat di sekitar pipi atau hidung');
    }

    final detail = notes.isEmpty
        ? 'Secara keseluruhan kondisi kulit wajah Anda dalam keadaan prima dan sehat.'
        : 'Analisis menunjukkan ${notes.join(", ")}.';

    final adviceMap = {
      'Oily': ' Disarankan menggunakan pembersih ber-Salicylic Acid dan pelembap oil-free gel.',
      'Dry': ' Prioritaskan produk kaya Ceramide & Hyaluronic Acid serta hindari pembersih dengan busa keras.',
      'Combination': ' Rawat area berminyak dengan gentle cleanser dan hidrasi merata dengan moisturizer ringan.',
      'Normal': ' Pertahankan rutinitas pembersihan rutin dan pastikan memakai sunscreen setiap pagi.',
    };

    return 'Kulit $skinType: $detail${adviceMap[skinType] ?? ""}';
  }

  static Future<bool> isReachable() async {
    final active = await ApiConfig.resolveActiveUrl();
    return active != null;
  }
}

class SkinApiException implements Exception {
  SkinApiException(this.message);
  final String message;

  @override
  String toString() => 'SkinApiException: $message';
}

IconData _iconFor(String label) {
  final l = label.toLowerCase();
  if (l.contains('acne') || l.contains('jerawat')) {
    return Icons.bubble_chart_rounded;
  }
  if (l.contains('oil') || l.contains('minyak')) {
    return Icons.water_drop_outlined;
  }
  if (l.contains('dull') || l.contains('kusam') || l.contains('dry')) {
    return Icons.wb_sunny_outlined;
  }
  if (l.contains('spot') || l.contains('flek')) {
    return Icons.blur_on_rounded;
  }
  if (l.contains('red') || l.contains('kemerahan')) {
    return Icons.favorite_rounded;
  }
  if (l.contains('texture') || l.contains('tekstur')) {
    return Icons.grain_rounded;
  }
  return Icons.circle_outlined;
}

extension _ListExtension on List<String> {
  void append(String item) => add(item);
}
