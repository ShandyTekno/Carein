import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/analysis_service.dart';
import '../services/notification_service.dart';
import '../services/recommendation_service.dart';
import '../services/routine_storage_service.dart';
import '../theme/app_theme.dart';
import '../theme/theme_controller.dart';
import '../widgets/aurora_widgets.dart';
import 'product_detail_screen.dart';
import 'result_screen.dart';

/// Layar Rutinitas Harian AM/PM interaktif bergaya Aurora Glassmorphism:
/// - Rekomendasi otomatis dari AI berdasarkan hasil scan terakhir
/// - Centang harian tersimpan permanen & otomatis reset setiap ganti hari
/// - Tambah / hapus langkah rutinitas kustom milik pengguna sendiri
class RoutineScreen extends StatefulWidget {
  const RoutineScreen({
    super.key,
    this.onScan,
    this.showBackButton = false,
  });

  final VoidCallback? onScan;
  final bool showBackButton;

  @override
  State<RoutineScreen> createState() => _RoutineScreenState();
}

class _RoutineScreenState extends State<RoutineScreen> {
  late bool _isPm = DateTime.now().hour >= 17;

  @override
  void initState() {
    super.initState();
    RoutineStorageService.ensureLoaded();
  }

  Future<void> _toggleStep(String key) async {
    ThemeController.triggerHaptic();
    await RoutineStorageService.toggleDone(key);
  }

  Future<void> _openAddStepModal() async {
    final titleCtrl = TextEditingController();
    final activeCtrl = TextEditingController();
    String selectedCategory = 'Serum';
    String selectedMode = _isPm ? 'pm' : 'am';

    const categories = [
      'Cleanser',
      'Toner',
      'Serum',
      'Moisturizer',
      'Sunscreen',
      'Treatment',
      'Lip Care',
    ];

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final dark = AppTheme.isDark(ctx);
          final surface = dark ? AppColors.darkSurface : Colors.white;
          final textPrimary = AppTheme.textPrimary(ctx);
          final textSecondary = AppTheme.textSecondary(ctx);

          return Container(
            padding: EdgeInsets.fromLTRB(
              22,
              16,
              22,
              MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            decoration: BoxDecoration(
              color: surface,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppTheme.borderColor(ctx),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Tambah Rutinitas Sendiri',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tambahkan produk pribadimu ke jadwal Pagi atau Malam.',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      color: textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Waktu AM / PM
                  Row(
                    children: [
                      Expanded(
                        child: _ModeChoiceChip(
                          label: 'Pagi (AM)',
                          selected: selectedMode == 'am',
                          onTap: () =>
                              setSheetState(() => selectedMode = 'am'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ModeChoiceChip(
                          label: 'Malam (PM)',
                          selected: selectedMode == 'pm',
                          onTap: () =>
                              setSheetState(() => selectedMode = 'pm'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Kategori
                  Text(
                    'Kategori Langkah',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: categories.map((cat) {
                      final active = selectedCategory == cat;
                      return GestureDetector(
                        onTap: () =>
                            setSheetState(() => selectedCategory = cat),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: active
                                ? ThemeController.palette.primary
                                : (dark
                                    ? AppColors.darkSurfaceElevated
                                    : AppColors.bg),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            cat,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: active ? Colors.white : textSecondary,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),

                  // Nama Produk / Langkah
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nama Produk / Langkah',
                      hintText: 'Contoh: Cetaphil Gentle Skin Cleanser',
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Bahan Aktif / Catatan
                  TextField(
                    controller: activeCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Bahan Aktif / Catatan (Opsional)',
                      hintText: 'Contoh: Niacinamide 5%, pakai tipis-tipis',
                    ),
                  ),
                  const SizedBox(height: 18),

                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                      onPressed: () async {
                        final title = titleCtrl.text.trim();
                        if (title.isEmpty) return;
                        await RoutineStorageService.addCustomStep(
                          mode: selectedMode,
                          category: selectedCategory,
                          title: title,
                          activeIngredient: activeCtrl.text.trim(),
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (mounted) {
                          setState(() => _isPm = selectedMode == 'pm');
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                '"$title" ditambahkan ke rutinitas ${selectedMode.toUpperCase()}!',
                                style: GoogleFonts.plusJakartaSans(fontSize: 12.5),
                              ),
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          );
                        }
                      },
                      child: const Text('Simpan ke Rutinitas'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: RoutineStorageService.versionNotifier,
      builder: (context, _, __) {
        final dark = AppTheme.isDark(context);
        final latest = AnalysisService.latestResult;
        final routine = RecommendationService.getPersonalizedRoutine(latest);
        final aiProducts =
            _isPm ? routine.nightProducts : routine.morningProducts;
        final mode = _isPm ? 'pm' : 'am';
        final customSteps = RoutineStorageService.customStepsFor(mode);

        final totalCount = aiProducts.length + customSteps.length;
        int doneCount = 0;
        for (int i = 0; i < aiProducts.length; i++) {
          if (RoutineStorageService.isDone('${mode}_ai_$i')) doneCount++;
        }
        for (final c in customSteps) {
          if (RoutineStorageService.isDone(c.id)) doneCount++;
        }
        final pct =
            totalCount == 0 ? 0 : ((doneCount / totalCount) * 100).round();

        return AuroraBackground(
          child: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 96),
              children: [
                // Top Bar
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (widget.showBackButton)
                      GlassCircleButton(
                        icon: Icons.arrow_back_ios_new_rounded,
                        onTap: () => Navigator.of(context).pop(),
                      )
                    else
                      const CareinBrandRow(),
                    Row(
                      children: [
                        GlassCircleButton(
                          icon: Icons.add_rounded,
                          iconColor: ThemeController.palette.primary,
                          onTap: _openAddStepModal,
                        ),
                        if (AnalysisService.hasResult) ...[
                          const SizedBox(width: 8),
                          GlassCircleButton(
                            icon: Icons.north_east_rounded,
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
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // Editorial Headline
                Text(
                  'Rekomendasi AI + kustom · Reset otomatis tiap hari',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.textSecondary(context),
                  ),
                ),
                const SizedBox(height: 6),
                const AuroraEditorialTitle(
                  prefix: 'Rutinitas',
                  italicFirst: 'Harianmu',
                ),
                const SizedBox(height: 14),

                // Live Clock Card (Jam Sekarang Real-Time + Jadwal Pengingat)
                const _LiveClockCard(),
                const SizedBox(height: 14),

                // AM / PM Pill Switch
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: dark
                        ? AppColors.darkSurface.withValues(alpha: 0.72)
                        : Colors.white.withValues(alpha: 0.68),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: dark
                          ? AppColors.darkBorder
                          : Colors.white.withValues(alpha: 0.92),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _AmPmButton(
                          label: 'Pagi (AM)',
                          icon: Icons.wb_sunny_outlined,
                          active: !_isPm,
                          onTap: () => setState(() => _isPm = false),
                        ),
                      ),
                      Expanded(
                        child: _AmPmButton(
                          label: 'Malam (PM)',
                          icon: Icons.nightlight_outlined,
                          active: _isPm,
                          onTap: () => setState(() => _isPm = true),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Progress Glass Card with Tick Meter
                AuroraGlassCard(
                  padding: const EdgeInsets.all(15),
                  radius: 22,
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Progres ${_isPm ? 'Malam' : 'Pagi'} Hari Ini',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimary(context),
                            ),
                          ),
                          Text(
                            '$doneCount/$totalCount Selesai ($pct%)',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textPrimary(context),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TickProgressMeter(percent: pct, totalTicks: 34, height: 18),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // AI Recommended Steps
                for (int i = 0; i < aiProducts.length; i++) ...[
                  _RoutineStepCard(
                    stepNumber: '0${i + 1} · ${aiProducts[i].category}',
                    badge: 'AI',
                    title: aiProducts[i].name,
                    activeIngredient: aiProducts[i].ingredient,
                    isDone: RoutineStorageService.isDone('${mode}_ai_$i'),
                    onToggle: () => _toggleStep('${mode}_ai_$i'),
                    onTrailingTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            ProductDetailScreen(product: aiProducts[i]),
                      ),
                    ),
                    trailingIcon: Icons.chevron_right_rounded,
                  ),
                  const SizedBox(height: 10),
                ],

                // Custom User Steps
                for (int j = 0; j < customSteps.length; j++) ...[
                  _RoutineStepCard(
                    stepNumber:
                        '0${aiProducts.length + j + 1} · ${customSteps[j].category}',
                    badge: 'Kustom',
                    title: customSteps[j].title,
                    activeIngredient: customSteps[j].activeIngredient,
                    isDone: RoutineStorageService.isDone(customSteps[j].id),
                    onToggle: () => _toggleStep(customSteps[j].id),
                    onTrailingTap: () => RoutineStorageService.removeCustomStep(
                      customSteps[j].id,
                    ),
                    trailingIcon: Icons.delete_outline_rounded,
                    trailingColor: AppColors.danger,
                  ),
                  const SizedBox(height: 10),
                ],

                const SizedBox(height: 6),

                // Add Custom Routine CTA
                GestureDetector(
                  onTap: _openAddStepModal,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    decoration: BoxDecoration(
                      color: dark
                          ? AppColors.darkSurface.withValues(alpha: 0.72)
                          : Colors.white.withValues(alpha: 0.76),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: ThemeController.palette.primary
                            .withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.add_circle_outline_rounded,
                          size: 18,
                          color: ThemeController.palette.primary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Tambah Rutinitas Sendiri',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: ThemeController.palette.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _LiveClockCard extends StatefulWidget {
  const _LiveClockCard();

  @override
  State<_LiveClockCard> createState() => _LiveClockCardState();
}

class _LiveClockCardState extends State<_LiveClockCard> {
  late DateTime _now = DateTime.now();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _now = DateTime.now());
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _two(int v) => v.toString().padLeft(2, '0');

  String _dayName(int weekday) => const [
        '',
        'Senin',
        'Selasa',
        'Rabu',
        'Kamis',
        'Jumat',
        'Sabtu',
        'Minggu',
      ][weekday];

  String _monthName(int month) => const [
        '',
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'Mei',
        'Jun',
        'Jul',
        'Agu',
        'Sep',
        'Okt',
        'Nov',
        'Des',
      ][month];

  String _periodLabel(int hour) {
    if (hour >= 4 && hour < 11) return 'Waktu Pagi';
    if (hour >= 11 && hour < 15) return 'Waktu Siang';
    if (hour >= 15 && hour < 18) return 'Waktu Sore';
    return 'Waktu Malam';
  }

  @override
  Widget build(BuildContext context) {
    final dark = AppTheme.isDark(context);
    final accent = ThemeController.palette.primary;
    final rem = NotificationService.current;
    final isNight = _now.hour >= 17 || _now.hour < 4;
    final targetTime = isNight ? rem.nightTime : rem.morningTime;
    final reminderLabel =
        '${_two(targetTime.hour)}:${_two(targetTime.minute)} WIB';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
      decoration: BoxDecoration(
        color: dark
            ? AppColors.darkSurface.withValues(alpha: 0.86)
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
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: dark ? 0.22 : 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              isNight ? Icons.nightlight_round : Icons.wb_sunny_rounded,
              size: 20,
              color: isNight ? accent : AppColors.amber,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_two(_now.hour)}:${_two(_now.minute)}:${_two(_now.second)} WIB',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: AppTheme.textPrimary(context),
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  '${_dayName(_now.weekday)}, ${_now.day} ${_monthName(_now.month)} ${_now.year} · Pengingat $reminderLabel',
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
              color: accent.withValues(alpha: dark ? 0.22 : 0.12),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              _periodLabel(_now.hour),
              style: GoogleFonts.plusJakartaSans(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: accent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeChoiceChip extends StatelessWidget {
  const _ModeChoiceChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = AppTheme.isDark(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected
              ? ThemeController.palette.primary
              : (dark ? AppColors.darkSurfaceElevated : AppColors.bg),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppTheme.textSecondary(context),
          ),
        ),
      ),
    );
  }
}

class _AmPmButton extends StatelessWidget {
  const _AmPmButton({
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = AppTheme.isDark(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        height: 40,
        decoration: BoxDecoration(
          color: active
              ? (dark ? AppColors.darkSurfaceElevated : Colors.white)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: ThemeController.palette.primary
                        .withValues(alpha: 0.16),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ]
              : [],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: active
                  ? AppTheme.textPrimary(context)
                  : AppTheme.textSecondary(context),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12.5,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active
                    ? AppTheme.textPrimary(context)
                    : AppTheme.textSecondary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoutineStepCard extends StatelessWidget {
  const _RoutineStepCard({
    required this.stepNumber,
    required this.badge,
    required this.title,
    required this.activeIngredient,
    required this.isDone,
    required this.onToggle,
    required this.onTrailingTap,
    required this.trailingIcon,
    this.trailingColor,
  });

  final String stepNumber;
  final String badge;
  final String title;
  final String activeIngredient;
  final bool isDone;
  final VoidCallback onToggle;
  final VoidCallback onTrailingTap;
  final IconData trailingIcon;
  final Color? trailingColor;

  @override
  Widget build(BuildContext context) {
    final dark = AppTheme.isDark(context);
    final accent = ThemeController.palette.primary;

    return GestureDetector(
      onTap: onToggle,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: dark
              ? AppColors.darkSurface.withValues(alpha: isDone ? 0.55 : 0.88)
              : Colors.white.withValues(alpha: isDone ? 0.66 : 0.88),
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
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: isDone ? ThemeController.palette.brandGradient : null,
                border: isDone
                    ? null
                    : Border.all(color: const Color(0xFFC8C4DE), width: 2),
              ),
              child: isDone
                  ? const Icon(Icons.check_rounded,
                      size: 15, color: Colors.white)
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          stepNumber.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: accent,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: badge == 'Kustom'
                              ? const Color(0xFFE9F8F5)
                              : accent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          badge,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: badge == 'Kustom'
                                ? const Color(0xFF2E8E7E)
                                : accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    title,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary(context)
                          .withValues(alpha: isDone ? 0.6 : 1.0),
                      decoration: isDone ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Bahan aktif: $activeIngredient',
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
            IconButton(
              onPressed: onTrailingTap,
              icon: Icon(
                trailingIcon,
                size: 19,
                color: trailingColor ?? AppTheme.textSecondary(context),
              ),
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
      ),
    );
  }
}
