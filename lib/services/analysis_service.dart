import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/supabase_config.dart';
import '../models/dummy_models.dart';
import 'app_settings_service.dart';

/// Hasil status penyimpanan analisis kulit
class SaveAnalysisStatus {
  final bool isSavedToCloud;
  final String message;
  final String? errorDetails;

  const SaveAnalysisStatus({
    required this.isSavedToCloud,
    required this.message,
    this.errorDetails,
  });
}

enum ClearHistoryStatus {
  success,

  /// Data riwayat terhapus, tetapi ada foto yang masih tersisa di Supabase Storage.
  photosRemain,

  /// Tidak ada yang dihapus karena Supabase tidak bisa dihubungi.
  failed,
}

/// Service untuk menyimpan dan memuat riwayat analisis kulit dari Supabase.
class AnalysisService {
  AnalysisService._();

  static const _kLocalHistoryKey = 'carein_local_analysis_history_v1';
  static const _guestScope = 'lokal';
  static const _bucket = 'skin_photos';
  static const _photoLinkSeconds = 60 * 60 * 24;

  /// Pemilik riwayat yang sedang dimuat (ID akun Supabase atau [_guestScope]).
  static String? _loadedScope;

  /// Cache lokal hasil analisis milik akun aktif (tersimpan permanen di perangkat).
  static final List<AnalysisResult> _localHistory = [];

  /// Naik setiap kali riwayat berubah agar semua tab ikut diperbarui.
  static final ValueNotifier<int> versionNotifier = ValueNotifier<int>(0);

  static List<AnalysisResult> get history => List.unmodifiable(_localHistory);
  static bool get hasResult => _localHistory.isNotEmpty;

  /// Status penyimpanan terakhir untuk inspeksi UI
  static SaveAnalysisStatus? lastSaveStatus;

  static String get _scope =>
      SupabaseConfig.client?.auth.currentUser?.id ?? _guestScope;

  static String _keyFor(String scope) => '${_kLocalHistoryKey}_$scope';

  /// Muat riwayat lokal milik akun aktif dari perangkat.
  static Future<void> loadLocalHistory() async {
    final scope = _scope;
    if (_loadedScope == scope) return;
    _loadedScope = scope;
    _localHistory.clear();
    try {
      final prefs = await SharedPreferences.getInstance();
      // Versi lama memakai satu kunci untuk semua akun: pindahkan sekali saja.
      final raw =
          prefs.getString(_keyFor(scope)) ?? prefs.getString(_kLocalHistoryKey);
      final hadLegacy = await prefs.remove(_kLocalHistoryKey);
      if (_loadedScope != scope || raw == null || raw.isEmpty) return;
      final parsed = (jsonDecode(raw) as List<dynamic>)
          .map((e) => _fromLocalJson(e as Map<String, dynamic>))
          .where((r) => !_isSampleData(r));
      _localHistory.addAll(parsed);
      if (hadLegacy) await _persistLocalHistory();
    } catch (e) {
      debugPrint('[AnalysisService] Gagal muat riwayat lokal: $e');
    } finally {
      versionNotifier.value++;
    }
  }

  /// Versi lama ikut menyimpan data contoh sebagai riwayat asli.
  static bool _isSampleData(AnalysisResult r) => DummyData.history.any((d) =>
      d.date == r.date && d.score == r.score && d.insight == r.insight);

  /// Tamu mendapat sesi anonim saat menyimpan: riwayatnya ikut pindah ke sesi itu.
  static Future<void> _moveGuestHistoryTo(String userId) async {
    _loadedScope = userId;
    await _persistLocalHistory();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_keyFor(_guestScope));
    } catch (_) {}
  }

  static Future<void> _persistLocalHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // Hasil yang belum ada di cloud diutamakan agar tidak hilang saat dipangkas
      final trimmed = [
        for (final (i, r) in _localHistory.indexed)
          if (i < 15 || r.localOnly) r,
      ].take(30);
      final encoded = jsonEncode(trimmed.map(_toLocalJson).toList());
      await prefs.setString(_keyFor(_loadedScope ?? _scope), encoded);
    } catch (e) {
      debugPrint('[AnalysisService] Gagal simpan riwayat lokal: $e');
    }
  }

  static Map<String, dynamic> _toLocalJson(AnalysisResult r) {
    // Hindari base64 super besar > 600KB agar SharedPreferences tetap ringan
    String? safeUrl = r.imageUrl;
    if (safeUrl != null &&
        safeUrl.startsWith('data:image') &&
        safeUrl.length > 600000) {
      safeUrl = null;
    }
    return {
      'date': r.date,
      'score': r.score,
      'skin_type': r.skinType,
      'insight': r.insight,
      'image_url': safeUrl,
      'created_at': r.createdAt?.toIso8601String(),
      'local_only': r.localOnly,
      'metrics': r.metrics
          .map((m) => {
                'label': m.label,
                'level': m.level,
                'value': m.value,
                'is_estimate': m.isEstimate,
              })
          .toList(),
    };
  }

  static AnalysisResult _fromLocalJson(Map<String, dynamic> json) {
    final rawMetrics = (json['metrics'] as List<dynamic>?) ?? const [];
    final metrics = rawMetrics.map((m) {
      final map = m as Map<String, dynamic>;
      final label = map['label'] as String? ?? 'Metrik';
      final value = (map['value'] as num?)?.toDouble() ?? 0.0;
      final level = map['level'] as String? ?? _level(value * 100);
      return SkinMetric(
        label: label,
        level: level,
        value: value,
        icon: _iconForLabel(label),
        isEstimate: map['is_estimate'] as bool? ?? false,
      );
    }).toList();

    final imageUrl = json['image_url'] as String?;
    return AnalysisResult(
      date: json['date'] as String? ?? '-',
      score: (json['score'] as num?)?.toInt() ?? 0,
      skinType: json['skin_type'] as String? ?? 'Normal',
      insight: json['insight'] as String? ?? '',
      imageUrl: imageUrl,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
      localOnly: json['local_only'] as bool? ??
          !(imageUrl?.startsWith('http') ?? false),
      metrics: metrics,
    );
  }

  static IconData _iconForLabel(String label) {
    final l = label.toLowerCase();
    if (l.contains('acne') || l.contains('jerawat')) {
      return Icons.bubble_chart_rounded;
    }
    if (l.contains('oil') || l.contains('minyak')) {
      return Icons.water_drop_outlined;
    }
    if (l.contains('dull') || l.contains('kusam')) {
      return Icons.wb_sunny_outlined;
    }
    if (l.contains('spot') || l.contains('flek')) return Icons.blur_on_rounded;
    if (l.contains('red') || l.contains('kemerahan')) {
      return Icons.favorite_rounded;
    }
    return Icons.grain_rounded;
  }

  /// Tutup riwayat akun aktif saat logout. Riwayat Tamu dihapus dari HP karena
  /// tidak ada akun untuk membukanya lagi, sedangkan riwayat akun lain tetap aman.
  static Future<void> endSession() async {
    final user = SupabaseConfig.client?.auth.currentUser;
    if (user == null || user.isAnonymous) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(_keyFor(_scope));
      } catch (_) {}
    }
    _localHistory.clear();
    _loadedScope = null;
    lastSaveStatus = null;
    versionNotifier.value++;
  }

  /// Hasil analisis paling mutakhir, atau [AnalysisResult.empty] jika belum pernah scan.
  static AnalysisResult get latestResult =>
      _localHistory.isNotEmpty ? _localHistory.first : AnalysisResult.empty;

  // ── Simpan ─────────────────────────────────────────────────────────────────

  /// Menyimpan [result] ke Supabase database beserta fotonya jika tersedia.
  /// Otomatis mencoba Anonymous Sign-In jika pengguna belum login.
  static Future<SaveAnalysisStatus> saveAnalysis(
    AnalysisResult result, {
    Uint8List? imageBytes,
  }) async {
    final saveToCloud = AppSettingsService.savePhotosToCloud;
    await loadLocalHistory();

    // Mode Privasi Lokal HP Saja: foto & hasil tidak diunggah ke Supabase
    if (!saveToCloud) {
      String? localImageUrl = result.imageUrl;
      if (imageBytes != null) {
        localImageUrl = 'data:image/jpeg;base64,${base64Encode(imageBytes)}';
      }
      await _addToHistory(
          result.copyWith(imageUrl: localImageUrl, localOnly: true));
      const status = SaveAnalysisStatus(
        isSavedToCloud: false,
        message: 'Mode Lokal HP Saja: foto & hasil disimpan permanen di perangkat ini.',
      );
      lastSaveStatus = status;
      debugPrint('[AnalysisService] 🔒 ${status.message}');
      return status;
    }

    final client = SupabaseConfig.client;
    String? userId = client?.auth.currentUser?.id;

    // Jika user belum login, coba auto-authenticate via Anonymous Sign-In
    if (client != null && userId == null) {
      try {
        debugPrint('[AnalysisService] User belum login, mencoba Anonymous Sign-In Supabase...');
        final authRes = await client.auth.signInAnonymously();
        userId = authRes.user?.id;
        if (userId != null) await _moveGuestHistoryTo(userId);
        debugPrint('[AnalysisService] ✅ Anonymous Sign-In berhasil. User ID: $userId');
      } catch (e) {
        debugPrint('[AnalysisService] Anonymous Sign-In tidak aktif di Supabase: $e');
      }
    }

    // 1. Simpan foto ke Supabase Storage atau Data URI base64
    String? finalImageUrl = result.imageUrl;
    String? photoPath;
    if (imageBytes != null) {
      if (client != null && userId != null) {
        try {
          final fileName = '$userId/${DateTime.now().millisecondsSinceEpoch}.jpg';
          await client.storage.from(_bucket).uploadBinary(
                fileName,
                imageBytes,
                fileOptions: const FileOptions(
                  contentType: 'image/jpeg',
                ),
              );
          photoPath = fileName;
          finalImageUrl = await _signedPhotoUrl(client, fileName);
          debugPrint('[AnalysisService] ✅ Foto berhasil disimpan di Supabase Storage.');
        } catch (storageErr) {
          debugPrint('[AnalysisService] ℹ️ Storage "skin_photos" belum aktif ($storageErr). Menggunakan Data URI base64...');
          final b64 = base64Encode(imageBytes);
          finalImageUrl = 'data:image/jpeg;base64,$b64';
        }
      } else {
        // Mode offline/lokal tanpa login Supabase: simpan sebagai Data URI base64
        final b64 = base64Encode(imageBytes);
        finalImageUrl = 'data:image/jpeg;base64,$b64';
        debugPrint('[AnalysisService] ✅ Foto disimpan secara lokal (Data URI base64) untuk riwayat.');
      }
    }

    final updatedResult =
        result.copyWith(imageUrl: finalImageUrl, localOnly: true);

    // 2. Selalu tambahkan ke cache lokal permanen terlebih dahulu
    await _addToHistory(updatedResult);

    if (client == null) {
      final status = SaveAnalysisStatus(
        isSavedToCloud: false,
        message: 'Supabase belum diinisialisasi atau URL/Key belum aktif.',
        errorDetails: 'SupabaseConfig.client is null',
      );
      lastSaveStatus = status;
      debugPrint('[AnalysisService] ⚠️ ${status.message}');
      return status;
    }

    if (userId == null) {
      final status = SaveAnalysisStatus(
        isSavedToCloud: false,
        message: 'Belum login akun Supabase (Anonymous Sign-In masih nonaktif).',
        errorDetails:
            'Data tersimpan di lokal HP. Agar tersimpan ke Cloud Supabase: '
            '(1) Login menggunakan Email & Password di halaman Masuk, ATAU '
            '(2) Aktifkan "Anonymous Sign-Ins" di Supabase Dashboard → Authentication → Providers.',
      );
      lastSaveStatus = status;
      debugPrint('[AnalysisService] ⚠️ ${status.message}');
      return status;
    }

    double metricValue(String keyword) {
      try {
        final k = keyword.toLowerCase();
        return updatedResult.metrics
                .firstWhere(
                    (m) => m.label.toLowerCase().contains(k))
                .value *
            100.0;
      } catch (_) {
        return 0.0;
      }
    }

    // 3. Simpan baris ke tabel `skin_analysis`
    try {
      final dataPayload = <String, dynamic>{
        'user_id': userId,
        'score': updatedResult.score,
        'skin_type': updatedResult.skinType,
        'insight': updatedResult.insight,
        // Simpan lokasi filenya, bukan tautan, karena tautan foto privat kedaluwarsa
        if (photoPath != null || finalImageUrl != null)
          'image_url': photoPath ?? finalImageUrl,
        'acne': metricValue('acne'),
        'oiliness': metricValue('oil'),
        'dullness': metricValue('dull') > 0 ? metricValue('dull') : metricValue('dry'),
        'dark_spot': metricValue('spot') > 0 ? metricValue('spot') : metricValue('flek'),
        'redness': metricValue('red') > 0 ? metricValue('red') : metricValue('kemerahan'),
        'texture': metricValue('texture'),
      };

      try {
        await client.from('skin_analysis').insert(dataPayload);
      } catch (insertErr) {
        // Toleransi jika user belum menjalankan migrasi kolom image_url di Supabase
        if (insertErr.toString().contains('image_url')) {
          debugPrint('[AnalysisService] Kolom image_url belum ada di Supabase. Menyimpan data teks terlebih dahulu...');
          dataPayload.remove('image_url');
          await client.from('skin_analysis').insert(dataPayload);
        } else {
          rethrow;
        }
      }

      final index = _localHistory.indexOf(updatedResult);
      if (index != -1) {
        _localHistory[index] = updatedResult.copyWith(localOnly: false);
        await _persistLocalHistory();
      }

      const status = SaveAnalysisStatus(
        isSavedToCloud: true,
        message: 'Hasil analisis & foto berhasil tersimpan di tabel skin_analysis Supabase.',
      );
      lastSaveStatus = status;
      debugPrint('[AnalysisService] ✅ ${status.message}');
      return status;
    } catch (e) {
      String readableError = e.toString();
      String solution = '';

      if (readableError.contains('relation') && readableError.contains('does not exist')) {
        solution = 'Tabel "skin_analysis" belum dibuat di Supabase. Jalankan script di docs/supabase_schema.sql pada Supabase SQL Editor.';
      } else if (readableError.contains('row-level security') || readableError.contains('policy')) {
        solution = 'Row Level Security (RLS) memblokir penyimpanan. Pastikan policy INSERT di docs/supabase_schema.sql sudah dijalankan.';
      } else if (readableError.contains('foreign key') || readableError.contains('auth.users')) {
        solution = 'User ID tidak terdaftar di tabel auth.users Supabase.';
      } else if (readableError.contains('JWT') || readableError.contains('apikey') || readableError.contains('401')) {
        solution = 'Kredensial API Key Supabase tidak valid atau kedaluwarsa.';
      }

      final status = SaveAnalysisStatus(
        isSavedToCloud: false,
        message: 'Gagal menyimpan ke Supabase database.',
        errorDetails: solution.isNotEmpty ? '$solution\n(Teknis: $readableError)' : readableError,
      );
      lastSaveStatus = status;
      debugPrint('[AnalysisService] ❌ Gagal simpan ke Supabase: $readableError');
      if (solution.isNotEmpty) {
        debugPrint('[AnalysisService] 💡 Solusi: $solution');
      }
      return status;
    }
  }

  static Future<void> _addToHistory(AnalysisResult result) async {
    _localHistory.insert(0, result);
    await _persistLocalHistory();
    versionNotifier.value++;
  }

  // ── Foto privat ────────────────────────────────────────────────────────────

  /// Lokasi file di bucket dari nilai kolom image_url. Data lama berisi tautan
  /// publik lengkap, data baru hanya lokasi file. Null jika bukan foto di bucket.
  @visibleForTesting
  static String? photoPathOf(String? imageUrl) {
    if (imageUrl == null || imageUrl.isEmpty || imageUrl.startsWith('data:')) {
      return null;
    }
    if (!imageUrl.startsWith('http')) return imageUrl;
    final match =
        RegExp('/object/(?:public|sign)/$_bucket/([^?]+)').firstMatch(imageUrl);
    return match == null ? null : Uri.decodeComponent(match.group(1)!);
  }

  static Future<String?> _signedPhotoUrl(
      SupabaseClient client, String? imageUrl) async {
    final path = photoPathOf(imageUrl);
    if (path == null) return imageUrl;
    try {
      return await client.storage
          .from(_bucket)
          .createSignedUrl(path, _photoLinkSeconds);
    } catch (e) {
      debugPrint('[AnalysisService] Tautan foto gagal dibuat: $e');
      return imageUrl;
    }
  }

  /// Hapus semua foto milik [userId]. False jika masih ada foto yang tertinggal.
  static Future<bool> _deletePhotos(SupabaseClient client, String userId) async {
    final bucket = client.storage.from(_bucket);
    try {
      while (true) {
        final files = await bucket.list(path: userId);
        if (files.isEmpty) return true;
        final removed = await bucket
            .remove([for (final f in files) '$userId/${f.name}']);
        if (removed.isEmpty) return false;
      }
    } catch (e) {
      debugPrint('[AnalysisService] Foto gagal dihapus: $e');
      return false;
    }
  }

  // ── Baca ───────────────────────────────────────────────────────────────────

  /// Memuat riwayat analisis dari Supabase (atau lokal permanen jika mode Lokal HP Saja aktif).
  static Future<List<AnalysisResult>> fetchHistory() async {
    await loadLocalHistory();
    if (!AppSettingsService.savePhotosToCloud) {
      return List.from(_localHistory);
    }

    final client = SupabaseConfig.client;
    if (client == null) {
      debugPrint('[AnalysisService] Supabase tidak terkonfigurasi, pakai data lokal.');
      return List.from(_localHistory);
    }

    final userId = client.auth.currentUser?.id;
    if (userId == null) {
      debugPrint('[AnalysisService] Belum ada user terotentikasi di Supabase, pakai data lokal.');
      return List.from(_localHistory);
    }

    try {
      final rows = await client
          .from('skin_analysis')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .limit(30);

      final cloud = await Future.wait(rows.map((row) async {
        final result = _fromRow(row);
        return result.copyWith(
            imageUrl: await _signedPhotoUrl(client, result.imageUrl));
      }));
      if (_scope != userId) return history; // akun berganti saat memuat

      final merged = mergeHistory(cloud, _localHistory);
      _localHistory
        ..clear()
        ..addAll(merged);
      await _persistLocalHistory();
      versionNotifier.value++;
      debugPrint('[AnalysisService] ✅ Berhasil memuat ${cloud.length} riwayat dari Supabase.');
      return history;
    } catch (e) {
      debugPrint('[AnalysisService] ⚠️ Gagal fetch dari Supabase: $e');
      return List.from(_localHistory);
    }
  }

  /// Gabungkan riwayat cloud dengan hasil yang hanya ada di HP, terbaru lebih dulu.
  @visibleForTesting
  static List<AnalysisResult> mergeHistory(
      List<AnalysisResult> cloud, List<AnalysisResult> local) {
    final all = [...cloud, ...local.where((r) => r.localOnly)];
    final order = {for (var i = 0; i < all.length; i++) all[i]: i};
    final epoch = DateTime.fromMillisecondsSinceEpoch(0);
    return all
      ..sort((a, b) {
        final byDate = (b.createdAt ?? epoch).compareTo(a.createdAt ?? epoch);
        return byDate != 0 ? byDate : order[a]!.compareTo(order[b]!);
      });
  }

  /// Hapus semua riwayat dan foto milik user saat ini dari Supabase & lokal.
  static Future<ClearHistoryStatus> clearHistory() async {
    final client = SupabaseConfig.client;
    final userId = client?.auth.currentUser?.id;
    var status = ClearHistoryStatus.success;

    if (client != null && userId != null) {
      try {
        await client.from('skin_analysis').delete().eq('user_id', userId);
      } catch (e) {
        debugPrint('[AnalysisService] ⚠️ Gagal hapus dari Supabase: $e');
        return ClearHistoryStatus.failed;
      }
      if (!await _deletePhotos(client, userId)) {
        status = ClearHistoryStatus.photosRemain;
      }
    }

    _localHistory.clear();
    await _persistLocalHistory();
    versionNotifier.value++;
    return status;
  }

  // ── Konversi ────────────────────────────────────────────────────────────────

  /// Parse baris dari Supabase menjadi [AnalysisResult]
  static AnalysisResult _fromRow(Map<String, dynamic> row) {
    final createdAt =
        DateTime.tryParse(row['created_at'] as String? ?? '')?.toLocal() ??
            DateTime.now();

    final date =
        '${createdAt.day} ${_monthName(createdAt.month)} ${createdAt.year}';

    final acne = (row['acne'] as num?)?.toDouble() ?? 0.0;
    final oiliness = (row['oiliness'] as num?)?.toDouble() ?? 0.0;
    final dullness = (row['dullness'] as num?)?.toDouble() ?? 0.0;
    final darkSpot = (row['dark_spot'] as num?)?.toDouble() ?? 0.0;
    final redness = (row['redness'] as num?)?.toDouble() ?? 0.0;
    final texture = (row['texture'] as num?)?.toDouble() ?? 0.0;
    final imageUrl = row['image_url'] as String?;

    return AnalysisResult(
      date: date,
      score: (row['score'] as num?)?.toInt() ?? 0,
      skinType: row['skin_type'] as String? ?? 'Unknown',
      insight: row['insight'] as String? ?? '',
      imageUrl: imageUrl,
      createdAt: createdAt,
      metrics: [
        SkinMetric(
          label: 'Acne (Jerawat)',
          level: _level(acne),
          value: acne / 100,
          icon: Icons.bubble_chart_rounded,
        ),
        SkinMetric(
          label: 'Oiliness (Minyak)',
          level: _level(oiliness),
          value: oiliness / 100,
          icon: Icons.water_drop_outlined,
        ),
        SkinMetric(
          label: 'Dullness (Kusam)',
          level: _level(dullness),
          value: dullness / 100,
          icon: Icons.wb_sunny_outlined,
        ),
        SkinMetric(
          label: 'Dark Spots (Flek Hitam)',
          level: _level(darkSpot),
          value: darkSpot / 100,
          icon: Icons.blur_on_rounded,
        ),
        SkinMetric(
          label: 'Redness (Kemerahan)',
          level: _level(redness),
          value: redness / 100,
          icon: Icons.favorite_rounded,
        ),
        SkinMetric(
          label: 'Texture Roughness (Tekstur)',
          level: _level(texture),
          value: texture / 100,
          icon: Icons.grain_rounded,
        ),
      ],
    );
  }

  static String _level(double v) {
    if (v < 35) return 'Low';
    if (v < 65) return 'Moderate';
    return 'High';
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

