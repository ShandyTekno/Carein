import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/dummy_models.dart';
import '../services/analysis_service.dart';
import '../services/recommendation_service.dart';
import '../services/routine_storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/aurora_widgets.dart';
import 'product_detail_screen.dart';

/// Layar Kurasi Skincare (Produk) bergaya Aurora Glassmorphism.
/// Dapat digunakan sebagai tab di MainShell (`embedded: true`) maupun halaman penuh.
class RecommendationScreen extends StatefulWidget {
  const RecommendationScreen({
    super.key,
    this.analysisResult,
    this.embedded = false,
    this.onScan,
  });

  final AnalysisResult? analysisResult;
  final bool embedded;
  final VoidCallback? onScan;

  @override
  State<RecommendationScreen> createState() => _RecommendationScreenState();
}

class _RecommendationScreenState extends State<RecommendationScreen> {
  String? _selectedCategory; // null = Otomatis (AI), 'acne', 'oily', 'spots', 'dry', 'normal'

  @override
  Widget build(BuildContext context) {
    final result = widget.analysisResult ?? AnalysisService.latestResult;
    final routine = RecommendationService.getPersonalizedRoutine(
      result,
      overrideProfile: _selectedCategory,
    );

    final allProducts = <Product>[
      ...routine.morningProducts,
      ...routine.nightProducts,
    ];
    // Hilangkan duplikat berdasarkan nama produk
    final uniqueProducts = <Product>[];
    final seenNames = <String>{};
    for (final p in allProducts) {
      if (seenNames.add(p.name)) {
        uniqueProducts.add(p);
      }
    }

    final categories = <({String? id, String label})>[
      (id: null, label: 'Semua (AI)'),
      (id: 'acne', label: 'Jerawat'),
      (id: 'dry', label: 'Hidrasi'),
      (id: 'spots', label: 'Noda Gelap'),
      (id: 'oily', label: 'Minyak'),
      (id: 'normal', label: 'Prima'),
    ];

    final content = AuroraBackground(
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                20,
                14,
                20,
                widget.embedded ? 96 : 32,
              ),
              children: [
                // Top Bar
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (widget.embedded)
                      const CareinBrandRow()
                    else
                      GlassCircleButton(
                        icon: Icons.arrow_back_ios_new_rounded,
                        onTap: () => Navigator.of(context).pop(),
                      ),
                    if (widget.onScan != null)
                      GlassCircleButton(
                        icon: Icons.center_focus_weak_rounded,
                        onTap: widget.onScan!,
                      )
                    else
                      const SizedBox(width: 40),
                  ],
                ),
                const SizedBox(height: 18),

                // Editorial Headline
                Text(
                  result.metrics.isEmpty
                      ? 'Belum ada hasil scan · produk dasar untuk semua kulit'
                      : 'Dipetakan dari 6 metrik kulitmu · ${routine.primaryFocus}',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.textSecondary(context),
                  ),
                ),
                const SizedBox(height: 6),
                const AuroraEditorialTitle(
                  prefix: 'Kurasi',
                  italicFirst: 'Skincare',
                ),
                const SizedBox(height: 16),

                // Filter Pills Row
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: categories.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, i) {
                      final c = categories[i];
                      final isActive = _selectedCategory == c.id;
                      final dark = AppTheme.isDark(context);
                      return GestureDetector(
                        onTap: () => setState(() => _selectedCategory = c.id),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: isActive
                                ? (dark ? Colors.white : AppColors.navy)
                                : (dark
                                    ? AppColors.darkSurface
                                        .withValues(alpha: 0.8)
                                    : Colors.white.withValues(alpha: 0.78)),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: isActive
                                  ? Colors.transparent
                                  : (dark
                                      ? AppColors.darkBorder
                                      : Colors.white.withValues(alpha: 0.92)),
                            ),
                          ),
                          child: Text(
                            c.label,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isActive
                                  ? (dark ? AppColors.navy : Colors.white)
                                  : AppTheme.textSecondary(context),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),

                // Product Cards
                for (int i = 0; i < uniqueProducts.length; i++) ...[
                  _AuroraProductCard(
                    product: uniqueProducts[i],
                    matchScore: 96 - (i * 2).clamp(0, 10),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            ProductDetailScreen(product: uniqueProducts[i]),
                      ),
                    ),
                    onAddToRoutine: () async {
                      final p = uniqueProducts[i];
                      await RoutineStorageService.addCustomStep(
                        mode: 'am',
                        category: p.category,
                        title: p.name,
                        activeIngredient: p.ingredient,
                      );
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            '${p.name} ditambahkan ke Rutinitas Pagi (AM)!',
                            style: GoogleFonts.plusJakartaSans(fontSize: 12.5),
                          ),
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    if (widget.embedded) return content;
    return Scaffold(body: content);
  }
}

class _AuroraProductCard extends StatelessWidget {
  const _AuroraProductCard({
    required this.product,
    required this.matchScore,
    required this.onTap,
    required this.onAddToRoutine,
  });

  final Product product;
  final int matchScore;
  final VoidCallback onTap;
  final VoidCallback onAddToRoutine;

  @override
  Widget build(BuildContext context) {
    final dark = AppTheme.isDark(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: dark
              ? AppColors.darkSurface.withValues(alpha: 0.88)
              : Colors.white.withValues(alpha: 0.86),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: dark
                ? AppColors.darkBorder
                : Colors.white.withValues(alpha: 0.94),
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF697298).withValues(alpha: 0.08),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Product thumbnail / bottle icon
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: product.tint.withValues(alpha: dark ? 0.20 : 0.16),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: product.imageAsset != null &&
                          product.imageAsset!.isNotEmpty
                      ? (product.imageAsset!.startsWith('http://') ||
                              product.imageAsset!.startsWith('https://')
                          ? Image.network(
                              product.imageAsset!,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => Icon(
                                Icons.water_drop_outlined,
                                color: product.tint,
                                size: 24,
                              ),
                            )
                          : Image.asset(
                              product.imageAsset!,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => Icon(
                                Icons.water_drop_outlined,
                                color: product.tint,
                                size: 24,
                              ),
                            ))
                      : Icon(
                          Icons.water_drop_outlined,
                          color: product.tint,
                          size: 24,
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${product.brand.toUpperCase()} · ${product.category}',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        product.name,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary(context),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        product.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11.5,
                          height: 1.4,
                          color: AppTheme.textSecondary(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _MiniPill(
                  text: '$matchScore% Cocok',
                  bg: const Color(0xFFF3EBFF),
                  fg: const Color(0xFF7454D6),
                ),
                _MiniPill(
                  text: product.ingredient,
                  bg: const Color(0xFFF1F5FD),
                  fg: const Color(0xFF4669C9),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.only(top: 10),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: dark
                        ? AppColors.darkBorder
                        : const Color(0xFF111318).withValues(alpha: 0.06),
                  ),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    product.price,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                  Row(
                    children: [
                      GestureDetector(
                        onTap: onAddToRoutine,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 11, vertical: 6),
                          decoration: BoxDecoration(
                            color: dark
                                ? AppColors.darkSurfaceElevated
                                : const Color(0xFFF3EBFF),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '+ Rutinitas',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF7454D6),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: dark ? Colors.white : AppColors.navy,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'Detail',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: dark ? AppColors.navy : Colors.white,
                          ),
                        ),
                      ),
                    ],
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

class _MiniPill extends StatelessWidget {
  const _MiniPill({required this.text, required this.bg, required this.fg});

  final String text;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    final dark = AppTheme.isDark(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: dark ? fg.withValues(alpha: 0.18) : bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}
