import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_theme.dart';
import '../theme/theme_controller.dart';
import 'carein_logo.dart';

/// Latar belakang Aurora Mesh Glassmorphism khas Carein (Light & Dark adaptif).
class AuroraBackground extends StatelessWidget {
  const AuroraBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = AppTheme.isDark(context);
    final palette = ThemeController.palette;
    final isAuroraDefault = palette.id == 'aurora_glass';

    final topLeftBlob = isAuroraDefault
        ? (dark
            ? AppColors.primary.withValues(alpha: 0.22)
            : AppColors.auroraSky.withValues(alpha: 0.65))
        : palette.primaryLight.withValues(alpha: dark ? 0.24 : 0.42);

    final topRightBlob = isAuroraDefault
        ? (dark
            ? AppColors.auroraViolet.withValues(alpha: 0.18)
            : AppColors.auroraPeach.withValues(alpha: 0.78))
        : palette.secondary.withValues(alpha: dark ? 0.20 : 0.30);

    final midRightBlob = isAuroraDefault
        ? (dark
            ? AppColors.purple.withValues(alpha: 0.16)
            : AppColors.auroraViolet.withValues(alpha: 0.42))
        : palette.primary.withValues(alpha: dark ? 0.18 : 0.32);

    final bottomLeftBlob = isAuroraDefault
        ? (dark
            ? AppColors.primary.withValues(alpha: 0.14)
            : AppColors.auroraOrchid.withValues(alpha: 0.48))
        : palette.softPrimary.withValues(alpha: dark ? 0.16 : 0.75);

    return Container(
      color: dark ? AppColors.darkBg : AppColors.bg,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -70,
            left: -70,
            child: _AuroraBlob(size: 290, color: topLeftBlob),
          ),
          Positioned(
            top: 110,
            right: -60,
            child: _AuroraBlob(size: 260, color: topRightBlob),
          ),
          Positioned(
            top: 300,
            right: -70,
            child: _AuroraBlob(size: 290, color: midRightBlob),
          ),
          Positioned(
            bottom: 40,
            left: -50,
            child: _AuroraBlob(size: 240, color: bottomLeftBlob),
          ),
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 48, sigmaY: 48),
            child: const SizedBox.expand(),
          ),
          child,
        ],
      ),
    );
  }
}

class _AuroraBlob extends StatelessWidget {
  const _AuroraBlob({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, color.withValues(alpha: 0)],
            stops: const [0.0, 0.85],
          ),
        ),
      ),
    );
  }
}

/// Logo resmi HD Carein + wordmark untuk header seluruh halaman.
class CareinBrandRow extends StatelessWidget {
  const CareinBrandRow({
    super.key,
    this.onTap,
    this.fontSize = 17,
    this.logoSize = 32,
  });

  final VoidCallback? onTap;
  final double fontSize;
  final double logoSize;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(1.5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.9),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFF472B6).withValues(alpha: 0.22),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: CareinLogo(size: logoSize, showGlow: false),
          ),
          const SizedBox(width: 9),
          Text(
            'Carein',
            style: GoogleFonts.plusJakartaSans(
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
              color: AppTheme.textPrimary(context),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tombol ikon bulat frosted glass (40x40) khas Aurora Glassmorphism.
class GlassCircleButton extends StatelessWidget {
  const GlassCircleButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.showDot = false,
    this.size = 40,
    this.iconColor,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool showDot;
  final double size;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final dark = AppTheme.isDark(context);
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          ClipOval(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: dark
                      ? AppColors.darkSurface.withValues(alpha: 0.78)
                      : Colors.white.withValues(alpha: 0.80),
                  border: Border.all(
                    color: dark
                        ? AppColors.darkBorder
                        : Colors.white.withValues(alpha: 0.88),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF20263E).withValues(alpha: 0.06),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Icon(
                  icon,
                  size: 19,
                  color: iconColor ?? AppTheme.textPrimary(context),
                ),
              ),
            ),
          ),
          if (showDot)
            Positioned(
              top: 9,
              right: 10,
              child: Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: AppColors.rose,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.4),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Editorial Hero Headline: Plus Jakarta Sans + Cormorant Garamond italic accent.
class AuroraEditorialTitle extends StatelessWidget {
  const AuroraEditorialTitle({
    super.key,
    required this.prefix,
    required this.italicFirst,
    this.italicSecond,
  });

  final String prefix;
  final String italicFirst;
  final String? italicSecond;

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.textPrimary(context);
    return RichText(
      text: TextSpan(
        style: GoogleFonts.plusJakartaSans(
          fontSize: 31,
          height: 1.08,
          letterSpacing: -0.9,
          fontWeight: FontWeight.w500,
          color: color,
        ),
        children: [
          TextSpan(text: '$prefix '),
          TextSpan(
            text: italicFirst,
            style: GoogleFonts.cormorantGaramond(
              fontSize: 36,
              height: 1.04,
              fontStyle: FontStyle.italic,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.3,
              color: color,
            ),
          ),
          if (italicSecond != null && italicSecond!.isNotEmpty) ...[
            const TextSpan(text: '\n'),
            TextSpan(
              text: italicSecond,
              style: GoogleFonts.cormorantGaramond(
                fontSize: 36,
                height: 1.04,
                fontStyle: FontStyle.italic,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.3,
                color: color,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Frosted Glass Hero Card container (radius 26, pastel violet-white gradient).
class AuroraGlassCard extends StatelessWidget {
  const AuroraGlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 26,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final dark = AppTheme.isDark(context);
    final palette = ThemeController.palette;
    final isAuroraDefault = palette.id == 'aurora_glass';

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            gradient: dark
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.darkSurface.withValues(alpha: 0.88),
                      AppColors.darkSurfaceElevated.withValues(alpha: 0.72),
                    ],
                  )
                : isAuroraDefault
                    ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xC7FFFFFF),
                          Color(0x9EF4EEFF),
                          Color(0x75E3C9F8),
                        ],
                        stops: [0.0, 0.55, 1.0],
                      )
                    : LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.white.withValues(alpha: 0.82),
                          palette.lightPrimary.withValues(alpha: 0.72),
                          palette.softPrimary.withValues(alpha: 0.62),
                        ],
                        stops: const [0.0, 0.55, 1.0],
                      ),
            border: Border.all(
              color: dark
                  ? AppColors.darkBorder
                  : Colors.white.withValues(alpha: 0.86),
            ),
            boxShadow: [
              BoxShadow(
                color: palette.primary.withValues(alpha: dark ? 0.10 : 0.16),
                blurRadius: 34,
                offset: const Offset(0, 16),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Signature 48-Tick Vertical Segmented Progress Bar.
class TickProgressMeter extends StatelessWidget {
  const TickProgressMeter({
    super.key,
    required this.percent,
    this.totalTicks = 44,
    this.height = 22,
  });

  final int percent;
  final int totalTicks;
  final double height;

  @override
  Widget build(BuildContext context) {
    final dark = AppTheme.isDark(context);
    final palette = ThemeController.palette;
    final isAuroraDefault = palette.id == 'aurora_glass';
    final filledCount = ((percent.clamp(0, 100) / 100.0) * totalTicks).round();

    return SizedBox(
      height: height,
      child: Row(
        children: List.generate(totalTicks, (i) {
          final isFilled = i < filledCount;
          return Expanded(
            child: Container(
              margin: EdgeInsets.only(right: i == totalTicks - 1 ? 0 : 2.2),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(2),
                gradient: isFilled
                    ? LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: isAuroraDefault
                            ? const [
                                AppColors.meterFilledHi,
                                AppColors.meterFilled,
                              ]
                            : [palette.primaryLight, palette.primary],
                      )
                    : null,
                color: isFilled
                    ? null
                    : (dark
                        ? AppColors.darkBorder
                        : (isAuroraDefault
                            ? AppColors.meterEmpty
                            : palette.softPrimary)),
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// Signature Open-Arc C-Shaped Ring Gauge (40x40) for 2x2 Home Metric Tiles.
class OpenArcCRing extends StatelessWidget {
  const OpenArcCRing({
    super.key,
    required this.value,
    required this.color,
    this.size = 40,
  });

  /// 0.0 .. 1.0
  final double value;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _OpenArcCRingPainter(
          value: value.clamp(0.0, 1.0),
          color: color,
        ),
      ),
    );
  }
}

class _OpenArcCRingPainter extends CustomPainter {
  _OpenArcCRingPainter({required this.value, required this.color});

  final double value;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - 7) / 2;

    final trackPaint = Paint()
      ..color = color.withValues(alpha: 0.22)
      ..strokeWidth = 6.2
      ..style = PaintingStyle.stroke;

    canvas.drawCircle(center, radius, trackPaint);

    final arcPaint = Paint()
      ..color = color
      ..strokeWidth = 6.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final sweep = 2 * math.pi * (0.24 + value * 0.58);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi * 0.75,
      sweep,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _OpenArcCRingPainter oldDelegate) =>
      oldDelegate.value != value || oldDelegate.color != color;
}

/// Signature Iridescent Hatched Pill Bar + Confetti Sparkle Tail (Skin Report).
class IridescentHatchedBar extends StatelessWidget {
  const IridescentHatchedBar({super.key, required this.score});

  final int score;

  @override
  Widget build(BuildContext context) {
    final frac = (score.clamp(12, 96)) / 100.0;
    return SizedBox(
      height: 29,
      width: double.infinity,
      child: CustomPaint(
        painter: _IridescentHatchedPainter(fraction: frac),
      ),
    );
  }
}

class _IridescentHatchedPainter extends CustomPainter {
  _IridescentHatchedPainter({required this.fraction});

  final double fraction;

  @override
  void paint(Canvas canvas, Size size) {
    final fillW = size.width * fraction;
    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, fillW, size.height),
      const Radius.circular(999),
    );

    final bgPaint = Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0xFFF5C2FD),
          Color(0xFFD9B7FA),
          Color(0xFFB8C4F5),
          Color(0xFFA8C5FF),
        ],
        stops: [0.0, 0.36, 0.74, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, fillW, size.height));

    canvas.drawRRect(rrect, bgPaint);

    // Subtle diagonal hatch lines inside pill
    canvas.save();
    canvas.clipRRect(rrect);
    final hatchPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.45)
      ..strokeWidth = 1.4;
    for (double x = -10; x < fillW + 20; x += 6.0) {
      canvas.drawLine(Offset(x, size.height), Offset(x + 5, 0), hatchPaint);
    }
    canvas.restore();

    // Sparkle particle dot tail on right side
    final tailStart = fillW + 6;
    final tailWidth = (size.width - tailStart).clamp(0.0, size.width);
    if (tailWidth > 10) {
      const dots = [
        (0.08, 0.35, 2.2, Color(0xFFC68BF5)),
        (0.18, 0.62, 1.8, Color(0xFF8BA8F8)),
        (0.28, 0.28, 1.5, Color(0xFFEE95D8)),
        (0.38, 0.54, 2.3, Color(0xFFA68CF4)),
        (0.48, 0.72, 1.5, Color(0xFF7FA5F8)),
        (0.58, 0.38, 1.9, Color(0xFFDC8AEF)),
        (0.70, 0.60, 2.0, Color(0xFF8D80DD)),
        (0.80, 0.32, 1.4, Color(0xFFA8C5FF)),
        (0.92, 0.55, 1.7, Color(0xFFE69CF2)),
      ];
      for (final d in dots) {
        canvas.drawCircle(
          Offset(tailStart + tailWidth * d.$1, size.height * d.$2),
          d.$3,
          Paint()..color = d.$4.withValues(alpha: 0.85),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _IridescentHatchedPainter oldDelegate) =>
      oldDelegate.fraction != fraction;
}

/// Signature Partial-Border Rounded Rectangle Metric Card (Skin Report).
class PartialBorderMetricCard extends StatelessWidget {
  const PartialBorderMetricCard({
    super.key,
    required this.label,
    required this.percent,
    required this.borderColor,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final int percent;
  final Color borderColor;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = AppTheme.isDark(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        transform: Matrix4.translationValues(0, isSelected ? -3 : 0, 0),
        width: 82,
        height: 84,
        decoration: BoxDecoration(
          color: dark ? AppColors.darkSurface : Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? AppColors.auroraViolet.withValues(alpha: 0.28)
                  : const Color(0xFF20263E).withValues(alpha: 0.08),
              blurRadius: isSelected ? 20 : 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: CustomPaint(
          painter: _PartialBorderPainter(
            fraction: (percent.clamp(8, 100)) / 100.0,
            color: borderColor,
            trackColor: dark
                ? AppColors.darkBorder
                : const Color(0xFF111318).withValues(alpha: 0.07),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '$percent%',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary(context),
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.textSecondary(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PartialBorderPainter extends CustomPainter {
  _PartialBorderPainter({
    required this.fraction,
    required this.color,
    required this.trackColor,
  });

  final double fraction;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(1.2, 1.2, size.width - 2.4, size.height - 2.4),
      const Radius.circular(17),
    );
    final path = Path()..addRRect(rrect);

    canvas.drawPath(
      path,
      Paint()
        ..color = trackColor
        ..strokeWidth = 1.4
        ..style = PaintingStyle.stroke,
    );

    final metrics = path.computeMetrics();
    for (final m in metrics) {
      final extract = m.extractPath(0, m.length * fraction);
      canvas.drawPath(
        extract,
        Paint()
          ..color = color
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PartialBorderPainter oldDelegate) =>
      oldDelegate.fraction != fraction || oldDelegate.color != color;
}

/// Ikon Face Scan (4 sudut viewfinder membulat + wajah tersenyum + garis scan halus).
class FaceScanIcon extends StatelessWidget {
  const FaceScanIcon({
    super.key,
    this.size = 24,
    this.color = Colors.white,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _FaceScanIconPainter(color: color),
      ),
    );
  }
}

class _FaceScanIconPainter extends CustomPainter {
  _FaceScanIconPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24.0;
    final p = Paint()
      ..color = color
      ..strokeWidth = 2.0 * s
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Top-left corner
    canvas.drawPath(
      Path()
        ..moveTo(3 * s, 7.5 * s)
        ..lineTo(3 * s, 5.5 * s)
        ..quadraticBezierTo(3 * s, 3 * s, 5.5 * s, 3 * s)
        ..lineTo(7.5 * s, 3 * s),
      p,
    );
    // Top-right corner
    canvas.drawPath(
      Path()
        ..moveTo(16.5 * s, 3 * s)
        ..lineTo(18.5 * s, 3 * s)
        ..quadraticBezierTo(21 * s, 3 * s, 21 * s, 5.5 * s)
        ..lineTo(21 * s, 7.5 * s),
      p,
    );
    // Bottom-left corner
    canvas.drawPath(
      Path()
        ..moveTo(3 * s, 16.5 * s)
        ..lineTo(3 * s, 18.5 * s)
        ..quadraticBezierTo(3 * s, 21 * s, 5.5 * s, 21 * s)
        ..lineTo(7.5 * s, 21 * s),
      p,
    );
    // Bottom-right corner
    canvas.drawPath(
      Path()
        ..moveTo(16.5 * s, 21 * s)
        ..lineTo(18.5 * s, 21 * s)
        ..quadraticBezierTo(21 * s, 21 * s, 21 * s, 18.5 * s)
        ..lineTo(21 * s, 16.5 * s),
      p,
    );

    // Eyes
    final dotPaint = Paint()..color = color;
    canvas.drawCircle(Offset(9.2 * s, 10.2 * s), 1.15 * s, dotPaint);
    canvas.drawCircle(Offset(14.8 * s, 10.2 * s), 1.15 * s, dotPaint);

    // Gentle smile arc
    canvas.drawPath(
      Path()
        ..moveTo(9.2 * s, 14.8 * s)
        ..quadraticBezierTo(12 * s, 17.2 * s, 14.8 * s, 14.8 * s),
      p,
    );
  }

  @override
  bool shouldRepaint(covariant _FaceScanIconPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Helper untuk warna pastel 6 metrik dermatologis Carein.
Color auroraMetricColor(String label) {
  final l = label.toLowerCase();
  if (l.contains('acne') || l.contains('jerawat')) return AppColors.metricAcne;
  if (l.contains('oil') || l.contains('minyak')) return AppColors.metricOil;
  if (l.contains('dull') || l.contains('kusam') || l.contains('hidrasi')) {
    return AppColors.metricHydration;
  }
  if (l.contains('spot') || l.contains('flek') || l.contains('noda')) {
    return AppColors.metricSpots;
  }
  if (l.contains('red') || l.contains('kemerahan') || l.contains('barrier')) {
    return AppColors.metricBarrier;
  }
  return AppColors.metricTexture;
}

/// Nama pendek Bahasa Indonesia untuk metrik kulit pada tile/kartu.
String shortMetricName(String label) {
  final l = label.toLowerCase();
  if (l.contains('acne') || l.contains('jerawat')) return 'Jerawat';
  if (l.contains('oil') || l.contains('minyak')) return 'Minyak';
  if (l.contains('dull') || l.contains('kusam')) return 'Hidrasi';
  if (l.contains('spot') || l.contains('flek')) return 'Noda Gelap';
  if (l.contains('red') || l.contains('kemerahan')) return 'Kemerahan';
  if (l.contains('texture') || l.contains('tekstur')) return 'Tekstur';
  return label;
}
