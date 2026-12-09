import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/dummy_models.dart';
import '../services/analysis_service.dart';
import '../services/recommendation_service.dart';
import '../theme/app_theme.dart';
import '../widgets/product_card.dart';

class RecommendationScreen extends StatefulWidget {
  const RecommendationScreen({super.key, this.analysisResult});

  final AnalysisResult? analysisResult;

  @override
  State<RecommendationScreen> createState() => _RecommendationScreenState();
}

class _RecommendationScreenState extends State<RecommendationScreen> {
  int _selectedFilter = 0; // 0: All, 1: Morning, 2: Night
  String? _selectedCategory; // null = Otomatis (AI), 'oily', 'acne', 'spots', 'dry', 'normal'

  @override
  Widget build(BuildContext context) {
    final result = widget.analysisResult ?? AnalysisService.latestResult;
    final routine = RecommendationService.getPersonalizedRoutine(
      result,
      overrideProfile: _selectedCategory,
    );

    return Scaffold(
      backgroundColor: AppTheme.bgColor(context),
      appBar: AppBar(
        title: Text(
          'Rekomendasi Skincare',
          style: GoogleFonts.nunito(
            fontWeight: FontWeight.w800,
            color: AppTheme.textPrimary(context),
          ),
        ),
        centerTitle: true,
        leading: GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: Container(
            margin: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppTheme.surfaceColor(context),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.borderColor(context)),
            ),
            child: Icon(Icons.arrow_back_rounded,
                size: 20, color: AppTheme.textPrimary(context)),
          ),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            // ── Category Selector Pills ──────────────────────────────────────
            _categorySelector(routine),
            const SizedBox(height: 16),

            // ── Personal Summary Card ────────────────────────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFF0FDFA), Color(0xFFFFF5F0)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.18),
                ),
                boxShadow: AppTheme.softShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 11, vertical: 5),
                        decoration: BoxDecoration(
                          gradient: AppTheme.brandGradient,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.spa_rounded,
                                size: 12, color: Colors.white),
                            const SizedBox(width: 5),
                            Text(
                              'Kulit ${routine.skinType}',
                              style: GoogleFonts.nunito(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 11, vertical: 5),
                        decoration: BoxDecoration(
                          color: routine.tierColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: routine.tierColor.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: routine.tierColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              routine.tierBadge,
                              style: GoogleFonts.nunito(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: routine.tierColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    routine.primaryFocus,
                    style: GoogleFonts.nunito(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: AppColors.navy,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    routine.focusDescription,
                    style: GoogleFonts.nunito(
                      fontSize: 13.5,
                      color: AppColors.grey,
                      fontWeight: FontWeight.w600,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Educational Box Explaining Product Count According to Score Tier
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: routine.tierColor.withValues(alpha: 0.20),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.lightbulb_outline_rounded,
                            size: 18, color: routine.tierColor),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            routine.tierExplanation,
                            style: GoogleFonts.nunito(
                              fontSize: 12,
                              color: AppColors.navy,
                              height: 1.4,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // ── Filter Chips ─────────────────────────────────────────────────
            _filterChips(routine),
            const SizedBox(height: 20),

            // ── Morning Routine ──────────────────────────────────────────────
            if (_selectedFilter == 0 || _selectedFilter == 1) ...[
              ..._routineSection(
                title: 'Rutinitas Pagi',
                subtitle: 'Perlindungan harian & hidrasi seimbang',
                icon: Icons.wb_sunny_rounded,
                color: AppColors.amber,
                products: routine.morningProducts,
              ),
              const SizedBox(height: 20),
            ],

            // ── Night Routine ────────────────────────────────────────────────
            if (_selectedFilter == 0 || _selectedFilter == 2) ...[
              ..._routineSection(
                title: 'Rutinitas Malam',
                subtitle: 'Eksfoliasi lembut & regenerasi skin barrier',
                icon: Icons.nightlight_round,
                color: AppColors.secondary,
                products: routine.nightProducts,
              ),
            ],
          ],
        ),
          ),
        ),
      ),
    );
  }

  Widget _categorySelector(RoutineRecommendation routine) {
    final categories = [
      {'id': null, 'label': '🤖 Otomatis (AI)'},
      {'id': 'oily', 'label': '🛢️ Berminyak'},
      {'id': 'acne', 'label': '🔴 Jerawat'},
      {'id': 'spots', 'label': '✨ Flek & Gelap'},
      {'id': 'dry', 'label': '💧 Kulit Kering'},
      {'id': 'normal', 'label': '🌿 Kulit Prima'},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Pilihan Masalah Kulit:',
              style: GoogleFonts.nunito(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
              ),
            ),
            const Spacer(),
            Text(
              _selectedCategory == null ? '⚡ Terdeteksi AI' : '🎯 Mode Terpilih',
              style: GoogleFonts.nunito(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(
            children: categories.map((cat) {
              final id = cat['id'] as String?;
              final isSelected = _selectedCategory == id;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: GestureDetector(
                  onTap: () => setState(() => _selectedCategory = id),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.navy : AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color:
                            isSelected ? AppColors.navy : AppColors.border,
                        width: 1.2,
                      ),
                      boxShadow: isSelected ? AppTheme.softShadow : [],
                    ),
                    child: Text(
                      cat['label'] as String,
                      style: GoogleFonts.nunito(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: isSelected ? Colors.white : AppColors.navy,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _filterChips(RoutineRecommendation routine) {
    final filters = [
      'Semua (${routine.morningProducts.length + routine.nightProducts.length})',
      '☀️ Pagi (${routine.morningProducts.length})',
      '🌙 Malam (${routine.nightProducts.length})',
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: List.generate(filters.length, (index) {
          final isSelected = _selectedFilter == index;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => setState(() => _selectedFilter = index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color:
                        isSelected ? AppColors.primary : AppColors.border,
                    width: 1.2,
                  ),
                  boxShadow: isSelected ? AppTheme.brandGlow : [],
                ),
                child: Text(
                  filters[index],
                  style: GoogleFonts.nunito(
                    color: isSelected ? Colors.white : AppColors.navy,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  List<Widget> _routineSection({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required List<Product> products,
  }) {
    return [
      Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, size: 22, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.nunito(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: AppColors.navy,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: GoogleFonts.nunito(
                    fontSize: 12.5,
                    color: AppColors.grey,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 14),
      for (var i = 0; i < products.length; i++) ...[
        // Step label
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Row(
            children: [
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.softPrimary,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${i + 1}',
                  style: GoogleFonts.nunito(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Langkah ${i + 1}: ${products[i].category}',
                style: GoogleFonts.nunito(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy,
                ),
              ),
            ],
          ),
        ),
        ProductCard(product: products[i]),
        const SizedBox(height: 14),
      ],
    ];
  }
}
