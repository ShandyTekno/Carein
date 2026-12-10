import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/api_service.dart';
import '../services/app_settings_service.dart';
import '../services/routine_storage_service.dart';
import '../theme/app_theme.dart';
import '../theme/theme_controller.dart';

/// Bottom Sheet **Pengaturan Aplikasi** (khusus sistem, kamera AI, privasi foto,
/// koneksi server backend, & reset cache lokal — terpisah dari Tampilan & Tema).
class AppSettingsSheet extends StatefulWidget {
  const AppSettingsSheet({super.key});

  static Future<void> show(BuildContext context) {
    ThemeController.triggerHaptic();
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AppSettingsSheet(),
    );
  }

  @override
  State<AppSettingsSheet> createState() => _AppSettingsSheetState();
}

class _AppSettingsSheetState extends State<AppSettingsSheet> {
  late final TextEditingController _urlCtrl;
  bool _testingBackend = false;
  String? _backendStatusText;
  bool? _backendOnline;

  @override
  void initState() {
    super.initState();
    _urlCtrl = TextEditingController(text: AppSettingsService.customBackendUrl);
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _testBackendConnection() async {
    setState(() {
      _testingBackend = true;
      _backendStatusText = 'Mengecek koneksi server AI...';
      _backendOnline = null;
    });

    await AppSettingsService.setCustomBackendUrl(_urlCtrl.text);
    final activeUrl = await ApiConfig.resolveActiveUrl();

    if (!mounted) return;
    setState(() {
      _testingBackend = false;
      if (activeUrl != null) {
        _backendOnline = true;
        _backendStatusText = 'Terhubung ke Backend Python ($activeUrl)';
      } else {
        _backendOnline = false;
        _backendStatusText =
            'Server tidak terjangkau · Mode On-Device AI aktif otomatis';
      }
    });
  }

  Future<void> _resetLocalCache() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Reset Cache & Rutinitas Lokal',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Centang rutinitas hari ini, rutinitas kustom, dan URL backend custom akan direset ke bawaan. Data akun Supabase tetap aman.',
          style: GoogleFonts.plusJakartaSans(fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Reset'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('carein_routine_done_date');
    await prefs.remove('carein_routine_done_ids');
    await prefs.remove('carein_routine_custom_steps_v1');
    await AppSettingsService.setCustomBackendUrl('');
    _urlCtrl.clear();
    await RoutineStorageService.ensureLoaded();
    RoutineStorageService.versionNotifier.value++;

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Cache lokal & rutinitas berhasil direset!',
          style: GoogleFonts.plusJakartaSans(fontSize: 12.5),
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppSystemSettings>(
      valueListenable: AppSettingsService.notifier,
      builder: (context, settings, _) {
        final dark = AppTheme.isDark(context);
        final surface = dark ? AppColors.darkSurface : Colors.white;
        final cardBg = dark ? AppColors.darkBg : AppColors.bg;
        final border = dark ? AppColors.darkBorder : AppColors.border;
        final textPrimary = AppTheme.textPrimary(context);
        final textSecondary = AppTheme.textSecondary(context);
        final accent = ThemeController.palette.primary;

        return DraggableScrollableSheet(
          initialChildSize: 0.82,
          minChildSize: 0.55,
          maxChildSize: 0.94,
          expand: false,
          builder: (context, scrollCtrl) {
            return Container(
              decoration: BoxDecoration(
                color: surface,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(28)),
                border: Border(top: BorderSide(color: border)),
              ),
              child: ListView(
                controller: scrollCtrl,
                padding: EdgeInsets.fromLTRB(
                  22,
                  14,
                  22,
                  MediaQuery.of(context).viewInsets.bottom + 28,
                ),
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 4,
                      decoration: BoxDecoration(
                        color: border,
                        borderRadius: BorderRadius.circular(99),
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
                          gradient: ThemeController.palette.brandGradient,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.tune_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Pengaturan Aplikasi',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 17.5,
                                fontWeight: FontWeight.w700,
                                color: textPrimary,
                              ),
                            ),
                            Text(
                              'Kamera AI, privasi foto riwayat & server backend',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12,
                                color: textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  // ── 1. Privasi Penyimpanan Foto Riwayat ───────────────────
                  _SectionLabel(
                    title: 'Penyimpanan Foto Riwayat',
                    textPrimary: textPrimary,
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _StorageModeCard(
                                icon: Icons.cloud_upload_outlined,
                                title: 'Cloud Supabase',
                                subtitle: 'Sinkron antar perangkat',
                                selected: settings.savePhotosToCloud,
                                accent: accent,
                                onTap: () {
                                  ThemeController.triggerHaptic();
                                  AppSettingsService.setSavePhotosToCloud(true);
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _StorageModeCard(
                                icon: Icons.smartphone_rounded,
                                title: 'Lokal HP Saja',
                                subtitle: 'Foto tidak diunggah',
                                selected: !settings.savePhotosToCloud,
                                accent: accent,
                                onTap: () {
                                  ThemeController.triggerHaptic();
                                  AppSettingsService.setSavePhotosToCloud(
                                    false,
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          settings.savePhotosToCloud
                              ? 'Foto wajah hasil scan diunggah aman ke Private Bucket Supabase agar muncul di semua perangkat.'
                              : 'Mode privasi ekstra: foto wajah hanya disimpan sementara di HP lokal dan tidak diunggah ke server Supabase.',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11.5,
                            height: 1.45,
                            color: textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // ── 2. Kamera & Pemindaian AI ─────────────────────────────
                  _SectionLabel(
                    title: 'Kamera & Pemindaian AI',
                    textPrimary: textPrimary,
                  ),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: border),
                    ),
                    child: Column(
                      children: [
                        SwitchListTile.adaptive(
                          value: settings.autoFlashOnScan,
                          onChanged: (v) {
                            ThemeController.triggerHaptic();
                            AppSettingsService.setAutoFlash(v);
                          },
                          activeTrackColor: accent,
                          title: Text(
                            'Auto Flash saat Scan',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: textPrimary,
                            ),
                          ),
                          subtitle: Text(
                            'Nyalakan LED/Screen Flash otomatis saat jepret',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11.5,
                              color: textSecondary,
                            ),
                          ),
                        ),
                        Divider(height: 1, color: border),
                        SwitchListTile.adaptive(
                          value: settings.showFaceMeshOverlay,
                          onChanged: (v) {
                            ThemeController.triggerHaptic();
                            AppSettingsService.setShowFaceMesh(v);
                          },
                          activeTrackColor: accent,
                          title: Text(
                            'Overlay 468 Titik Face Mesh',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: textPrimary,
                            ),
                          ),
                          subtitle: Text(
                            'Tampilkan jaring 3D real-time Google ML Kit',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11.5,
                              color: textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // ── 3. Server AI & Koneksi Backend ────────────────────────
                  _SectionLabel(
                    title: 'Server AI & Koneksi Backend',
                    textPrimary: textPrimary,
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: _urlCtrl,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            color: textPrimary,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Custom URL Backend (Opsional)',
                            hintText: 'Kosongkan untuk deteksi otomatis',
                            prefixIcon: Icon(Icons.dns_outlined, size: 19),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: _testingBackend
                                    ? null
                                    : _testBackendConnection,
                                icon: _testingBackend
                                    ? const SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(Icons.wifi_tethering_rounded,
                                        size: 17),
                                label: const Text('Simpan & Tes Koneksi'),
                              ),
                            ),
                          ],
                        ),
                        if (_backendStatusText != null) ...[
                          const SizedBox(height: 10),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: _backendOnline == true
                                  ? const Color(0xFFE9F8F5)
                                  : const Color(0xFFFFF5EB),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              _backendStatusText!,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: _backendOnline == true
                                    ? const Color(0xFF2E8E7E)
                                    : const Color(0xFFB45309),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // ── 4. Data & Cache Lokal ─────────────────────────────────
                  OutlinedButton.icon(
                    onPressed: _resetLocalCache,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      side: BorderSide(
                        color: AppColors.danger.withValues(alpha: 0.35),
                      ),
                    ),
                    icon: const Icon(Icons.cleaning_services_outlined, size: 18),
                    label: const Text('Reset Rutinitas & Cache Lokal'),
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

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.title, required this.textPrimary});

  final String title;
  final Color textPrimary;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: GoogleFonts.plusJakartaSans(
        fontSize: 13.5,
        fontWeight: FontWeight.w700,
        color: textPrimary,
      ),
    );
  }
}

class _StorageModeCard extends StatelessWidget {
  const _StorageModeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = AppTheme.isDark(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected
              ? accent.withValues(alpha: dark ? 0.22 : 0.10)
              : (dark ? AppColors.darkSurface : Colors.white),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? accent : AppTheme.borderColor(context),
            width: selected ? 1.8 : 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              size: 20,
              color: selected ? accent : AppTheme.textSecondary(context),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary(context),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 10.5,
                color: AppTheme.textSecondary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
