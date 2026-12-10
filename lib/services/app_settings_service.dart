import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_service.dart';

/// Pengaturan sistem aplikasi Carein (tersimpan permanen di perangkat).
class AppSystemSettings {
  const AppSystemSettings({
    this.autoFlashOnScan = true,
    this.showFaceMeshOverlay = true,
    this.savePhotosToCloud = true,
    this.customBackendUrl = '',
  });

  /// Nyalakan flash (LED belakang / Screen Flash depan) otomatis saat scan.
  final bool autoFlashOnScan;

  /// Tampilkan overlay jaring 468 titik Google ML Kit Face Mesh saat kamera aktif.
  final bool showFaceMeshOverlay;

  /// True = simpan foto wajah & riwayat ke Cloud Supabase.
  /// False = simpan foto wajah secara lokal di perangkat saja (privasi ekstra).
  final bool savePhotosToCloud;

  /// URL backend custom (opsional, mis. IP LAN atau URL Cloud Render/Railway).
  final String customBackendUrl;

  AppSystemSettings copyWith({
    bool? autoFlashOnScan,
    bool? showFaceMeshOverlay,
    bool? savePhotosToCloud,
    String? customBackendUrl,
  }) {
    return AppSystemSettings(
      autoFlashOnScan: autoFlashOnScan ?? this.autoFlashOnScan,
      showFaceMeshOverlay: showFaceMeshOverlay ?? this.showFaceMeshOverlay,
      savePhotosToCloud: savePhotosToCloud ?? this.savePhotosToCloud,
      customBackendUrl: customBackendUrl ?? this.customBackendUrl,
    );
  }
}

class AppSettingsService {
  AppSettingsService._();

  static const _kAutoFlash = 'carein_sys_auto_flash';
  static const _kFaceMesh = 'carein_sys_face_mesh';
  static const _kSaveCloud = 'carein_sys_save_photos_cloud';
  static const _kCustomUrl = 'carein_sys_custom_backend_url';

  static final ValueNotifier<AppSystemSettings> notifier =
      ValueNotifier<AppSystemSettings>(const AppSystemSettings());

  static AppSystemSettings get current => notifier.value;
  static bool get autoFlashOnScan => current.autoFlashOnScan;
  static bool get showFaceMeshOverlay => current.showFaceMeshOverlay;
  static bool get savePhotosToCloud => current.savePhotosToCloud;
  static String get customBackendUrl => current.customBackendUrl;

  static Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final autoFlash = prefs.getBool(_kAutoFlash) ?? true;
      final faceMesh = prefs.getBool(_kFaceMesh) ?? true;
      final saveCloud = prefs.getBool(_kSaveCloud) ?? true;
      final customUrl = (prefs.getString(_kCustomUrl) ?? '').trim();

      ApiConfig.customBaseUrl = customUrl.isEmpty ? null : customUrl;
      notifier.value = AppSystemSettings(
        autoFlashOnScan: autoFlash,
        showFaceMeshOverlay: faceMesh,
        savePhotosToCloud: saveCloud,
        customBackendUrl: customUrl,
      );
    } catch (_) {}
  }

  static Future<void> setAutoFlash(bool value) async {
    notifier.value = current.copyWith(autoFlashOnScan: value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kAutoFlash, value);
  }

  static Future<void> setShowFaceMesh(bool value) async {
    notifier.value = current.copyWith(showFaceMeshOverlay: value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kFaceMesh, value);
  }

  static Future<void> setSavePhotosToCloud(bool value) async {
    notifier.value = current.copyWith(savePhotosToCloud: value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kSaveCloud, value);
  }

  static Future<void> setCustomBackendUrl(String url) async {
    final cleaned = url.trim().replaceAll(RegExp(r'/+$'), '');
    ApiConfig.customBaseUrl = cleaned.isEmpty ? null : cleaned;
    notifier.value = current.copyWith(customBackendUrl: cleaned);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kCustomUrl, cleaned);
  }
}
