import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Langkah rutinitas kustom yang ditambahkan sendiri oleh pengguna.
class CustomRoutineStep {
  const CustomRoutineStep({
    required this.id,
    required this.mode, // 'am' atau 'pm'
    required this.category,
    required this.title,
    required this.activeIngredient,
  });

  final String id;
  final String mode;
  final String category;
  final String title;
  final String activeIngredient;

  Map<String, dynamic> toJson() => {
        'id': id,
        'mode': mode,
        'category': category,
        'title': title,
        'activeIngredient': activeIngredient,
      };

  factory CustomRoutineStep.fromJson(Map<String, dynamic> json) {
    return CustomRoutineStep(
      id: json['id'] as String? ?? '',
      mode: json['mode'] as String? ?? 'am',
      category: json['category'] as String? ?? 'Perawatan',
      title: json['title'] as String? ?? '',
      activeIngredient: json['activeIngredient'] as String? ?? '-',
    );
  }
}

/// Service penyimpanan permanen untuk:
/// 1. Status centang rutinitas harian (otomatis reset setiap ganti hari)
/// 2. Daftar langkah rutinitas kustom milik pengguna (AM / PM)
class RoutineStorageService {
  RoutineStorageService._();

  static const _kDoneDateKey = 'carein_routine_done_date';
  static const _kDoneIdsKey = 'carein_routine_done_ids';
  static const _kCustomStepsKey = 'carein_routine_custom_steps_v1';

  static final ValueNotifier<int> versionNotifier = ValueNotifier<int>(0);

  static Set<String> _completedToday = {};
  static List<CustomRoutineStep> _customSteps = [];
  static String _loadedDate = '';
  static bool _initialized = false;

  static String _todayKey() {
    final now = DateTime.now();
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static Future<void> ensureLoaded() async {
    final today = _todayKey();
    if (_initialized && _loadedDate == today) return;

    final prefs = await SharedPreferences.getInstance();

    // 1. Muat centang harian — reset otomatis jika tanggal sudah berganti
    final savedDate = prefs.getString(_kDoneDateKey);
    if (savedDate == today) {
      final list = prefs.getStringList(_kDoneIdsKey) ?? const <String>[];
      _completedToday = list.toSet();
    } else {
      _completedToday = {};
      await prefs.setString(_kDoneDateKey, today);
      await prefs.setStringList(_kDoneIdsKey, const <String>[]);
    }
    _loadedDate = today;

    // 2. Muat langkah kustom pengguna
    final rawCustom = prefs.getString(_kCustomStepsKey);
    if (rawCustom != null && rawCustom.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawCustom) as List<dynamic>;
        _customSteps = decoded
            .map((e) => CustomRoutineStep.fromJson(e as Map<String, dynamic>))
            .where((e) => e.id.isNotEmpty && e.title.isNotEmpty)
            .toList();
      } catch (_) {
        _customSteps = [];
      }
    } else {
      _customSteps = [];
    }

    _initialized = true;
    versionNotifier.value++;
  }

  static Set<String> get completedToday {
    if (_loadedDate.isNotEmpty && _loadedDate != _todayKey()) {
      _completedToday = {};
    }
    return Set.unmodifiable(_completedToday);
  }

  static List<CustomRoutineStep> customStepsFor(String mode) {
    return _customSteps.where((s) => s.mode == mode).toList();
  }

  static bool isDone(String stepId) => completedToday.contains(stepId);

  static Future<void> toggleDone(String stepId) async {
    await ensureLoaded();
    if (_completedToday.contains(stepId)) {
      _completedToday.remove(stepId);
    } else {
      _completedToday.add(stepId);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kDoneDateKey, _todayKey());
    await prefs.setStringList(_kDoneIdsKey, _completedToday.toList());
    versionNotifier.value++;
  }

  static Future<void> addCustomStep({
    required String mode,
    required String category,
    required String title,
    required String activeIngredient,
  }) async {
    await ensureLoaded();
    final step = CustomRoutineStep(
      id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
      mode: mode,
      category: category.trim().isEmpty ? 'Perawatan' : category.trim(),
      title: title.trim(),
      activeIngredient:
          activeIngredient.trim().isEmpty ? 'Pilihan pribadi' : activeIngredient.trim(),
    );
    _customSteps.add(step);
    await _persistCustomSteps();
  }

  static Future<void> removeCustomStep(String id) async {
    await ensureLoaded();
    _customSteps.removeWhere((s) => s.id == id);
    _completedToday.remove(id);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_kDoneIdsKey, _completedToday.toList());
    await _persistCustomSteps();
  }

  static Future<void> _persistCustomSteps() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_customSteps.map((s) => s.toJson()).toList());
    await prefs.setString(_kCustomStepsKey, encoded);
    versionNotifier.value++;
  }
}
