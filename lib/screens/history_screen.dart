import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/dummy_models.dart';
import '../services/analysis_service.dart';
import '../services/app_settings_service.dart';
import '../theme/app_theme.dart';
import '../widgets/aurora_widgets.dart';
import 'result_screen.dart';

/// Layar Riwayat & Progres Kulit bergaya Aurora Glassmorphism:
/// - Trend Line Chart dinamis dari riwayat skor kulit
/// - Daftar riwayat scan Supabase dengan thumbnail foto & delta skor
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, this.onScan});

  final VoidCallback? onScan;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<AnalysisResult>? _items;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    AnalysisService.versionNotifier.addListener(_syncFromCache);
    _loadHistory();
  }

  @override
  void dispose() {
    AnalysisService.versionNotifier.removeListener(_syncFromCache);
    super.dispose();
  }

  /// Hasil scan baru atau pergantian akun langsung terlihat tanpa tarik-refresh.
  void _syncFromCache() {
    if (mounted) setState(() => _items = AnalysisService.history);
  }

  Future<void> _loadHistory() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await AnalysisService.fetchHistory();
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat riwayat: $e';
        _loading = false;
        _items = [];
      });
    }
  }

  Future<void> _clearHistory() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(
          'Hapus Riwayat',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Semua riwayat dan foto wajahmu akan dihapus permanen. Lanjutkan?',
          style: GoogleFonts.plusJakartaSans(fontSize: 13.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    final status = await AnalysisService.clearHistory();
    if (!mounted) return;
    final message = switch (status) {
      ClearHistoryStatus.success => 'Riwayat dan foto sudah dihapus.',
      ClearHistoryStatus.photosRemain =>
        'Riwayat dihapus, tetapi foto di cloud belum bisa dihapus.',
      ClearHistoryStatus.failed =>
        'Riwayat gagal dihapus. Periksa koneksi internet lalu coba lagi.',
    };
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = _items ?? const <AnalysisResult>[];

    return AuroraBackground(
      child: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadHistory,
          color: AppColors.primary,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 96),
            children: [
              // Top Bar
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const CareinBrandRow(),
                  Row(
                    children: [
                      if (items.isNotEmpty) ...[
                        GlassCircleButton(
                          icon: Icons.delete_outline_rounded,
                          iconColor: AppColors.danger,
                          onTap: _clearHistory,
                        ),
                        const SizedBox(width: 8),
                      ],
                      if (widget.onScan != null)
                        GlassCircleButton(
                          icon: Icons.center_focus_weak_rounded,
                          onTap: widget.onScan!,
                        ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Editorial Headline
              Text(
                AppSettingsService.savePhotosToCloud
                    ? 'Tersimpan di Cloud Database Supabase'
                    : 'Tersimpan di HP ini saja',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.textSecondary(context),
                ),
              ),
              const SizedBox(height: 6),
              const AuroraEditorialTitle(
                prefix: 'Progres',
                italicFirst: 'Kulitmu',
              ),
              const SizedBox(height: 18),

              if (_loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 64),
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                )
              else if (_error != null)
                AuroraGlassCard(
                  child: Column(
                    children: [
                      const Icon(Icons.cloud_off_rounded,
                          size: 36, color: AppColors.danger),
                      const SizedBox(height: 10),
                      Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.plusJakartaSans(fontSize: 12.5),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: _loadHistory,
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                )
              else if (items.isEmpty)
                AuroraGlassCard(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      const Icon(Icons.bar_chart_rounded,
                          size: 40, color: AppColors.primary),
                      const SizedBox(height: 12),
                      Text(
                        'Belum Ada Riwayat',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary(context),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Mulai pemindaian wajah pertamamu untuk melacak perkembangan 6 metrik kulit.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12.5,
                          color: AppTheme.textSecondary(context),
                        ),
                      ),
                    ],
                  ),
                )
              else ...[
                // Trend Line Chart Glass Card
                _TrendChartCard(items: items),
                const SizedBox(height: 18),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Riwayat Pemindaian',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary(context),
                      ),
                    ),
                    Text(
                      '${items.length} rekaman',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11.5,
                        color: AppTheme.textSecondary(context),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                for (int i = 0; i < items.length; i++) ...[
                  _AuroraHistoryItem(
                    result: items[i],
                    deltaLabel: _deltaLabel(items, i),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ResultScreen(
                          result: items[i],
                          fromHistory: true,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _deltaLabel(List<AnalysisResult> items, int i) {
    if (i == items.length - 1) return 'Awal';
    final diff = items[i].score - items[i + 1].score;
    if (diff > 0) return '+$diff%';
    if (diff < 0) return '$diff%';
    return 'Stabil';
  }
}

class _TrendChartCard extends StatelessWidget {
  const _TrendChartCard({required this.items});

  final List<AnalysisResult> items;

  @override
  Widget build(BuildContext context) {
    // Urutkan kronologis (lama -> baru) maksimal 6 titik terakhir
    final chrono = items.take(6).toList().reversed.toList();
    final firstScore = chrono.first.score;
    final lastScore = chrono.last.score;
    final diff = lastScore - firstScore;
    final pctBadge = diff >= 0 ? '+$diff poin' : '$diff poin';

    return AuroraGlassCard(
      padding: const EdgeInsets.all(16),
      radius: 24,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tren Skor Kesehatan',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${chrono.length} pemindaian terakhir · Skor terkini $lastScore',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFE9F8F5),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  pctBadge,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF2E8E7E),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 105,
            width: double.infinity,
            child: CustomPaint(
              painter: _AuroraTrendPainter(
                scores: chrono.map((e) => e.score.toDouble()).toList(),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${chrono.first.date} (${chrono.first.score})',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 10,
                  color: AppTheme.textSecondary(context),
                ),
              ),
              Text(
                '${chrono.last.date} (${chrono.last.score})',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary(context),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AuroraTrendPainter extends CustomPainter {
  _AuroraTrendPainter({required this.scores});

  final List<double> scores;

  @override
  void paint(Canvas canvas, Size size) {
    if (scores.isEmpty) return;

    final pts = <Offset>[];
    final count = scores.length;
    for (int i = 0; i < count; i++) {
      final x = count == 1
          ? size.width / 2
          : 10 + (i / (count - 1)) * (size.width - 20);
      final normalized = ((scores[i] - 30) / 70.0).clamp(0.08, 0.94);
      final y = size.height - (normalized * (size.height - 20)) - 10;
      pts.add(Offset(x, y));
    }

    if (pts.length == 1) {
      pts.add(Offset(size.width - 10, pts.first.dy));
      pts[0] = Offset(10, pts.first.dy);
    }

    final linePath = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (int i = 0; i < pts.length - 1; i++) {
      final midX = (pts[i].dx + pts[i + 1].dx) / 2;
      linePath.cubicTo(
        midX,
        pts[i].dy,
        midX,
        pts[i + 1].dy,
        pts[i + 1].dx,
        pts[i + 1].dy,
      );
    }

    final areaPath = Path.from(linePath)
      ..lineTo(pts.last.dx, size.height)
      ..lineTo(pts.first.dx, size.height)
      ..close();

    canvas.drawPath(
      areaPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x61A889F5), Color(0x05A8C5FF)],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );

    canvas.drawPath(
      linePath,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFF19CE8), Color(0xFF9A88F0), Color(0xFF7899F0)],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
        ..strokeWidth = 3.0
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );

    for (int i = 0; i < pts.length; i++) {
      final isLast = i == pts.length - 1;
      canvas.drawCircle(
        pts[i],
        isLast ? 5.5 : 4.2,
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(
        pts[i],
        isLast ? 5.5 : 4.2,
        Paint()
          ..color = isLast ? const Color(0xFF7899F0) : const Color(0xFF9A88F0)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AuroraTrendPainter oldDelegate) =>
      oldDelegate.scores != scores;
}

class _AuroraHistoryItem extends StatelessWidget {
  const _AuroraHistoryItem({
    required this.result,
    required this.deltaLabel,
    required this.onTap,
  });

  final AnalysisResult result;
  final String deltaLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = AppTheme.isDark(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: dark
              ? AppColors.darkSurface.withValues(alpha: 0.88)
              : Colors.white.withValues(alpha: 0.86),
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
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                width: 50,
                height: 50,
                child: _buildThumb(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Skor ${result.score}/100 · ${result.skinType}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary(context),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3EBFF),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          deltaLabel,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF7454D6),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    result.date,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    result.insight,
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
          ],
        ),
      ),
    );
  }

  Widget _buildThumb() {
    final url = result.imageUrl;
    if (url != null && url.isNotEmpty) {
      if (url.startsWith('data:image')) {
        try {
          return Image.memory(
            base64Decode(url.split(',').last),
            fit: BoxFit.cover,
          );
        } catch (_) {}
      } else {
        return Image.network(
          url,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _placeholder(),
        );
      }
    }
    return _placeholder();
  }

  Widget _placeholder() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFA1C5FF), Color(0xFFE3C9F8)],
        ),
      ),
      child: const Icon(
        Icons.face_retouching_natural_rounded,
        color: Colors.white,
        size: 24,
      ),
    );
  }
}
