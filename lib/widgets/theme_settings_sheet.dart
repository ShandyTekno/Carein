import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/supabase_config.dart';
import '../theme/app_theme.dart';
import '../theme/theme_controller.dart';

/// Bottom Sheet interaktif untuk mengatur Warna Tema, Mode Gelap/Terang,
/// Ukuran Teks, Getar Interaktif, dan Status Cloud Supabase.
class ThemeSettingsSheet extends StatelessWidget {
  const ThemeSettingsSheet({super.key});

  static Future<void> show(BuildContext context) {
    ThemeController.triggerHaptic();
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const ThemeSettingsSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppSettingsState>(
      valueListenable: ThemeController.notifier,
      builder: (context, settings, _) {
        final dark = AppTheme.isDark(context);
        final palette = settings.palette;
        final surface = dark ? AppColors.darkSurface : Colors.white;
        final cardBg = dark ? AppColors.darkBg : AppColors.bg;
        final border = dark ? AppColors.darkBorder : AppColors.border;
        final textPrimary = AppTheme.textPrimary(context);
        final textSecondary = AppTheme.textSecondary(context);

        final client = SupabaseConfig.client;
        final supaUser = client?.auth.currentUser;
        final isCloudConnected = client != null && supaUser != null;

        return DraggableScrollableSheet(
          initialChildSize: 0.78,
          minChildSize: 0.5,
          maxChildSize: 0.92,
          expand: false,
          builder: (context, scrollController) {
            return Container(
              decoration: BoxDecoration(
                color: surface,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                border: Border(top: BorderSide(color: border, width: 1)),
              ),
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(22, 14, 22, 32),
                children: [
                  // Handle bar
                  Center(
                    child: Container(
                      width: 44,
                      height: 4.5,
                      decoration: BoxDecoration(
                        color: border,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Header
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          gradient: palette.brandGradient,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: palette.primary.withValues(alpha: 0.30),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Icon(Icons.palette_rounded,
                            color: Colors.white, size: 22),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Tema & Pengaturan Tampilan',
                              style: GoogleFonts.nunito(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: textPrimary,
                              ),
                            ),
                            Text(
                              'Sesuaikan warna, mode gelap & kenyamanan layar',
                              style: GoogleFonts.nunito(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  // ── 1. Pilih Warna Tema Aplikasi ──────────────────────────
                  Text(
                    'Warna Tema Aplikasi',
                    style: GoogleFonts.nunito(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 1.25,
                    ),
                    itemCount: AppThemePalette.presets.length,
                    itemBuilder: (context, i) {
                      final p = AppThemePalette.presets[i];
                      final isSelected = p.id == palette.id;
                      return GestureDetector(
                        onTap: () => ThemeController.setPalette(p),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? p.primary.withValues(alpha: dark ? 0.22 : 0.10)
                                : cardBg,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isSelected ? p.primary : border,
                              width: isSelected ? 2.0 : 1.0,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  gradient: p.brandGradient,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: p.primary.withValues(alpha: 0.35),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: isSelected
                                    ? const Icon(Icons.check_rounded,
                                        color: Colors.white, size: 18)
                                    : null,
                              ),
                              const SizedBox(height: 7),
                              Text(
                                p.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.nunito(
                                  fontSize: 11.5,
                                  fontWeight: isSelected
                                      ? FontWeight.w900
                                      : FontWeight.w700,
                                  color: isSelected ? p.primary : textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 22),

                  // ── 2. Mode Tampilan (Terang / Gelap / Sistem) ────────────
                  Text(
                    'Mode Tampilan',
                    style: GoogleFonts.nunito(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _ModeOption(
                        icon: Icons.light_mode_rounded,
                        label: 'Terang',
                        isSelected: settings.themeMode == ThemeMode.light,
                        palette: palette,
                        cardBg: cardBg,
                        border: border,
                        textPrimary: textPrimary,
                        onTap: () => ThemeController.setThemeMode(ThemeMode.light),
                      ),
                      const SizedBox(width: 10),
                      _ModeOption(
                        icon: Icons.dark_mode_rounded,
                        label: 'Gelap',
                        isSelected: settings.themeMode == ThemeMode.dark,
                        palette: palette,
                        cardBg: cardBg,
                        border: border,
                        textPrimary: textPrimary,
                        onTap: () => ThemeController.setThemeMode(ThemeMode.dark),
                      ),
                      const SizedBox(width: 10),
                      _ModeOption(
                        icon: Icons.brightness_auto_rounded,
                        label: 'Sistem',
                        isSelected: settings.themeMode == ThemeMode.system,
                        palette: palette,
                        cardBg: cardBg,
                        border: border,
                        textPrimary: textPrimary,
                        onTap: () => ThemeController.setThemeMode(ThemeMode.system),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  // ── 3. Ukuran Teks Responsif ──────────────────────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Ukuran Teks',
                        style: GoogleFonts.nunito(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: textPrimary,
                        ),
                      ),
                      Text(
                        settings.textScale < 0.96
                            ? 'Kecil'
                            : (settings.textScale > 1.05 ? 'Besar' : 'Normal'),
                        style: GoogleFonts.nunito(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: palette.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _ScaleChip(
                        label: 'Aa Kecil',
                        value: 0.92,
                        current: settings.textScale,
                        palette: palette,
                        cardBg: cardBg,
                        border: border,
                        textPrimary: textPrimary,
                      ),
                      const SizedBox(width: 10),
                      _ScaleChip(
                        label: 'Aa Normal',
                        value: 1.0,
                        current: settings.textScale,
                        palette: palette,
                        cardBg: cardBg,
                        border: border,
                        textPrimary: textPrimary,
                      ),
                      const SizedBox(width: 10),
                      _ScaleChip(
                        label: 'Aa Besar',
                        value: 1.12,
                        current: settings.textScale,
                        palette: palette,
                        cardBg: cardBg,
                        border: border,
                        textPrimary: textPrimary,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // ── 4. Getaran Interaktif (Haptic Feedback) ───────────────
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: border),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: palette.primary.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(Icons.vibration_rounded,
                              size: 18, color: palette.primary),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Getar Interaktif (Haptic)',
                                style: GoogleFonts.nunito(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: textPrimary,
                                ),
                              ),
                              Text(
                                'Respon getaran lembut saat menekan tombol',
                                style: GoogleFonts.nunito(
                                  fontSize: 11.5,
                                  color: textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch.adaptive(
                          value: settings.hapticEnabled,
                          activeTrackColor: palette.primary,
                          onChanged: ThemeController.setHapticEnabled,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── 5. Status Sinkronisasi Cloud Supabase ─────────────────
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isCloudConnected
                          ? AppColors.success.withValues(alpha: dark ? 0.16 : 0.08)
                          : AppColors.warning.withValues(alpha: dark ? 0.16 : 0.08),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: (isCloudConnected ? AppColors.success : AppColors.warning)
                            .withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          isCloudConnected
                              ? Icons.cloud_done_rounded
                              : Icons.cloud_off_rounded,
                          color: isCloudConnected
                              ? AppColors.success
                              : AppColors.warning,
                          size: 22,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isCloudConnected
                                    ? 'Cloud Supabase Terhubung ✅'
                                    : 'Supabase Menunggu Login / Anonymous Auth',
                                style: GoogleFonts.nunito(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: textPrimary,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                isCloudConnected
                                    ? 'Akun aktif (${supaUser.email ?? "Anonymous"}). Semua hasil scan otomatis tersimpan ke database.'
                                    : 'Server Healthy, namun Anonymous Sign-Ins masih nonaktif di Dashboard Supabase. Login via Email/Password atau aktifkan Anonymous Sign-Ins agar riwayat tersimpan ke Cloud.',
                                style: GoogleFonts.nunito(
                                  fontSize: 11.5,
                                  color: textSecondary,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _ModeOption extends StatelessWidget {
  const _ModeOption({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.palette,
    required this.cardBg,
    required this.border,
    required this.textPrimary,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isSelected;
  final AppThemePalette palette;
  final Color cardBg;
  final Color border;
  final Color textPrimary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            gradient: isSelected ? palette.brandGradient : null,
            color: isSelected ? null : cardBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? Colors.transparent : border,
            ),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                size: 20,
                color: isSelected ? Colors.white : textPrimary,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: GoogleFonts.nunito(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: isSelected ? Colors.white : textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScaleChip extends StatelessWidget {
  const _ScaleChip({
    required this.label,
    required this.value,
    required this.current,
    required this.palette,
    required this.cardBg,
    required this.border,
    required this.textPrimary,
  });

  final String label;
  final double value;
  final double current;
  final AppThemePalette palette;
  final Color cardBg;
  final Color border;
  final Color textPrimary;

  @override
  Widget build(BuildContext context) {
    final isSelected = (current - value).abs() < 0.03;
    return Expanded(
      child: GestureDetector(
        onTap: () => ThemeController.setTextScale(value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? palette.primary.withValues(alpha: 0.14) : cardBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? palette.primary : border,
              width: isSelected ? 1.8 : 1.0,
            ),
          ),
          child: Text(
            label,
            style: GoogleFonts.nunito(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: isSelected ? palette.primary : textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
