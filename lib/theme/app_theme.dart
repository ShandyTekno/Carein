import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'theme_controller.dart';

class AppColors {
  AppColors._();

  // === Primary Dark / Text ===
  static const navy = Color(0xFF1E1B2E); // Deep Warm Navy
  static const darkSlate = Color(0xFF2E2A40); // Warm slate

  // === Neutrals ===
  static const grey = Color(0xFF7A7289); // Elegant warm grey
  static const lightGrey = Color(0xFFA59EB3); // Light muted lavender grey

  // === Primary Brand (Default const untuk kompatibilitas) ===
  static const primary = Color(0xFFE8637C); // Elegant Rose Coral
  static const primaryLight = Color(0xFFF472B6); // Rose Pink 400
  static const softPrimary = Color(0xFFFDE8ED); // Petal Blush 100
  static const lightPrimary = Color(0xFFFFF5F7); // Feather Rose 50

  // Alias untuk backward compatibility
  static const blue = primary;
  static const blueAccent = primaryLight;
  static const softBlue = softPrimary;
  static const lightBlue = lightPrimary;

  // === Secondary ===
  static const secondary = Color(0xFFF97316); // Warm Peach Coral
  static const secondaryLight = Color(0xFFFB923C);
  static const softSecondary = Color(0xFFFFF1EB);

  // Alias
  static const purple = Color(0xFFC084FC); // Soft Lilac Glow
  static const purpleAccent = Color(0xFFE879F9);
  static const softPurple = Color(0xFFFAF5FF);
  static const lightPurple = Color(0xFFFDF4FF);

  // === Accent ===
  static const amber = Color(0xFFF59E0B); // Golden Glow

  // === Status ===
  static const rose = Color(0xFFF43F5E);
  static const softRose = Color(0xFFFFE4E6);
  static const success = Color(0xFF10B981); // Fresh mint green
  static const warning = amber;
  static const danger = Color(0xFFEF4444);

  // === Surfaces (Light) ===
  static const bg = Color(0xFFFCF8FA); // Soft porcelain cream canvas
  static const surface = Color(0xFFFFFFFF);
  static const border = Color(0xFFF3E8EE); // Delicate blush border
  static const borderLight = Color(0xFFFBF1F5); // Very subtle divider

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

    final textTheme = GoogleFonts.nunitoTextTheme(base.textTheme).apply(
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
        titleTextStyle: GoogleFonts.nunito(
          fontWeight: FontWeight.w800,
          fontSize: 18,
          color: AppColors.navy,
          letterSpacing: -0.2,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
        hintStyle: GoogleFonts.nunito(
          color: AppColors.lightGrey,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        border: _border(AppColors.border),
        enabledBorder: _border(AppColors.border),
        focusedBorder: _border(palette.primary, 1.8),
        errorBorder: _border(AppColors.danger),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: palette.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: GoogleFonts.nunito(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.1,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: palette.primary,
          backgroundColor: AppColors.surface,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          side: const BorderSide(color: AppColors.border, width: 1.4),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: GoogleFonts.nunito(
            fontSize: 14,
            fontWeight: FontWeight.w700,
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

    final textTheme = GoogleFonts.nunitoTextTheme(base.textTheme).apply(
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
        titleTextStyle: GoogleFonts.nunito(
          fontWeight: FontWeight.w800,
          fontSize: 18,
          color: AppColors.darkText,
          letterSpacing: -0.2,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.darkSurface,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
        hintStyle: GoogleFonts.nunito(
          color: AppColors.darkSubtext,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        border: _border(AppColors.darkBorder),
        enabledBorder: _border(AppColors.darkBorder),
        focusedBorder: _border(palette.primaryLight, 1.8),
        errorBorder: _border(AppColors.danger),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: palette.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: GoogleFonts.nunito(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.1,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: palette.primaryLight,
          backgroundColor: AppColors.darkSurface,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          side: const BorderSide(color: AppColors.darkBorder, width: 1.4),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: GoogleFonts.nunito(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
