import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class RoutineReminderSettings {
  const RoutineReminderSettings({
    this.morningEnabled = true,
    this.morningTime = const TimeOfDay(hour: 6, minute: 0),
    this.sunscreenEnabled = true,
    this.sunscreenTime = const TimeOfDay(hour: 12, minute: 30),
    this.nightEnabled = true,
    this.nightTime = const TimeOfDay(hour: 21, minute: 0),
    this.weeklyScanEnabled = true,
  });

  final bool morningEnabled;
  final TimeOfDay morningTime;
  final bool sunscreenEnabled;
  final TimeOfDay sunscreenTime;
  final bool nightEnabled;
  final TimeOfDay nightTime;
  final bool weeklyScanEnabled;

  RoutineReminderSettings copyWith({
    bool? morningEnabled,
    TimeOfDay? morningTime,
    bool? sunscreenEnabled,
    TimeOfDay? sunscreenTime,
    bool? nightEnabled,
    TimeOfDay? nightTime,
    bool? weeklyScanEnabled,
  }) {
    return RoutineReminderSettings(
      morningEnabled: morningEnabled ?? this.morningEnabled,
      morningTime: morningTime ?? this.morningTime,
      sunscreenEnabled: sunscreenEnabled ?? this.sunscreenEnabled,
      sunscreenTime: sunscreenTime ?? this.sunscreenTime,
      nightEnabled: nightEnabled ?? this.nightEnabled,
      nightTime: nightTime ?? this.nightTime,
      weeklyScanEnabled: weeklyScanEnabled ?? this.weeklyScanEnabled,
    );
  }
}

/// Service notifikasi lokal harian terjadwal untuk Rutinitas Skincare AM/PM,
/// Re-apply Sunscreen, dan Scan Evaluasi Mingguan (Android & iOS).
class NotificationService {
  NotificationService._();

  static const _kMorningOn = 'carein_rem_morning_on';
  static const _kMorningH = 'carein_rem_morning_h';
  static const _kMorningM = 'carein_rem_morning_m';
  static const _kSunOn = 'carein_rem_sun_on';
  static const _kSunH = 'carein_rem_sun_h';
  static const _kSunM = 'carein_rem_sun_m';
  static const _kNightOn = 'carein_rem_night_on';
  static const _kNightH = 'carein_rem_night_h';
  static const _kNightM = 'carein_rem_night_m';
  static const _kWeeklyOn = 'carein_rem_weekly_on';

  static const _idMorning = 101;
  static const _idSunscreen = 102;
  static const _idNight = 103;
  static const _idWeekly = 104;
  static const _idTest = 999;

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static final ValueNotifier<RoutineReminderSettings> notifier =
      ValueNotifier<RoutineReminderSettings>(const RoutineReminderSettings());

  static RoutineReminderSettings get current => notifier.value;

  static Future<void> initialize() async {
    await _loadSavedSettings();

    if (kIsWeb) return;
    if (_initialized) return;

    try {
      tz.initializeTimeZones();
      // Default WIB (Asia/Jakarta); fallback aman jika timezone tidak ditemukan
      try {
        tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
      } catch (_) {}

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      const initSettings = InitializationSettings(
        android: androidInit,
        iOS: darwinInit,
      );

      await _plugin.initialize(initSettings);

      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidImpl?.requestNotificationsPermission();

      _initialized = true;
      await rescheduleAll();
    } catch (e) {
      debugPrint('[NotificationService] Inisialisasi notifikasi gagal: $e');
    }
  }

  static Future<void> _loadSavedSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      notifier.value = RoutineReminderSettings(
        morningEnabled: prefs.getBool(_kMorningOn) ?? true,
        morningTime: TimeOfDay(
          hour: prefs.getInt(_kMorningH) ?? 6,
          minute: prefs.getInt(_kMorningM) ?? 0,
        ),
        sunscreenEnabled: prefs.getBool(_kSunOn) ?? true,
        sunscreenTime: TimeOfDay(
          hour: prefs.getInt(_kSunH) ?? 12,
          minute: prefs.getInt(_kSunM) ?? 30,
        ),
        nightEnabled: prefs.getBool(_kNightOn) ?? true,
        nightTime: TimeOfDay(
          hour: prefs.getInt(_kNightH) ?? 21,
          minute: prefs.getInt(_kNightM) ?? 0,
        ),
        weeklyScanEnabled: prefs.getBool(_kWeeklyOn) ?? true,
      );
    } catch (_) {}
  }

  static Future<void> updateSettings(RoutineReminderSettings next) async {
    notifier.value = next;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kMorningOn, next.morningEnabled);
      await prefs.setInt(_kMorningH, next.morningTime.hour);
      await prefs.setInt(_kMorningM, next.morningTime.minute);
      await prefs.setBool(_kSunOn, next.sunscreenEnabled);
      await prefs.setInt(_kSunH, next.sunscreenTime.hour);
      await prefs.setInt(_kSunM, next.sunscreenTime.minute);
      await prefs.setBool(_kNightOn, next.nightEnabled);
      await prefs.setInt(_kNightH, next.nightTime.hour);
      await prefs.setInt(_kNightM, next.nightTime.minute);
      await prefs.setBool(_kWeeklyOn, next.weeklyScanEnabled);
    } catch (_) {}

    await rescheduleAll();
  }

  static NotificationDetails _details() {
    const android = AndroidNotificationDetails(
      'carein_routine_channel',
      'Pengingat Rutinitas Skincare',
      channelDescription:
          'Notifikasi harian rutinitas skincare pagi, sunscreen, malam, dan scan mingguan Carein.',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );
    const ios = DarwinNotificationDetails();
    return const NotificationDetails(android: android, iOS: ios);
  }

  static tz.TZDateTime _nextInstanceOfTime(TimeOfDay time) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  /// Minggu pukul 09:00 berikutnya. Harinya tetap, jadi penjadwalan ulang setiap
  /// aplikasi dibuka tidak menggeser pengingat ke hari berikutnya.
  @visibleForTesting
  static tz.TZDateTime nextWeeklyScan(tz.TZDateTime now) {
    final days = (DateTime.sunday - now.weekday) % 7;
    final next = tz.TZDateTime(
        now.location, now.year, now.month, now.day + days, 9);
    return next.isAfter(now)
        ? next
        : tz.TZDateTime(
            now.location, now.year, now.month, now.day + days + 7, 9);
  }

  static Future<void> rescheduleAll() async {
    if (kIsWeb || !_initialized) return;
    final s = current;

    try {
      await _plugin.cancel(_idMorning);
      await _plugin.cancel(_idSunscreen);
      await _plugin.cancel(_idNight);
      await _plugin.cancel(_idWeekly);

      if (s.morningEnabled) {
        await _plugin.zonedSchedule(
          _idMorning,
          'Waktunya Rutinitas Pagi (AM)',
          'Yuk bersihkan wajah, pakai moisturizer & sunscreen agar kulit tetap sehat hari ini!',
          _nextInstanceOfTime(s.morningTime),
          _details(),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      }

      if (s.sunscreenEnabled) {
        await _plugin.zonedSchedule(
          _idSunscreen,
          'Pengingat Re-apply Sunscreen',
          'Sudah siang nih! Aplikasikan ulang sunscreen SPF 30+ untuk lindungi kulit dari UV.',
          _nextInstanceOfTime(s.sunscreenTime),
          _details(),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      }

      if (s.nightEnabled) {
        await _plugin.zonedSchedule(
          _idNight,
          'Waktunya Rutinitas Malam (PM)',
          'Jangan lupa cuci muka & pakai serum malam sebelum tidur untuk regenerasi kulit.',
          _nextInstanceOfTime(s.nightTime),
          _details(),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      }

      if (s.weeklyScanEnabled) {
        await _plugin.zonedSchedule(
          _idWeekly,
          'Saatnya Scan Wajah Mingguan Carein',
          'Pantau perkembangan skor kulit & 6 parameter dermatologismu minggu ini!',
          nextWeeklyScan(tz.TZDateTime.now(tz.local)),
          _details(),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        );
      }
    } catch (e) {
      debugPrint('[NotificationService] Gagal menjadwalkan notifikasi: $e');
    }
  }

  /// Kirim notifikasi langsung sekarang (untuk tes & demo Expo Kampus).
  static Future<bool> showTestNotification() async {
    if (kIsWeb) return false;
    if (!_initialized) {
      await initialize();
    }
    if (!_initialized) return false;
    try {
      await _plugin.show(
        _idTest,
        'Pengingat Rutinitas Pagi Carein',
        'Waktunya pakai Cleanser, Moisturizer & Sunscreen SPF 50+. Yuk centang rutinitasmu!',
        _details(),
      );
      return true;
    } catch (e) {
      debugPrint('[NotificationService] Gagal kirim tes notifikasi: $e');
      return false;
    }
  }
}
