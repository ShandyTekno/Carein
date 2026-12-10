import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'theme_controller.dart';

class AppColors {
  AppColors._();

  // === Primary Dark / Text (Aurora Glassmorphism Ink) ===
  static const navy = Color(0xFF111318); // Primary Ink
  static const darkSlate = Color(0xFF262932);

  // === Neutrals ===
  static const grey = Color(0xFF4E5563); // Secondary Ink
  static const lightGrey = Color(0xFF6E7482); // Muted Ink

  // === Primary Brand (Aurora Glassmorphism Signature) ===
  static const primary = Color(0xFF6F8BF7); // Brand Blue
  static const primaryLight = Color(0xFFAACAFD); // Brand Blue Light
  static const softPrimary = Color(0xFFEEF3FF);
  static const lightPrimary = Color(0xFFF8F9FC);

  // === Aurora Mesh Pastels ===
  static const auroraSky = Color(0xFFA1C5FF);
  static const auroraSkySoft = Color(0xFFD9E7F4);
  static const auroraPeach = Color(0xFFF5E3D9);
  static const auroraViolet = Color(0xFF8F80DD);
  static const auroraOrchid = Color(0xFFE3C9F8);
  static const auroraLavenderSoft = Color(0xFFD8CDED);

  // === Meter & Laser ===
  static const meterFilled = Color(0xFF7899C6);
  static const meterFilledHi = Color(0xFF7C9BF0);
  static const meterEmpty = Color(0xFFE5D5EF);
  static const laserCore = Color(0xFF7486EC);

  // === 6 Dermatological Metric Pastels ===
  static const metricHydration = Color(0xFF84A1FF);
  static const metricAcne = Color(0xFFEE9CA2);
  static const metricTexture = Color(0xFFE87DF5);
  static const metricBarrier = Color(0xFF8ED4CA);
  static const metricSpots = Color(0xFFB388FF);
  static const metricOil = Color(0xFFF2B477);

  // Alias untuk backward compatibility
  static const blue = primary;
  static const blueAccent = primaryLight;
  static const softBlue = softPrimary;
  static const lightBlue = lightPrimary;

  // === Secondary ===
  static const secondary = Color(0xFF8F80DD); // Aurora Violet
  static const secondaryLight = Color(0xFFB388FF);
  static const softSecondary = Color(0xFFF3EBFF);

  // Alias
  static const purple = Color(0xFF9C7CF2);
  static const purpleAccent = Color(0xFFE6ADFF);
  static const softPurple = Color(0xFFF3EBFF);
  static const lightPurple = Color(0xFFFDF2FF);

  // === Accent ===
  static const amber = Color(0xFFF2B477);

  // === Status ===
  static const rose = Color(0xFFEE5D6C);
  static const softRose = Color(0xFFFFF1F3);
  static const success = Color(0xFF2E8E7E);
  static const warning = Color(0xFFE9AA6A);
  static const danger = Color(0xFFEE5D6C);

  // === Surfaces (Light Aurora Canvas) ===
  static const bg = Color(0xFFF8F9FC);
  static const surface = Color(0xFFFFFFFF);
  static const border = Color(0xFFEAECEF);
  static const borderLight = Color(0xFFF2F4F8);

  // === Surfaces (Dark Mode) ===
  static const darkBg = Color(0xFF0B1120);
  static const darkSurface = Color(0xFF151E32);
  static const darkSurfaceElevated = Color(0xFF1E293B);
  static const darkBorder = Color(0xFF26334D);
  static const darkText = Color(0xFFF8FAFC);
  static const darkSubtext = Color(0xFF94A3B8);
}

class AppTheme {
  AppTheme._();

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color textPrimary(BuildContext context) =>
      isDark(context) ? AppColors.darkText : AppColors.navy;

  static Color textSecondary(BuildContext context) =>
      isDark(context) ? AppColors.darkSubtext : AppColors.grey;

  static Color surfaceColor(BuildContext context) =>
      isDark(context) ? AppColors.darkSurface : AppColors.surface;

  static Color bgColor(BuildContext context) =>
      isDark(context) ? AppColors.darkBg : AppColors.bg;

  static Color borderColor(BuildContext context) =>
      isDark(context) ? AppColors.darkBorder : AppColors.border;

  /// Dynamic brand gradient mengikuti palet warna yang dipilih user
  static LinearGradient get brandGradient =>
      ThemeController.palette.brandGradient;

  /// Dynamic hero gradient mengikuti palet warna yang dipilih user
  static LinearGradient get heroGradient =>
      ThemeController.palette.brandGradient;

  /// Soft multi-layer shadow — adaptif terhadap tema aktif
  static List<BoxShadow> get softShadow => [
        BoxShadow(
          color: const Color(0xFF1A2332).withValues(alpha: 0.05),
          blurRadius: 14,
          offset: const Offset(0, 4),
        ),
        BoxShadow(
          color: ThemeController.palette.primary.withValues(alpha: 0.06),
          blurRadius: 22,
          offset: const Offset(0, 8),
        ),
      ];

  /// Medium shadow for interactive cards
  static List<BoxShadow> get elevatedShadow => [
        BoxShadow(
          color: const Color(0xFF1A2332).withValues(alpha: 0.08),
          blurRadius: 20,
          offset: const Offset(0, 6),
        ),
        BoxShadow(
          color: ThemeController.palette.primary.withValues(alpha: 0.14),
          blurRadius: 32,
          offset: const Offset(0, 12),
        ),
      ];

  /// Brand glow for CTA buttons
  static List<BoxShadow> get brandGlow => [
        BoxShadow(
          color: ThemeController.palette.primary.withValues(alpha: 0.32),
          blurRadius: 20,
          offset: const Offset(0, 6),
        ),
      ];

  /// Card decoration — clean, rounded, warm
  static BoxDecoration card({
    Color? color,
    double radius = 20,
    Border? border,
    List<BoxShadow>? shadow,
    Gradient? gradient,
  }) {
    return BoxDecoration(
      color: gradient == null ? (color ?? AppColors.surface) : null,
      gradient: gradient,
      borderRadius: BorderRadius.circular(radius),
      border: border ?? Border.all(color: AppColors.border, width: 1),
      boxShadow: shadow ?? softShadow,
    );
  }

  /// Adaptive card yang otomatis menyesuaikan Dark Mode & Light Mode
  static BoxDecoration adaptiveCard(
    BuildContext context, {
    double radius = 20,
    Gradient? gradient,
  }) {
    final dark = isDark(context);
    return BoxDecoration(
      color: gradient == null
          ? (dark ? AppColors.darkSurface : AppColors.surface)
          : null,
      gradient: gradient,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: dark ? AppColors.darkBorder : AppColors.border,
        width: 1,
      ),
      boxShadow: dark ? [] : softShadow,
    );
  }

  /// Soft warm gradient for feature cards
  static const LinearGradient softCardGradient = LinearGradient(
    colors: [Color(0xFFFFFFFF), Color(0xFFFDF6F8)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static OutlineInputBorder _border(Color c, [double w = 1]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: c, width: w),
    );
  }

  static ThemeData get light => buildLight(ThemeController.palette);

  static ThemeData buildLight(AppThemePalette palette) {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: palette.primary,
        primary: palette.primary,
        secondary: palette.secondary,
        surface: AppColors.surface,
        brightness: Brightness.light,
      ),
    );

    final textTheme = GoogleFonts.plusJakartaSansTextTheme(base.textTheme).apply(
      bodyColor: AppColors.navy,
      displayColor: AppColors.navy,
    );

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.bg,
      cardColor: AppColors.surface,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        foregroundColor: AppColors.navy,
        titleTextStyle: GoogleFonts.plusJakartaSans(
          fontWeight: FontWeight.w600,
          fontSize: 16,
          color: AppColors.navy,
          letterSpacing: -0.2,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.86),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: GoogleFonts.plusJakartaSans(
          color: AppColors.lightGrey,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
        border: _border(Colors.white.withValues(alpha: 0.94)),
        enabledBorder: _border(Colors.white.withValues(alpha: 0.94)),
        focusedBorder: _border(palette.primary, 1.5),
        errorBorder: _border(AppColors.danger),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: palette.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: palette.primary,
          backgroundColor: Colors.white.withValues(alpha: 0.88),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          side: const BorderSide(color: AppColors.border, width: 1.2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  static ThemeData buildDark(AppThemePalette palette) {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: palette.primary,
        primary: palette.primaryLight,
        secondary: palette.secondary,
        surface: AppColors.darkSurface,
        brightness: Brightness.dark,
      ),
    );

    final textTheme = GoogleFonts.plusJakartaSansTextTheme(base.textTheme).apply(
      bodyColor: AppColors.darkText,
      displayColor: AppColors.darkText,
    );

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.darkBg,
      cardColor: AppColors.darkSurface,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        foregroundColor: AppColors.darkText,
        titleTextStyle: GoogleFonts.plusJakartaSans(
          fontWeight: FontWeight.w600,
          fontSize: 16,
          color: AppColors.darkText,
          letterSpacing: -0.2,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.darkSurface,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: GoogleFonts.plusJakartaSans(
          color: AppColors.darkSubtext,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
        border: _border(AppColors.darkBorder),
        enabledBorder: _border(AppColors.darkBorder),
        focusedBorder: _border(palette.primaryLight, 1.5),
        errorBorder: _border(AppColors.danger),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: palette.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: palette.primaryLight,
          backgroundColor: AppColors.darkSurface,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          side: const BorderSide(color: AppColors.darkBorder, width: 1.2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
