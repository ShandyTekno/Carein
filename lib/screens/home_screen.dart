import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/analysis_service.dart';
import '../services/auth_service.dart';
import '../services/recommendation_service.dart';
import '../theme/app_theme.dart';
import '../theme/theme_controller.dart';
import '../widgets/analysis_card.dart';
import '../widgets/product_card.dart';
import '../widgets/score_card.dart';
import '../widgets/section_title.dart';
import '../widgets/theme_settings_sheet.dart';
import 'product_detail_screen.dart';
import 'recommendation_screen.dart';
import 'result_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onAnalyze});

  final VoidCallback onAnalyze;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        children: [
          // ── Header Greeting ────────────────────────────────────────────────
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: ValueListenableBuilder<String>(
                  valueListenable: AuthService.userNameNotifier,
                  builder: (context, name, _) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Halo, ${name.split(' ').first} 👋',
                        style: GoogleFonts.nunito(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: AppTheme.textPrimary(context),
                          letterSpacing: -0.3,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Yuk cek kondisi kulitmu hari ini!',
                        style: GoogleFonts.nunito(
                          fontSize: 13.5,
                          color: AppTheme.textSecondary(context),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Quick Theme Color Switcher button
              _IconButton(
                icon: Icons.palette_outlined,
                badge: false,
                iconColor: ThemeController.palette.primary,
                onTap: () => ThemeSettingsSheet.show(context),
              ),
              const SizedBox(width: 8),
              // Notification button
              _IconButton(
                icon: Icons.notifications_none_rounded,
                badge: true,
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Tidak ada notifikasi baru.',
                        style: GoogleFonts.nunito(),
                      ),
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 24),

          // ── Hero Analysis Card ─────────────────────────────────────────────
          AnalysisCard(onPressed: onAnalyze),
          const SizedBox(height: 20),

          // ── Quick Stats Row ────────────────────────────────────────────────
          Builder(builder: (context) {
            final latest = AnalysisService.latestResult;
            return Row(
              children: [
                Expanded(
                  child: _QuickStat(
                    icon: Icons.favorite_rounded,
                    label: 'Skor',
                    value: '${latest.score}',
                    color: AppColors.secondary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickStat(
                    icon: Icons.water_drop_rounded,
                    label: 'Tipe Kulit',
                    value: latest.skinType,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickStat(
                    icon: Icons.wb_sunny_rounded,
                    label: 'Rating',
                    value: latest.rating,
                    color: AppColors.amber,
                  ),
                ),
              ],
            );
          }),
          const SizedBox(height: 24),

          // ── Daily Tip Card ─────────────────────────────────────────────────
          Builder(builder: (context) {
            final dark = AppTheme.isDark(context);
            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: dark
                      ? [const Color(0xFF2A2111), const Color(0xFF1F1A12)]
                      : [const Color(0xFFFFF8E7), const Color(0xFFFFF3CD)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: AppColors.amber.withValues(alpha: dark ? 0.35 : 0.25),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.amber.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.wb_sunny_outlined,
                        color: AppColors.amber, size: 22),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '☀️ Tips Hari Ini',
                          style: GoogleFonts.nunito(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: dark
                                ? const Color(0xFFFCD34D)
                                : const Color(0xFFB45309),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Gunakan sunscreen SPF 30+ setiap 2–3 jam saat beraktivitas di luar.',
                          style: GoogleFonts.nunito(
                            fontSize: 12.5,
                            color: dark
                                ? const Color(0xFFFDE68A)
                                : const Color(0xFF78350F),
                            fontWeight: FontWeight.w600,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 28),

          // ── Latest Analysis Section ────────────────────────────────────────
          const SectionTitle('Analisis Terkini'),
          const SizedBox(height: 14),
          Builder(
            builder: (context) {
              final latest = AnalysisService.latestResult;
              return ScoreCard(
                result: latest,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        ResultScreen(result: latest, fromHistory: true),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 28),

          // ── Product Recommendations Carousel ──────────────────────────────
          Builder(
            builder: (context) {
              final latest = AnalysisService.latestResult;
              final routine =
                  RecommendationService.getPersonalizedRoutine(latest);
              final recommendedProducts = [
                ...routine.morningProducts.take(3),
                ...routine.nightProducts.take(3),
              ];

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionTitle(
                    'Rekomendasi Untukmu',
                    actionLabel: 'Lihat semua',
                    onAction: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            RecommendationScreen(analysisResult: latest),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 232,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      itemCount: recommendedProducts.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (context, i) => MiniProductCard(
                        product: recommendedProducts[i],
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ProductDetailScreen(
                              product: recommendedProducts[i],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

// ── Helpers ──────────────────────────────────────────────────────────────────

class _IconButton extends StatelessWidget {
  const _IconButton({
    required this.icon,
    required this.onTap,
    this.badge = false,
    this.iconColor,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool badge;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final dark = AppTheme.isDark(context);
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: dark ? AppColors.darkSurface : AppColors.surface,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                  color: dark ? AppColors.darkBorder : AppColors.border),
              boxShadow: dark ? [] : AppTheme.softShadow,
            ),
            child: Icon(
              icon,
              color: iconColor ?? AppTheme.textPrimary(context),
              size: 22,
            ),
          ),
          if (badge)
            Positioned(
              top: 10,
              right: 11,
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: AppColors.secondary,
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: dark ? AppColors.darkSurface : Colors.white,
                      width: 1.5),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _QuickStat extends StatelessWidget {
  const _QuickStat({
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
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      decoration: AppTheme.adaptiveCard(context, radius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: GoogleFonts.nunito(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: AppTheme.textPrimary(context),
              letterSpacing: -0.3,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 1),
          Text(
            label,
            style: GoogleFonts.nunito(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppTheme.textSecondary(context),
            ),
          ),
        ],
      ),
    );
  }
}
