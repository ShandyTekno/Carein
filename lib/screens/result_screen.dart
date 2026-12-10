import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/dummy_models.dart';
import '../services/analysis_service.dart';
import '../theme/app_theme.dart';
import '../theme/theme_controller.dart';
import '../widgets/aurora_widgets.dart';
import 'recommendation_screen.dart';

/// Layar Hasil Analisis (Your Skin Report) bergaya Aurora Glassmorphism:
/// - Foto wajah atas dengan Interactive Glowing Facial Landmark Pins
/// - Frosted Pearl Draggable Bottom Sheet
/// - Iridescent Hatched Pill Bar + Sparkle Tail
/// - Partial-Border Metric Cards untuk seluruh 6 parameter Carein
/// - Holographic AI Routine CTA Banner
class ResultScreen extends StatefulWidget {
  const ResultScreen({
    super.key,
    required this.result,
    this.imageBytes,
    this.fromHistory = false,
    this.mirrorImage = false,
  });

  final AnalysisResult result;
  final Uint8List? imageBytes;
  final bool fromHistory;
  final bool mirrorImage;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  int _selectedMetricIdx = 0;

  static const List<Offset> _landmarkFractions = [
    Offset(0.50, 0.38), // Forehead / Acne / T-Zone
    Offset(0.36, 0.56), // Left Cheek / Oiliness
    Offset(0.64, 0.54), // Right Cheek / Dullness
    Offset(0.60, 0.72), // Chin / Dark Spots
  ];

  @override
  Widget build(BuildContext context) {
    final dark = AppTheme.isDark(context);
    final metrics = widget.result.metrics;
    final activeIdx =
        metrics.isEmpty ? 0 : _selectedMetricIdx.clamp(0, metrics.length - 1);
    final activeMetric = metrics.isNotEmpty ? metrics[activeIdx] : null;
    final saveStatus = AnalysisService.lastSaveStatus;

    return Scaffold(
      backgroundColor: dark ? AppColors.darkBg : const Color(0xFFEFECE6),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // ── 1. Top Portrait Face Photo + Soft Top Fade ─────────────────
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: MediaQuery.of(context).size.height * 0.56,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _buildPortraitImage(),
                    // Top soft pearl fade so header stays crisp
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: 112,
                      child: IgnorePointer(
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: dark
                                  ? [
                                      AppColors.darkBg.withValues(alpha: 0.92),
                                      AppColors.darkBg.withValues(alpha: 0.0),
                                    ]
                                  : [
                                      const Color(0xF5F2EFE9),
                                      const Color(0xB8F2EFE9),
                                      const Color(0x00F2EFE9),
                                    ],
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Interactive Glowing Facial Landmark Pins
                    LayoutBuilder(
                      builder: (context, box) {
                        final count = metrics.length < _landmarkFractions.length
                            ? metrics.length
                            : _landmarkFractions.length;
                        return Stack(
                          children: List.generate(count, (i) {
                            final pos = _landmarkFractions[i];
                            final m = metrics[i];
                            final isActive = i == activeIdx;
                            return Positioned(
                              left: box.maxWidth * pos.dx - 38,
                              top: box.maxHeight * pos.dy - 22,
                              child: GestureDetector(
                                onTap: () {
                                  ThemeController.triggerHaptic();
                                  setState(() => _selectedMetricIdx = i);
                                },
                                child: SizedBox(
                                  width: 76,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 220),
                                        width: isActive ? 15 : 11,
                                        height: isActive ? 15 : 11,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: Colors.white
                                              .withValues(alpha: 0.96),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.white
                                                  .withValues(alpha: 0.85),
                                              blurRadius: isActive ? 18 : 10,
                                              spreadRadius: isActive ? 5 : 2,
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (isActive) ...[
                                        const SizedBox(height: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.white
                                                .withValues(alpha: 0.86),
                                            borderRadius:
                                                BorderRadius.circular(999),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black
                                                    .withValues(alpha: 0.08),
                                                blurRadius: 8,
                                              ),
                                            ],
                                          ),
                                          child: Text(
                                            shortMetricName(m.label),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.navy,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),
                        );
                      },
                    ),
                  ],
                ),
              ),

              // ── 2. Top Floating Header ─────────────────────────────────────
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        GlassCircleButton(
                          icon: Icons.arrow_back_ios_new_rounded,
                          onTap: () => Navigator.of(context).pop(),
                        ),
                        Text(
                          'Hasil Analisis',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary(context),
                            letterSpacing: -0.2,
                          ),
                        ),
                        GlassCircleButton(
                          icon: saveStatus?.isSavedToCloud == true
                              ? Icons.cloud_done_outlined
                              : Icons.bookmark_border_rounded,
                          onTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  saveStatus?.message ??
                                      'Hasil analisis tersimpan di riwayat.',
                                  style: GoogleFonts.plusJakartaSans(
                                      fontSize: 12.5),
                                ),
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // ── 3. Floating Frosted Pearl Draggable Bottom Sheet ───────────
              DraggableScrollableSheet(
                initialChildSize: 0.54,
                minChildSize: 0.50,
                maxChildSize: 0.88,
                builder: (context, scrollCtrl) {
                  return ClipRRect(
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(30)),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(30),
                          ),
                          gradient: dark
                              ? LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    AppColors.darkSurface
                                        .withValues(alpha: 0.94),
                                    AppColors.darkBg,
                                  ],
                                )
                              : const LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0xEDFCF9F7),
                                    Color(0xFAFFFFFF),
                                    Color(0xFFFFFFFF),
                                  ],
                                  stops: [0.0, 0.32, 1.0],
                                ),
                          border: Border(
                            top: BorderSide(
                              color: dark
                                  ? AppColors.darkBorder
                                  : Colors.white.withValues(alpha: 0.95),
                            ),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 34,
                              offset: const Offset(0, -12),
                            ),
                          ],
                        ),
                        child: ListView(
                          controller: scrollCtrl,
                          padding: const EdgeInsets.fromLTRB(18, 10, 18, 30),
                          children: [
                            // Drag Handle
                            Center(
                              child: Container(
                                width: 44,
                                height: 4,
                                margin: const EdgeInsets.only(bottom: 16),
                                decoration: BoxDecoration(
                                  color: AppColors.lightGrey
                                      .withValues(alpha: 0.55),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                              ),
                            ),

                            // Score Row
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Skor Kesehatan',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                    color: AppTheme.textPrimary(context),
                                  ),
                                ),
                                Text(
                                  '${widget.result.score} / 100%',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.textPrimary(context),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),

                            // Signature Iridescent Hatched Pill Bar + Sparkle Tail
                            IridescentHatchedBar(score: widget.result.score),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Kurang',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 10.5,
                                    color: AppTheme.textSecondary(context),
                                  ),
                                ),
                                Text(
                                  widget.result.rating,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textPrimary(context),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // Signature Partial-Border Metric Cards (6 Metrics)
                            SizedBox(
                              height: 94,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                clipBehavior: Clip.none,
                                itemCount: metrics.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(width: 9),
                                itemBuilder: (context, i) {
                                  final m = metrics[i];
                                  return PartialBorderMetricCard(
                                    label: shortMetricName(m.label),
                                    percent: (m.value * 100).round(),
                                    borderColor: auroraMetricColor(m.label),
                                    isSelected: i == activeIdx,
                                    onTap: () {
                                      ThemeController.triggerHaptic();
                                      setState(() => _selectedMetricIdx = i);
                                    },
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 14),

                            // Signature Holographic AI Routine CTA Banner
                            GestureDetector(
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => RecommendationScreen(
                                    analysisResult: widget.result,
                                  ),
                                ),
                              ),
                              child: Container(
                                padding: const EdgeInsets.fromLTRB(
                                    16, 12, 12, 12),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(22),
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFFF8F8FB),
                                      Color(0xFFFDF2FF),
                                      Color(0xFFE7B7F8),
                                      Color(0xFFB48FF5),
                                    ],
                                    stops: [0.0, 0.45, 0.78, 1.0],
                                  ),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.92),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFFB48FF5)
                                          .withValues(alpha: 0.35),
                                      blurRadius: 22,
                                      offset: const Offset(0, 10),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'AI Carein menganalisis kulitmu & menyusun rutinitas AM/PM dengan produk terbaik.',
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 11.8,
                                          height: 1.42,
                                          fontWeight: FontWeight.w500,
                                          color: const Color(0xFF262932),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: AppColors.auroraViolet
                                                .withValues(alpha: 0.25),
                                            blurRadius: 14,
                                            offset: const Offset(0, 5),
                                          ),
                                        ],
                                      ),
                                      child: const Icon(
                                        Icons.auto_awesome_rounded,
                                        size: 18,
                                        color: Color(0xFF2A2538),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),

                            // Skin Type Row
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Tipe Kulit',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w500,
                                    color: AppTheme.textSecondary(context),
                                  ),
                                ),
                                Text(
                                  widget.result.skinType,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.textPrimary(context),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),

                            // Active Metric Detail & AI Insight Card
                            if (activeMetric != null)
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: dark
                                      ? AppColors.darkSurfaceElevated
                                      : const Color(0xFFF7F8FC),
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'Fokus: ${shortMetricName(activeMetric.label)} (${(activeMetric.value * 100).round()}%)',
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.textPrimary(context),
                                          ),
                                        ),
                                        Text(
                                          activeMetric.level,
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      widget.result.insight,
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 12,
                                        height: 1.5,
                                        color: AppTheme.textSecondary(context),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                            const SizedBox(height: 14),

                            // Primary Gradient Pill CTA
                            GestureDetector(
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => RecommendationScreen(
                                    analysisResult: widget.result,
                                  ),
                                ),
                              ),
                              child: Container(
                                width: double.infinity,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(999),
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFF9C7CF2),
                                      Color(0xFF7C96F7),
                                    ],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.auroraViolet
                                          .withValues(alpha: 0.42),
                                      blurRadius: 20,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: Center(
                                  child: Text(
                                    'Lihat Rekomendasi Skincare',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPortraitImage() {
    if (widget.imageBytes != null) {
      return Transform.flip(
        flipX: widget.mirrorImage,
        child: Image.memory(
          widget.imageBytes!,
          fit: BoxFit.cover,
          alignment: const Alignment(0, -0.2),
        ),
      );
    }

    final url = widget.result.imageUrl;
    if (url != null && url.isNotEmpty) {
      if (url.startsWith('data:image')) {
        try {
          final b64 = url.split(',').last;
          return Image.memory(
            base64Decode(b64),
            fit: BoxFit.cover,
            alignment: const Alignment(0, -0.2),
          );
        } catch (_) {}
      } else {
        return Image.network(
          url,
          fit: BoxFit.cover,
          alignment: const Alignment(0, -0.2),
          errorBuilder: (_, __, ___) => _fallbackPortrait(),
        );
      }
    }
    return _fallbackPortrait();
  }

  Widget _fallbackPortrait() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFD9E7F4), Color(0xFFF5E3D9), Color(0xFFE3C9F8)],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.face_retouching_natural_rounded,
          size: 110,
          color: AppColors.primary.withValues(alpha: 0.45),
        ),
      ),
    );
  }
}
