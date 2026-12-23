import 'dart:convert';

import 'package:carein/models/dummy_models.dart';
import 'package:carein/services/analysis_service.dart';
import 'package:carein/services/api_service.dart';
import 'package:carein/services/app_settings_service.dart';
import 'package:carein/services/notification_service.dart';
import 'package:carein/services/recommendation_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

AnalysisResult _scan(int score, {DateTime? at, bool localOnly = false}) =>
    AnalysisResult(
      date: '1 Jan 2027',
      score: score,
      skinType: 'Normal',
      metrics: const [],
      insight: 'uji $score',
      createdAt: at,
      localOnly: localOnly,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AnalysisService.endSession();
    await AppSettingsService.setSavePhotosToCloud(false);
  });

  test('pengguna baru tidak melihat riwayat contoh', () async {
    expect(await AnalysisService.fetchHistory(), isEmpty);
    expect(AnalysisService.hasResult, isFalse);
    expect(AnalysisService.latestResult.score, 0);
    // Layar rutinitas dan produk harus tetap bisa dibuka
    final routine =
        RecommendationService.getPersonalizedRoutine(AnalysisResult.empty);
    expect(routine.morningProducts, isNotEmpty);
  });

  test('data contoh dari versi lama dibuang, hasil asli dipertahankan',
      () async {
    Map<String, dynamic> row(AnalysisResult r) => {
          'date': r.date,
          'score': r.score,
          'skin_type': r.skinType,
          'insight': r.insight,
          'metrics': [],
        };
    SharedPreferences.setMockInitialValues({
      'carein_local_analysis_history_v1':
          jsonEncode([row(_scan(66)), ...DummyData.history.map(row)]),
    });
    final items = await AnalysisService.fetchHistory();
    expect(items.map((r) => r.score), [66]);
  });

  test('hasil scan baru memberi tahu semua tab dan bertahan', () async {
    var notified = 0;
    void listener() => notified++;
    AnalysisService.versionNotifier.addListener(listener);
    await AnalysisService.saveAnalysis(_scan(71));
    AnalysisService.versionNotifier.removeListener(listener);
    expect(notified, greaterThan(0));
    expect(AnalysisService.latestResult.score, 71);
  });

  test('logout Tamu menghapus riwayat dari HP', () async {
    await AnalysisService.saveAnalysis(_scan(71));
    await AnalysisService.endSession();
    expect(await AnalysisService.fetchHistory(), isEmpty);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys().where((k) => k.contains('history')), isEmpty);
  });

  test('riwayat cloud tidak menghapus hasil yang hanya ada di HP', () {
    final merged = AnalysisService.mergeHistory(
      [_scan(1, at: DateTime(2027, 1, 3)), _scan(2, at: DateTime(2027, 1, 1))],
      [
        _scan(3, at: DateTime(2027, 1, 2), localOnly: true),
        _scan(4, at: DateTime(2027, 1, 3)),
        _scan(5, localOnly: true),
      ],
    );
    expect(merged.map((r) => r.score), [1, 3, 2, 5]);
  });

  test('lokasi foto terbaca dari data lama dan baru', () {
    const base = 'https://x.supabase.co/storage/v1/object';
    expect(AnalysisService.photoPathOf('u1/9.jpg'), 'u1/9.jpg');
    expect(AnalysisService.photoPathOf('$base/public/skin_photos/u1/9.jpg'),
        'u1/9.jpg');
    expect(
        AnalysisService.photoPathOf('$base/sign/skin_photos/u1/9.jpg?token=a'),
        'u1/9.jpg');
    expect(AnalysisService.photoPathOf('data:image/jpeg;base64,AA'), isNull);
    expect(AnalysisService.photoPathOf('https://lain.com/a.jpg'), isNull);
  });

  test('hanya penolakan wajah yang dianggap foto tanpa wajah', () {
    const body = '{"detail":{"code":"NO_FACE","message":"Wajah tidak ada"}}';
    expect(SkinApiService.noFaceMessage(422, body), 'Wajah tidak ada');
    expect(SkinApiService.noFaceMessage(500, body), isNull);
    expect(SkinApiService.noFaceMessage(422, '{"detail":"lain"}'), isNull);
  });

  test('foto rusak menghasilkan pesan galat, bukan skor contoh', () {
    expect(
      SkinApiService.analyze(
          imageBytes: Uint8List.fromList([1, 2, 3]), filename: 'x.jpg'),
      throwsA(isA<SkinApiException>()),
    );
  });

  test('pengingat mingguan selalu jatuh di hari Minggu berikutnya', () {
    tzdata.initializeTimeZones();
    final wib = tz.getLocation('Asia/Jakarta');
    for (var day = 20; day <= 27; day++) {
      for (final hour in [8, 9, 20]) {
        final now = tz.TZDateTime(wib, 2026, 12, day, hour);
        final next = NotificationService.nextWeeklyScan(now);
        expect(next.weekday, DateTime.sunday);
        expect(next.hour, 9);
        expect(next.isAfter(now), isTrue);
        expect(next.difference(now).inDays, lessThanOrEqualTo(7));
      }
    }
  });
}
