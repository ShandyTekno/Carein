import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/dummy_models.dart';
import '../theme/app_theme.dart';
import '../theme/theme_controller.dart';

class ScoreRing extends StatelessWidget {
  const ScoreRing({
    super.key,
    required this.score,
    this.size = 72,
    this.strokeWidth = 7,
    this.fontSize = 20,
    this.showOutOf100 = false,
  });

  final int score;
  final double size;
  final double strokeWidth;
  final double fontSize;
  final bool showOutOf100;

  Color _scoreColor(int s) {
    if (s >= 80) return const Color(0xFF38A169); // Warm Green
    if (s >= 65) return const Color(0xFF0F9B8E); // Teal
    return const Color(0xFFF6C344); // Amber
  }

  @override
  Widget build(BuildContext context) {
    final ringColor = _scoreColor(score);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: (score.clamp(0, 100)) / 100),
      duration: const Duration(milliseconds: 1200),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        return SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: ringColor.withValues(alpha: 0.07),
                ),
              ),
              SizedBox.expand(
                child: CircularProgressIndicator(
                  value: value,
                  strokeWidth: strokeWidth,
                  strokeCap: StrokeCap.round,
                  backgroundColor: AppColors.borderLight,
                  valueColor: AlwaysStoppedAnimation(ringColor),
                ),
              ),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '$score',
                    style: GoogleFonts.nunito(
                      fontSize: fontSize,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.textPrimary(context),
                      height: 1,
                    ),
                  ),
                  if (showOutOf100) ...[
                    const SizedBox(height: 2),
                    Text(
                      '/ 100',
                      style: GoogleFonts.nunito(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textSecondary(context),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Compact summary of an analysis, used on Home.
class ScoreCard extends StatelessWidget {
  const ScoreCard({super.key, required this.result, this.onTap});

  final AnalysisResult result;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final dark = AppTheme.isDark(context);
    final palette = ThemeController.palette;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: AppTheme.adaptiveCard(context, radius: 20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              ScoreRing(
                  score: result.score,
                  size: 68,
                  strokeWidth: 6.5,
                  fontSize: 19),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            'Skor Kulit: ${result.score}/100',
                            style: GoogleFonts.nunito(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textPrimary(context),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: palette.primary.withValues(alpha: dark ? 0.22 : 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            result.rating,
                            style: GoogleFonts.nunito(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: dark ? palette.primaryLight : palette.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: palette.secondary,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Tipe: ${result.skinType}',
                          style: GoogleFonts.nunito(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textSecondary(context),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.calendar_today_outlined,
                          size: 11,
                          color: AppTheme.textSecondary(context),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          result.date,
                          style: GoogleFonts.nunito(
                            fontSize: 11.5,
                            color: AppTheme.textSecondary(context),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: palette.primary.withValues(alpha: dark ? 0.20 : 0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 13,
                  color: dark ? palette.primaryLight : palette.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
