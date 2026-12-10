import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Palet warna tema aplikasi yang dapat dipilih pengguna secara real-time.
class AppThemePalette {
  const AppThemePalette({
    required this.id,
    required this.name,
    required this.tagline,
    required this.primary,
    required this.primaryLight,
    required this.secondary,
    required this.softPrimary,
    required this.lightPrimary,
    required this.gradientColors,
  });

  final String id;
  final String name;
  final String tagline;
  final Color primary;
  final Color primaryLight;
  final Color secondary;
  final Color softPrimary;
  final Color lightPrimary;
  final List<Color> gradientColors;

  LinearGradient get brandGradient => LinearGradient(
        colors: gradientColors,
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  static const List<AppThemePalette> presets = [
    AppThemePalette(
      id: 'aurora_glass',
      name: 'Aurora Glass',
      tagline: 'Luxury Derm & Glassmorphism (Default)',
      primary: Color(0xFF6F8BF7),
      primaryLight: Color(0xFFAACAFD),
      secondary: Color(0xFF8F80DD),
      softPrimary: Color(0xFFEEF3FF),
      lightPrimary: Color(0xFFF8F9FC),
      gradientColors: [Color(0xFF9C7CF2), Color(0xFF7C96F7)],
    ),
    AppThemePalette(
      id: 'rose_blush',
      name: 'Rose Blush',
      tagline: 'Hangat & Elegan',
      primary: Color(0xFFE8637C),
      primaryLight: Color(0xFFF472B6),
      secondary: Color(0xFFF97316),
      softPrimary: Color(0xFFFDE8ED),
      lightPrimary: Color(0xFFFFF5F7),
      gradientColors: [Color(0xFFFF9A9E), Color(0xFFE8637C), Color(0xFFD946EF)],
    ),
    AppThemePalette(
      id: 'ocean_teal',
      name: 'Ocean Teal',
      tagline: 'Klinis & Segar',
      primary: Color(0xFF0D9488),
      primaryLight: Color(0xFF2DD4BF),
      secondary: Color(0xFF0EA5E9),
      softPrimary: Color(0xFFCCFBF1),
      lightPrimary: Color(0xFFF0FDFA),
      gradientColors: [Color(0xFF2DD4BF), Color(0xFF0D9488), Color(0xFF0284C7)],
    ),
    AppThemePalette(
      id: 'royal_indigo',
      name: 'Royal Indigo',
      tagline: 'Modern & Futuristik',
      primary: Color(0xFF6366F1),
      primaryLight: Color(0xFF818CF8),
      secondary: Color(0xFFA855F7),
      softPrimary: Color(0xFFE0E7FF),
      lightPrimary: Color(0xFFEEF2FF),
      gradientColors: [Color(0xFF818CF8), Color(0xFF6366F1), Color(0xFF9333EA)],
    ),
    AppThemePalette(
      id: 'emerald_sage',
      name: 'Emerald Sage',
      tagline: 'Botanical & Alami',
      primary: Color(0xFF10B981),
      primaryLight: Color(0xFF34D399),
      secondary: Color(0xFF059669),
      softPrimary: Color(0xFFD1FAE5),
      lightPrimary: Color(0xFFECFDF5),
      gradientColors: [Color(0xFF34D399), Color(0xFF10B981), Color(0xFF047857)],
    ),
    AppThemePalette(
      id: 'sunset_amber',
      name: 'Sunset Glow',
      tagline: 'Cerah & Energik',
      primary: Color(0xFFF59E0B),
      primaryLight: Color(0xFFFBBF24),
      secondary: Color(0xFFEA580C),
      softPrimary: Color(0xFFFEF3C7),
      lightPrimary: Color(0xFFFFFBEB),
      gradientColors: [Color(0xFFFBBF24), Color(0xFFF59E0B), Color(0xFFEA580C)],
    ),
    AppThemePalette(
      id: 'cyber_sky',
      name: 'Cyber Sky',
      tagline: 'AI Tech & Jernih',
      primary: Color(0xFF0284C7),
      primaryLight: Color(0xFF38BDF8),
      secondary: Color(0xFF00E5FF),
      softPrimary: Color(0xFFE0F2FE),
      lightPrimary: Color(0xFFF0F9FF),
      gradientColors: [Color(0xFF38BDF8), Color(0xFF0284C7), Color(0xFF2563EB)],
    ),
  ];

  static AppThemePalette byId(String id) {
    return presets.firstWhere(
      (p) => p.id == id,
      orElse: () => presets.first,
    );
  }
}

/// State pengaturan tampilan & interaktivitas aplikasi.
class AppSettingsState {
  const AppSettingsState({
    required this.palette,
    required this.themeMode,
    required this.textScale,
    required this.hapticEnabled,
  });

  final AppThemePalette palette;
  final ThemeMode themeMode;
  final double textScale;
  final bool hapticEnabled;

  AppSettingsState copyWith({
    AppThemePalette? palette,
    ThemeMode? themeMode,
    double? textScale,
    bool? hapticEnabled,
  }) {
    return AppSettingsState(
      palette: palette ?? this.palette,
      themeMode: themeMode ?? this.themeMode,
      textScale: textScale ?? this.textScale,
      hapticEnabled: hapticEnabled ?? this.hapticEnabled,
    );
  }
}

/// Controller global untuk mengubah warna tema, mode gelap/terang,
/// ukuran teks, dan getaran interaktif secara langsung & tersimpan permanen.
class ThemeController {
  ThemeController._();

  static const _kPaletteKey = 'carein_palette_id';
  static const _kThemeModeKey = 'carein_theme_mode';
  static const _kTextScaleKey = 'carein_text_scale';
  static const _kHapticKey = 'carein_haptic_enabled';

  static final ValueNotifier<AppSettingsState> notifier = ValueNotifier(
    AppSettingsState(
      palette: AppThemePalette.presets.first,
      themeMode: ThemeMode.light,
      textScale: 1.0,
      hapticEnabled: true,
    ),
  );

  static AppSettingsState get state => notifier.value;
  static AppThemePalette get palette => notifier.value.palette;

  /// Muat preferensi tersimpan saat aplikasi mulai
  static Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final paletteId = prefs.getString(_kPaletteKey) ?? 'rose_blush';
      final modeIndex = prefs.getInt(_kThemeModeKey) ?? ThemeMode.light.index;
      final scale = prefs.getDouble(_kTextScaleKey) ?? 1.0;
      final haptic = prefs.getBool(_kHapticKey) ?? true;

      notifier.value = AppSettingsState(
        palette: AppThemePalette.byId(paletteId),
        themeMode: ThemeMode.values[modeIndex.clamp(0, ThemeMode.values.length - 1)],
        textScale: scale.clamp(0.88, 1.18),
        hapticEnabled: haptic,
      );
    } catch (e) {
      debugPrint('[ThemeController] Gagal memuat preferensi: $e');
    }
  }

  static Future<void> setPalette(AppThemePalette palette) async {
    if (state.hapticEnabled) HapticFeedback.selectionClick();
    notifier.value = state.copyWith(palette: palette);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kPaletteKey, palette.id);
    } catch (_) {}
  }

  static Future<void> setThemeMode(ThemeMode mode) async {
    if (state.hapticEnabled) HapticFeedback.selectionClick();
    notifier.value = state.copyWith(themeMode: mode);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kThemeModeKey, mode.index);
    } catch (_) {}
  }

  static Future<void> setTextScale(double scale) async {
    if (state.hapticEnabled) HapticFeedback.selectionClick();
    notifier.value = state.copyWith(textScale: scale.clamp(0.88, 1.18));
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_kTextScaleKey, scale);
    } catch (_) {}
  }

  static Future<void> setHapticEnabled(bool enabled) async {
    if (enabled) HapticFeedback.lightImpact();
    notifier.value = state.copyWith(hapticEnabled: enabled);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kHapticKey, enabled);
    } catch (_) {}
  }

  static void triggerHaptic() {
    if (state.hapticEnabled) {
      HapticFeedback.selectionClick();
    }
  }
}
