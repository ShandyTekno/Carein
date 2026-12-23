import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/dummy_models.dart';
import '../services/analysis_service.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';
import '../services/recommendation_service.dart';
import '../services/routine_storage_service.dart';
import '../theme/app_theme.dart';
import '../theme/theme_controller.dart';
import '../widgets/aurora_widgets.dart';
import '../widgets/theme_settings_sheet.dart';
import 'result_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.onAnalyze,
    this.onOpenProducts,
    this.onOpenRoutine,
  });

  final VoidCallback onAnalyze;
  final VoidCallback? onOpenProducts;
  final VoidCallback? onOpenRoutine;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _showExtraMetrics = false;

  @override
  void initState() {
    super.initState();
    RoutineStorageService.ensureLoaded();
  }

  @override
  Widget build(BuildContext context) {
    final dark = AppTheme.isDark(context);
    final latest = AnalysisService.latestResult;
    final routine = RecommendationService.getPersonalizedRoutine(latest);
    final totalProducts =
        routine.morningProducts.length + routine.nightProducts.length;

    // 4 metrik utama di 2x2 grid + 2 metrik tambahan di drawer expandable
    final metrics = latest.metrics;
    final primaryFour = metrics.take(4).toList();
    final extraTwo = metrics.length > 4 ? metrics.skip(4).take(2).toList() : <SkinMetric>[];

    return AuroraBackground(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 96),
          children: [
            // ── Top Bar: Carein Brand + Palette + Notification ───────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const CareinBrandRow(),
                Row(
                  children: [
                    GlassCircleButton(
                      icon: Icons.palette_outlined,
                      iconColor: ThemeController.palette.primary,
                      onTap: () => ThemeSettingsSheet.show(context),
                    ),
                    const SizedBox(width: 8),
                    GlassCircleButton(
                      icon: Icons.notifications_none_rounded,
                      showDot: true,
                      onTap: () async {
                        final rem = NotificationService.current;
                        final h = rem.morningTime.hour.toString().padLeft(2, '0');
                        final m = rem.morningTime.minute.toString().padLeft(2, '0');
                        await NotificationService.showTestNotification();
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Pengingat Rutinitas Pagi aktif pukul $h:$m WIB (ubah jadwal di Profil → Notifikasi).',
                              style: GoogleFonts.plusJakartaSans(fontSize: 12.5),
                            ),
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            duration: const Duration(seconds: 3),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 18),

            // ── Editorial Greeting & Headline ────────────────────────────────
            ValueListenableBuilder<String>(
              valueListenable: AuthService.userNameNotifier,
              builder: (context, name, _) => Row(
                children: [
                  Text(
                    'Halo, ${name.split(' ').first}',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.auto_awesome_rounded,
                    size: 15,
                    color: AppColors.metricOil,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            const AuroraEditorialTitle(
              prefix: 'Kulit',
              italicFirst: 'Sehat',
              italicSecond: 'Dimulai',
            ),
            const SizedBox(height: 18),

            // ── Hero Glass Card + Floating Glowing AI Scan FAB ───────────────
            Stack(
              clipBehavior: Clip.none,
              children: [
                if (!AnalysisService.hasResult)
                  _FirstScanCard(onScan: widget.onAnalyze)
                else
                  AuroraGlassCard(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
                  radius: 26,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Card Header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: dark
                                      ? AppColors.darkSurfaceElevated
                                      : Colors.white.withValues(alpha: 0.90),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.calendar_today_rounded,
                                  size: 15,
                                  color: AppTheme.textPrimary(context),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Kesehatan Kulitmu',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.textPrimary(context),
                                    ),
                                  ),
                                  Text(
                                    'Pemindaian terakhir: ${latest.date}',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 11,
                                      color: AppTheme.textSecondary(context),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          GlassCircleButton(
                            icon: Icons.north_east_rounded,
                            size: 34,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => ResultScreen(
                                  result: latest,
                                  fromHistory: true,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // KPI Score Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '${latest.score}%',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 32,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -1.0,
                              color: AppTheme.textPrimary(context),
                            ),
                          ),
                          Text(
                            '${latest.rating} · ${latest.skinType}',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textSecondary(context),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Signature 48-Tick Segmented Progress Meter
                      TickProgressMeter(percent: latest.score),
                      const SizedBox(height: 14),

                      // 2x2 Inner Sub-Metric Glass Tiles with C-Ring Gauges
                      _MetricPairGrid(
                        metrics: primaryFour,
                        onTapMetric: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ResultScreen(
                              result: latest,
                              fromHistory: true,
                            ),
                          ),
                        ),
                      ),

                      // Expandable +2 Extra Metrics Drawer
                      if (extraTwo.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        GestureDetector(
                          onTap: () => setState(
                            () => _showExtraMetrics = !_showExtraMetrics,
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: dark
                                  ? AppColors.darkSurfaceElevated
                                      .withValues(alpha: 0.72)
                                  : Colors.white.withValues(alpha: 0.68),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: dark
                                    ? AppColors.darkBorder
                                    : Colors.white.withValues(alpha: 0.90),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    '+${extraTwo.length} Metrik: ${extraTwo.map((m) => shortMetricName(m.label)).join(' · ')}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.textSecondary(context),
                                    ),
                                  ),
                                ),
                                Icon(
                                  _showExtraMetrics
                                      ? Icons.keyboard_arrow_up_rounded
                                      : Icons.keyboard_arrow_down_rounded,
                                  size: 16,
                                  color: AppTheme.textSecondary(context),
                                ),
                              ],
                            ),
                          ),
                        ),
                        AnimatedCrossFade(
                          duration: const Duration(milliseconds: 240),
                          crossFadeState: _showExtraMetrics
                              ? CrossFadeState.showSecond
                              : CrossFadeState.showFirst,
                          firstChild: const SizedBox.shrink(),
                          secondChild: Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: _MetricPairGrid(
                              metrics: extraTwo,
                              onTapMetric: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => ResultScreen(
                                    result: latest,
                                    fromHistory: true,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),

            // ── Below-Card Today Section ─────────────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Hari Ini · Rutinitas & Produk',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
                GestureDetector(
                  onTap: widget.onOpenRoutine,
                  child: Text(
                    'Lihat semua',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            ValueListenableBuilder<int>(
              valueListenable: RoutineStorageService.versionNotifier,
              builder: (context, _, __) {
                final customAm = RoutineStorageService.customStepsFor('am');
                final totalAm = routine.morningProducts.length + customAm.length;
                int doneAm = 0;
                for (int i = 0; i < routine.morningProducts.length; i++) {
                  if (RoutineStorageService.isDone('am_ai_$i')) doneAm++;
                }
                for (final c in customAm) {
                  if (RoutineStorageService.isDone(c.id)) doneAm++;
                }
                final pctAm =
                    totalAm == 0 ? 0 : ((doneAm / totalAm) * 100).round();

                return _TodayActionCard(
                  icon: Icons.wb_sunny_outlined,
                  iconBg: const Color(0xFFEEF3FF),
                  iconColor: ThemeController.palette.primary,
                  title: 'Rutinitas Pagi (AM)',
                  subtitle:
                      '$doneAm dari $totalAm langkah selesai · ${routine.primaryFocus}',
                  pillText: '$pctAm%',
                  pillBg: const Color(0xFFF3EBFF),
                  pillColor: const Color(0xFF7454D6),
                  onTap: widget.onOpenRoutine ?? () {},
                );
              },
            ),
            const SizedBox(height: 10),
            _TodayActionCard(
              icon: Icons.water_drop_outlined,
              iconBg: const Color(0xFFFCECEF),
              iconColor: const Color(0xFFD96D78),
              title: 'Kurasi Produk Untukmu',
              subtitle: AnalysisService.hasResult
                  ? '$totalProducts produk sesuai 6 metrik kulitmu'
                  : '$totalProducts produk dasar, scan untuk menyesuaikan',
              pillText: 'Lihat',
              pillBg: const Color(0xFFE9F8F5),
              pillColor: const Color(0xFF2E8E7E),
              onTap: widget.onOpenProducts ?? () {},
            ),
          ],
        ),
      ),
    );
  }
}

/// Pengganti kartu skor sebelum pengguna pernah memindai wajah.
class _FirstScanCard extends StatelessWidget {
  const _FirstScanCard({required this.onScan});

  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    return AuroraGlassCard(
      padding: const EdgeInsets.all(20),
      radius: 26,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Belum ada hasil scan',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary(context),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Pindai wajahmu untuk melihat skor dan 6 metrik kulit.',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12.5,
              color: AppTheme.textSecondary(context),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: onScan, child: const Text('Mulai scan')),
        ],
      ),
    );
  }
}

class _MetricPairGrid extends StatelessWidget {
  const _MetricPairGrid({
    required this.metrics,
    required this.onTapMetric,
  });

  final List<SkinMetric> metrics;
  final VoidCallback onTapMetric;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (int i = 0; i < metrics.length; i += 2) {
      final left = metrics[i];
      final right = i + 1 < metrics.length ? metrics[i + 1] : null;
      rows.add(
        Row(
          children: [
            Expanded(
              child: _SubMetricGlassTile(metric: left, onTap: onTapMetric),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: right != null
                  ? _SubMetricGlassTile(metric: right, onTap: onTapMetric)
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      );
      if (i + 2 < metrics.length) {
        rows.add(const SizedBox(height: 10));
      }
    }
    return Column(children: rows);
  }
}

class _SubMetricGlassTile extends StatelessWidget {
  const _SubMetricGlassTile({
    required this.metric,
    required this.onTap,
  });

  final SkinMetric metric;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = AppTheme.isDark(context);
    final pct = (metric.value * 100).round();
    final ringColor = auroraMetricColor(metric.label);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(13, 12, 11, 12),
        decoration: BoxDecoration(
          color: dark
              ? AppColors.darkSurface.withValues(alpha: 0.88)
              : Colors.white.withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(19),
          border: Border.all(
            color: dark
                ? AppColors.darkBorder
                : Colors.white.withValues(alpha: 0.94),
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF697298).withValues(alpha: 0.08),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    shortMetricName(metric.label),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '$pct%',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 17.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.4,
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    metric.level,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 10,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            OpenArcCRing(value: metric.value, color: ringColor),
          ],
        ),
      ),
    );
  }
}

class _TodayActionCard extends StatelessWidget {
  const _TodayActionCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.pillText,
    required this.pillBg,
    required this.pillColor,
    required this.onTap,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final String pillText;
  final Color pillBg;
  final Color pillColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = AppTheme.isDark(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: dark
              ? AppColors.darkSurface.withValues(alpha: 0.88)
              : Colors.white.withValues(alpha: 0.84),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: dark
                ? AppColors.darkBorder
                : Colors.white.withValues(alpha: 0.94),
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF697298).withValues(alpha: 0.08),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: dark ? iconColor.withValues(alpha: 0.18) : iconBg,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, size: 19, color: iconColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: dark ? pillColor.withValues(alpha: 0.18) : pillBg,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                pillText,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: pillColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
