import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/supabase_config.dart';
import '../models/dummy_models.dart';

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

/// Service untuk menyimpan dan memuat riwayat analisis kulit dari Supabase.
class AnalysisService {
  AnalysisService._();

  /// Cache lokal hasil analisis selama sesi berlangsung.
  static final List<AnalysisResult> _localHistory = List.from(DummyData.history);

  /// Status penyimpanan terakhir untuk inspeksi UI
  static SaveAnalysisStatus? lastSaveStatus;

  /// Reset cache lokal saat berganti akun / logout
  static void resetSession() {
    _localHistory.clear();
    lastSaveStatus = null;
  }

  /// Hasil analisis paling mutakhir dari pengguna saat ini
  static AnalysisResult get latestResult =>
      _localHistory.isNotEmpty ? _localHistory.first : DummyData.latest;

  // ── Simpan ─────────────────────────────────────────────────────────────────

  /// Menyimpan [result] ke Supabase database beserta fotonya jika tersedia.
  /// Otomatis mencoba Anonymous Sign-In jika pengguna belum login.
  static Future<SaveAnalysisStatus> saveAnalysis(
    AnalysisResult result, {
    Uint8List? imageBytes,
  }) async {
    final client = SupabaseConfig.client;
    String? userId = client?.auth.currentUser?.id;

    // Jika user belum login, coba auto-authenticate via Anonymous Sign-In
    if (client != null && userId == null) {
      try {
        debugPrint('[AnalysisService] User belum login, mencoba Anonymous Sign-In Supabase...');
        final authRes = await client.auth.signInAnonymously();
        userId = authRes.user?.id;
        debugPrint('[AnalysisService] ✅ Anonymous Sign-In berhasil. User ID: $userId');
      } catch (e) {
        debugPrint('[AnalysisService] Anonymous Sign-In tidak aktif di Supabase: $e');
      }
    }

    // 1. Simpan foto ke Supabase Storage atau Data URI base64
    String? finalImageUrl = result.imageUrl;
    if (imageBytes != null) {
      if (client != null && userId != null) {
        try {
          final fileName = '$userId/${DateTime.now().millisecondsSinceEpoch}.jpg';
          await client.storage.from('skin_photos').uploadBinary(
                fileName,
                imageBytes,
                fileOptions: const FileOptions(
                  contentType: 'image/jpeg',
                  upsert: true,
                ),
              );
          finalImageUrl = client.storage.from('skin_photos').getPublicUrl(fileName);
          debugPrint('[AnalysisService] ✅ Foto berhasil disimpan di Supabase Storage: $finalImageUrl');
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

    final updatedResult = AnalysisResult(
      date: result.date,
      score: result.score,
      skinType: result.skinType,
      metrics: result.metrics,
      insight: result.insight,
      imageUrl: finalImageUrl,
    );

    // 2. Selalu tambahkan ke cache lokal terlebih dahulu
    _localHistory.insert(0, updatedResult);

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
        if (finalImageUrl != null) 'image_url': finalImageUrl,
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

      final status = const SaveAnalysisStatus(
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

  // ── Baca ───────────────────────────────────────────────────────────────────

  /// Memuat riwayat analisis dari Supabase.
  static Future<List<AnalysisResult>> fetchHistory() async {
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

      if (rows.isEmpty) {
        debugPrint('[AnalysisService] Riwayat di Supabase masih kosong untuk user $userId.');
        return List.from(_localHistory);
      }

      final results = rows.map<AnalysisResult>((row) => _fromRow(row)).toList();
      _localHistory
        ..clear()
        ..addAll(results);
      debugPrint('[AnalysisService] ✅ Berhasil memuat ${results.length} riwayat dari Supabase.');
      return results;
    } catch (e) {
      debugPrint('[AnalysisService] ⚠️ Gagal fetch dari Supabase: $e');
      return List.from(_localHistory);
    }
  }

  /// Hapus semua riwayat milik user saat ini dari Supabase.
  static Future<bool> clearHistory() async {
    final client = SupabaseConfig.client;
    final userId = client?.auth.currentUser?.id;

    if (client == null || userId == null) {
      _localHistory.clear();
      return false;
    }

    try {
      await client.from('skin_analysis').delete().eq('user_id', userId);
      _localHistory.clear();
      return true;
    } catch (e) {
      debugPrint('[AnalysisService] ⚠️ Gagal hapus dari Supabase: $e');
      return false;
    }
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

