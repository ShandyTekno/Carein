import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/supabase_config.dart';
import '../services/analysis_service.dart';
import '../services/app_settings_service.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import '../theme/theme_controller.dart';
import '../widgets/app_settings_sheet.dart';
import '../widgets/aurora_widgets.dart';
import '../widgets/carein_logo.dart';
import '../widgets/theme_settings_sheet.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.onOpenHistory});

  final VoidCallback onOpenHistory;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // Pengingat Skincare State (disinkronkan dengan NotificationService)
  late bool _morningReminder = NotificationService.current.morningEnabled;
  late TimeOfDay _morningTime = NotificationService.current.morningTime;

  late bool _sunscreenReminder = NotificationService.current.sunscreenEnabled;
  late TimeOfDay _sunscreenTime = NotificationService.current.sunscreenTime;

  late bool _nightReminder = NotificationService.current.nightEnabled;
  late TimeOfDay _nightTime = NotificationService.current.nightTime;

  late bool _weeklyScanReminder = NotificationService.current.weeklyScanEnabled;

  // ── Modal Informasi Pribadi ────────────────────────────────────────────────
  void _openPersonalInfo(BuildContext context) {
    final currentName = AuthService.userName;
    final currentEmail = AuthService.userEmail;
    final nameCtrl = TextEditingController(text: currentName);
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final userId = SupabaseConfig.client?.auth.currentUser?.id ?? 'Local-Guest-Session';

          return Container(
            padding: EdgeInsets.fromLTRB(
              24,
              20,
              24,
              MediaQuery.of(ctx).viewInsets.bottom + 28,
            ),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.softPrimary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.person_rounded, color: AppColors.primary, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Informasi Pribadi',
                      style: GoogleFonts.nunito(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: AppColors.navy,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Field Edit Nama
                Text(
                  'Nama Lengkap',
                  style: GoogleFonts.nunito(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.grey,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: nameCtrl,
                  style: GoogleFonts.nunito(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.navy),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.badge_outlined, size: 20, color: AppColors.primary),
                    hintText: 'Masukkan nama lengkap',
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
                const SizedBox(height: 14),

                // Field Email (Read Only dari Supabase)
                Text(
                  'Alamat Email',
                  style: GoogleFonts.nunito(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.grey,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                  decoration: BoxDecoration(
                    color: AppColors.bg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.email_outlined, size: 19, color: AppColors.grey),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          currentEmail.isNotEmpty ? currentEmail : 'Belum terhubung email',
                          style: GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.navy),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCFCE7),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Aktif',
                          style: GoogleFonts.nunito(fontSize: 11, fontWeight: FontWeight.w800, color: const Color(0xFF15803D)),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // UUID ID Pengguna Supabase
                Text(
                  'ID Pengguna (Supabase UUID)',
                  style: GoogleFonts.nunito(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.grey,
                  ),
                ),
                const SizedBox(height: 6),
                GestureDetector(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: userId));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('ID Pengguna disalin ke papan klip!', style: GoogleFonts.nunito()),
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    decoration: BoxDecoration(
                      color: AppColors.bg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.fingerprint_rounded, size: 18, color: AppColors.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            userId,
                            style: const TextStyle(fontSize: 12, fontFamily: 'monospace', color: AppColors.grey),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const Icon(Icons.copy_rounded, size: 16, color: AppColors.primary),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 22),

                // Tombol Simpan Perubahan
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton(
                    onPressed: isSaving
                        ? null
                        : () async {
                            final newName = nameCtrl.text.trim();
                            if (newName.isEmpty) return;

                            setModalState(() => isSaving = true);
                            try {
                              final client = SupabaseConfig.client;
                              if (client != null && client.auth.currentUser != null) {
                                await client.auth.updateUser(
                                  UserAttributes(data: {'full_name': newName}),
                                );
                              }
                              AuthService.userNameNotifier.value = newName;
                              if (ctx.mounted) Navigator.pop(ctx);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Nama berhasil diperbarui!', style: GoogleFonts.nunito()),
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  ),
                                );
                              }
                            } catch (e) {
                              setModalState(() => isSaving = false);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Gagal memperbarui: $e')),
                                );
                              }
                            }
                          },
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : Text('Simpan Perubahan', style: GoogleFonts.nunito(fontSize: 15, fontWeight: FontWeight.w800)),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ── Modal Notifikasi & Pengingat Skincare ─────────────────────────────────
  void _openReminderSettings(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          String formatTime(TimeOfDay t) {
            final h = t.hour.toString().padLeft(2, '0');
            final m = t.minute.toString().padLeft(2, '0');
            return '$h:$m WIB';
          }

          return Container(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 30),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.softPurple,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.notifications_active_rounded, color: AppColors.secondary, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Notifikasi & Pengingat Skincare',
                      style: GoogleFonts.nunito(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: AppColors.navy,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Atur jadwal pengingat rutinitas perawatan agar kulit selalu terhidrasi dan terlindungi.',
                  style: GoogleFonts.nunito(fontSize: 12.5, color: AppColors.grey),
                ),
                const SizedBox(height: 20),

                // 1. Pengingat Rutinitas Pagi
                _buildReminderTile(
                  icon: Icons.wb_sunny_rounded,
                  iconColor: AppColors.amber,
                  title: 'Rutinitas Pagi (Morning)',
                  subtitle: 'Pembersih wajah, serum & moisturizer',
                  time: formatTime(_morningTime),
                  isEnabled: _morningReminder,
                  onToggle: (val) {
                    setSheetState(() => _morningReminder = val);
                    setState(() => _morningReminder = val);
                  },
                  onPickTime: () async {
                    final picked = await showTimePicker(context: context, initialTime: _morningTime);
                    if (picked != null) {
                      setSheetState(() => _morningTime = picked);
                      setState(() => _morningTime = picked);
                    }
                  },
                ),
                const SizedBox(height: 12),

                // 2. Re-apply Sunscreen
                _buildReminderTile(
                  icon: Icons.shield_rounded,
                  iconColor: AppColors.primary,
                  title: 'Gunakan Ulang Sunscreen',
                  subtitle: 'Reapply setiap 2-3 jam saat beraktivitas',
                  time: formatTime(_sunscreenTime),
                  isEnabled: _sunscreenReminder,
                  onToggle: (val) {
                    setSheetState(() => _sunscreenReminder = val);
                    setState(() => _sunscreenReminder = val);
                  },
                  onPickTime: () async {
                    final picked = await showTimePicker(context: context, initialTime: _sunscreenTime);
                    if (picked != null) {
                      setSheetState(() => _sunscreenTime = picked);
                      setState(() => _sunscreenTime = picked);
                    }
                  },
                ),
                const SizedBox(height: 12),

                // 3. Rutinitas Malam
                _buildReminderTile(
                  icon: Icons.nightlight_round,
                  iconColor: AppColors.secondary,
                  title: 'Rutinitas Malam (Night)',
                  subtitle: 'Double cleansing, retinol & skin barrier cream',
                  time: formatTime(_nightTime),
                  isEnabled: _nightReminder,
                  onToggle: (val) {
                    setSheetState(() => _nightReminder = val);
                    setState(() => _nightReminder = val);
                  },
                  onPickTime: () async {
                    final picked = await showTimePicker(context: context, initialTime: _nightTime);
                    if (picked != null) {
                      setSheetState(() => _nightTime = picked);
                      setState(() => _nightTime = picked);
                    }
                  },
                ),
                const SizedBox(height: 12),

                // 4. Pengingat Scan Wajah Mingguan
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.bg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCFCE7),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.face_retouching_natural_rounded, size: 18, color: Color(0xFF15803D)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Pindai Wajah Setiap Minggu',
                              style: GoogleFonts.nunito(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppColors.navy),
                            ),
                            Text(
                              'Setiap Minggu pukul 09:00',
                              style: GoogleFonts.nunito(fontSize: 11.5, color: AppColors.grey),
                            ),
                          ],
                        ),
                      ),
                      Switch.adaptive(
                        value: _weeklyScanReminder,
                        activeColor: AppColors.primary,
                        onChanged: (val) {
                          setSheetState(() => _weeklyScanReminder = val);
                          setState(() => _weeklyScanReminder = val);
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),

                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final sent = await NotificationService.showTestNotification();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            sent
                                ? 'Notifikasi tes dikirim! Cek bilah notifikasi HP kamu.'
                                : 'Notifikasi lokal hanya aktif di HP Android/iOS.',
                            style: GoogleFonts.plusJakartaSans(fontSize: 12.5),
                          ),
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      );
                    },
                    icon: const Icon(Icons.notifications_active_outlined, size: 17),
                    label: Text(
                      'Kirim Tes Notifikasi Sekarang',
                      style: GoogleFonts.plusJakartaSans(
                          fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton(
                    onPressed: () async {
                      await NotificationService.updateSettings(
                        RoutineReminderSettings(
                          morningEnabled: _morningReminder,
                          morningTime: _morningTime,
                          sunscreenEnabled: _sunscreenReminder,
                          sunscreenTime: _sunscreenTime,
                          nightEnabled: _nightReminder,
                          nightTime: _nightTime,
                          weeklyScanEnabled: _weeklyScanReminder,
                        ),
                      );
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Jadwal notifikasi harian tersimpan (${formatTime(_morningTime)} & ${formatTime(_nightTime)})!',
                            style: GoogleFonts.plusJakartaSans(fontSize: 12.5),
                          ),
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      );
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: ThemeController.palette.primary,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text(
                      'Simpan & Jadwalkan Pengingat',
                      style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildReminderTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required String time,
    required bool isEnabled,
    required ValueChanged<bool> onToggle,
    required VoidCallback onPickTime,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.nunito(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppColors.navy),
                ),
                Text(
                  subtitle,
                  style: GoogleFonts.nunito(fontSize: 11.5, color: AppColors.grey),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                GestureDetector(
                  onTap: isEnabled ? onPickTime : null,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: isEnabled ? AppColors.softPrimary : AppColors.border,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      time,
                      style: GoogleFonts.nunito(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: isEnabled ? AppColors.primary : AppColors.grey,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: isEnabled,
            activeColor: AppColors.primary,
            onChanged: onToggle,
          ),
        ],
      ),
    );
  }

  // ── Pengaturan Aplikasi & Tema ────────────────────────────────────────────
  Future<void> _logout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Keluar dari Akun?',
            style: GoogleFonts.nunito(fontWeight: FontWeight.w800)),
        content: Text(
            AuthService.userEmail.isEmpty
                ? 'Kamu masuk sebagai Tamu, jadi riwayat di HP ini akan dihapus.'
                : 'Anda akan diarahkan kembali ke layar masuk.',
            style: GoogleFonts.nunito()),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('Batal',
                style: GoogleFonts.nunito(fontWeight: FontWeight.w700)),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: Text('Keluar', style: GoogleFonts.nunito()),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    await AuthService.signOut();
    if (!context.mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final latest = AnalysisService.latestResult;

    return AuroraBackground(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 96),
          children: [
            // ── Top Bar ─────────────────────────────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const CareinBrandRow(),
                GlassCircleButton(
                  icon: Icons.logout_rounded,
                  iconColor: AppColors.danger,
                  onTap: () => _logout(context),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const AuroraEditorialTitle(
              prefix: 'Profil',
              italicFirst: 'Pengguna',
            ),
            const SizedBox(height: 16),

            // ── Aurora Glass Profile Hero ──────────────────────────────────
            AuroraGlassCard(
              padding: const EdgeInsets.all(18),
              radius: 26,
              child: Row(
                children: [
                  ValueListenableBuilder<String>(
                    valueListenable: AuthService.userNameNotifier,
                    builder: (context, name, _) {
                      final initial =
                          name.isNotEmpty ? name[0].toUpperCase() : 'U';
                      return Container(
                        width: 62,
                        height: 62,
                        decoration: BoxDecoration(
                          gradient: ThemeController.palette.brandGradient,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.auroraViolet
                                  .withValues(alpha: 0.28),
                              blurRadius: 18,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          initial,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ValueListenableBuilder<String>(
                          valueListenable: AuthService.userNameNotifier,
                          builder: (context, name, _) => Text(
                            name,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textPrimary(context),
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        ValueListenableBuilder<String>(
                          valueListenable: AuthService.userEmailNotifier,
                          builder: (context, email, _) => Text(
                            email.isNotEmpty
                                ? email
                                : 'Tamu (Belum login Supabase)',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              color: AppTheme.textSecondary(context),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.88),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'Tipe Kulit: ${latest.skinType}',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

          // ── Quick Stats ───────────────────────────────────────────────────
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  icon: Icons.favorite_rounded,
                  label: 'Skor Kulit',
                  value: '${latest.score}',
                  color: AppColors.secondary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatCard(
                  icon: Icons.water_drop_rounded,
                  label: 'Tipe Kulit',
                  value: latest.skinType,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatCard(
                  icon: Icons.star_rounded,
                  label: 'Status',
                  value: 'Pro',
                  color: AppColors.amber,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // ── Menu List Interaktif ──────────────────────────────────────────
          Container(
            decoration: AppTheme.adaptiveCard(context, radius: 20),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                _MenuItem(
                  icon: Icons.person_outline_rounded,
                  iconColor: ThemeController.palette.primary,
                  title: 'Informasi Pribadi',
                  subtitle: 'Nama, email & akun Supabase',
                  onTap: () => _openPersonalInfo(context),
                ),
                _MenuItem(
                  icon: Icons.palette_outlined,
                  iconColor: ThemeController.palette.primary,
                  title: 'Tampilan & Tema',
                  subtitle:
                      '${ThemeController.palette.name} • Mode Gelap, Teks & Haptic',
                  onTap: () => ThemeSettingsSheet.show(context),
                ),
                _MenuItem(
                  icon: Icons.bar_chart_rounded,
                  iconColor: AppColors.secondary,
                  title: 'Riwayat Analisis',
                  subtitle: 'Tren skor & perkembangan kulit',
                  onTap: widget.onOpenHistory,
                ),
                _MenuItem(
                  icon: Icons.notifications_none_rounded,
                  iconColor: AppColors.amber,
                  title: 'Notifikasi & Pengingat',
                  subtitle: 'Jadwal rutinitas skincare & sunscreen',
                  onTap: () => _openReminderSettings(context),
                ),
                ValueListenableBuilder<AppSystemSettings>(
                  valueListenable: AppSettingsService.notifier,
                  builder: (context, sys, _) => _MenuItem(
                    icon: Icons.tune_rounded,
                    iconColor: AppColors.primary,
                    title: 'Pengaturan Aplikasi',
                    subtitle:
                        'Foto: ${sys.savePhotosToCloud ? 'Cloud Supabase' : 'Lokal HP Saja'} • Kamera & Server AI',
                    onTap: () => AppSettingsSheet.show(context),
                  ),
                ),
                _MenuItem(
                  icon: Icons.info_outline_rounded,
                  iconColor: AppColors.grey,
                  title: 'Tentang Carein',
                  subtitle: 'Versi 1.0.0 • AI Skin Analysis & Care',
                  isLast: true,
                  onTap: () => showAboutDialog(
                    context: context,
                    applicationName: 'Carein',
                    applicationVersion: '1.0.0',
                    applicationIcon: const CareinLogo(size: 48, showGlow: false),
                    children: const [
                      Text('Carein - Perawatan Kulit Cerdas dengan Teknologi AI Face Mesh.'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // ── Logout Button ─────────────────────────────────────────────────
          GestureDetector(
            onTap: () => _logout(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              decoration: BoxDecoration(
                color: AppColors.softRose.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                    color: AppColors.rose.withValues(alpha: 0.20)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.softRose,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.logout_rounded,
                        size: 18, color: AppColors.danger),
                  ),
                  const SizedBox(width: 14),
                  Text(
                    'Keluar dari Akun',
                    style: GoogleFonts.nunito(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.danger,
                    ),
                  ),
                  const Spacer(),
                  const Icon(Icons.arrow_forward_ios_rounded,
                      size: 13, color: AppColors.danger),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // ── Etika & Legalitas (Non-Medis) ─────────────────────────────────
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.isDark(context)
                  ? AppColors.darkSurface.withValues(alpha: 0.72)
                  : Colors.white.withValues(alpha: 0.74),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: AppTheme.isDark(context)
                    ? AppColors.darkBorder
                    : Colors.white.withValues(alpha: 0.92),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Etika & Legalitas (Non-Medis)',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Carein menyediakan analisis visual citra kulit berbasis AI dan panduan perawatan pemula. Hasil skrining bukan pengganti diagnosis dokter spesialis kulit (Sp.KK).',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    height: 1.48,
                    color: AppTheme.textSecondary(context),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: AppTheme.adaptiveCard(context, radius: 16),
      child: Column(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 17, color: color),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: GoogleFonts.nunito(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: AppTheme.textPrimary(context),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: GoogleFonts.nunito(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: AppTheme.textSecondary(context),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.iconColor = AppColors.primary,
    this.isLast = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final Color iconColor;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 19, color: iconColor),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: GoogleFonts.nunito(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary(context),
                        ),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          style: GoogleFonts.nunito(
                            fontSize: 11.5,
                            color: AppTheme.textSecondary(context),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                    ],
                  ),
                ),
                Icon(Icons.arrow_forward_ios_rounded,
                    size: 13, color: AppTheme.textSecondary(context)),
              ],
            ),
          ),
        ),
        if (!isLast)
          Divider(
            height: 1,
            indent: 68,
            endIndent: 16,
            color: AppTheme.borderColor(context),
          ),
      ],
    );
  }
}
