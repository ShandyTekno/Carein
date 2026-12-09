import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/dummy_models.dart';
import '../services/analysis_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_button.dart';
import '../widgets/metric_tile.dart';
import '../widgets/score_card.dart';
import 'recommendation_screen.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({
    super.key,
    required this.result,
    this.imageBytes,
    this.fromHistory = false,
  });

  final AnalysisResult result;
  final Uint8List? imageBytes;
  final bool fromHistory;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: Text(
          'Hasil Analisis',
          style: GoogleFonts.nunito(fontWeight: FontWeight.w800),
        ),
        centerTitle: true,
        leading: GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: Container(
            margin: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: const Icon(Icons.arrow_back_rounded,
                size: 20, color: AppColors.navy),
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
            _buildCloudSyncBanner(context),
            const SizedBox(height: 14),
            _photo(),
            const SizedBox(height: 18),
            _scoreSection(),
            const SizedBox(height: 18),
            // Metrics card
            Container(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
              decoration: AppTheme.card(radius: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: AppColors.softPrimary,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.bar_chart_rounded,
                            size: 18, color: AppColors.primary),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Rincian Kondisi Kulit',
                        style: GoogleFonts.nunito(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navy,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.bg,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${result.metrics.length} Parameter',
                          style: GoogleFonts.nunito(
                            fontSize: 11.5,
                            color: AppColors.grey,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  for (final m in result.metrics) MetricTile(metric: m),
                ],
              ),
            ),
            const SizedBox(height: 18),
            _insight(),
            const SizedBox(height: 24),
            AppButton(
              label: 'Lihat Rekomendasi Skincare',
              icon: Icons.spa_outlined,
              useGradient: true,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => RecommendationScreen(analysisResult: result),
                ),
              ),
            ),
          ],
        ),
          ),
        ),
      ),
    );
  }

  Widget _photo() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: SizedBox(
        height: 250,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (imageBytes != null)
              Image.memory(imageBytes!, fit: BoxFit.cover)
            else if (result.imageUrl != null && result.imageUrl!.isNotEmpty)
              _buildImageFromUrl(result.imageUrl!)
            else
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFFCCFBF1), Color(0xFFFFF5F0)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Icon(
                  Icons.face_retouching_natural_rounded,
                  size: 100,
                  color: AppColors.primary.withValues(alpha: 0.5),
                ),
              ),
            // Gradient overlay
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 60,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.35),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ),
            // Date badge
            Positioned(
              left: 14,
              top: 14,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.calendar_today_rounded,
                        size: 12, color: AppColors.primary),
                    const SizedBox(width: 6),
                    Text(
                      result.date,
                      style: GoogleFonts.nunito(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Verified badge
            Positioned(
              right: 14,
              top: 14,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.navy.withValues(alpha: 0.80),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.verified_rounded,
                        size: 13, color: Color(0xFF38BDF8)),
                    const SizedBox(width: 5),
                    Text(
                      'Terverifikasi',
                      style: GoogleFonts.nunito(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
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
  }

  Widget _buildImageFromUrl(String url) {
    if (url.startsWith('data:image')) {
      try {
        final commaIdx = url.indexOf(',');
        if (commaIdx != -1) {
          final b64 = url.substring(commaIdx + 1);
          final bytes = base64Decode(b64);
          return Image.memory(bytes, fit: BoxFit.cover);
        }
      } catch (_) {}
    }
    return Image.network(
      url,
      fit: BoxFit.cover,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFFCCFBF1), Color(0xFFFFF5F0)],
            ),
          ),
          child: const Center(
            child: SizedBox(
              width: 30,
              height: 30,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: AppColors.primary,
              ),
            ),
          ),
        );
      },
      errorBuilder: (_, __, ___) => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFCCFBF1), Color(0xFFFFF5F0)],
          ),
        ),
        child: Icon(
          Icons.face_retouching_natural_rounded,
          size: 100,
          color: AppColors.primary.withValues(alpha: 0.5),
        ),
      ),
    );
  }

  Widget _scoreSection() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: AppTheme.card(radius: 20),
      child: Row(
        children: [
          ScoreRing(
            score: result.score,
            size: 96,
            strokeWidth: 8.5,
            fontSize: 26,
            showOutOf100: true,
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Skor Kesehatan Kulit',
                  style: GoogleFonts.nunito(
                    fontSize: 12.5,
                    color: AppColors.grey,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '${result.score}',
                      style: GoogleFonts.nunito(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        color: AppColors.navy,
                      ),
                    ),
                    Text(
                      ' / 100',
                      style: GoogleFonts.nunito(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.lightGrey,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 11, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.softPrimary,
                    borderRadius: BorderRadius.circular(20),
                    border:
                        Border.all(color: AppColors.primary.withValues(alpha: 0.20)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.water_drop_outlined,
                          size: 13, color: AppColors.primary),
                      const SizedBox(width: 5),
                      Text(
                        'Tipe: ${result.skinType}',
                        style: GoogleFonts.nunito(
                          fontSize: 12,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _insight() {
    return Container(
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
          color: AppColors.primary.withValues(alpha: 0.14),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.eco_rounded,
                    size: 17, color: AppColors.primary),
              ),
              const SizedBox(width: 10),
              Text(
                'Insight Kulit',
                style: GoogleFonts.nunito(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            result.insight,
            style: GoogleFonts.nunito(
              fontSize: 14,
              color: AppColors.navy,
              height: 1.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCloudSyncBanner(BuildContext context) {
    final status = AnalysisService.lastSaveStatus;
    final isCloud = status?.isSavedToCloud ?? false;

    return GestureDetector(
      onTap: () {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Row(
              children: [
                Icon(
                  isCloud ? Icons.cloud_done_rounded : Icons.cloud_off_rounded,
                  color: isCloud ? AppColors.success : AppColors.amber,
                ),
                const SizedBox(width: 8),
                Text(
                  isCloud ? 'Tersimpan di Cloud' : 'Status Sinkronisasi Supabase',
                  style: GoogleFonts.nunito(fontWeight: FontWeight.w800, fontSize: 16),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    status?.message ?? 'Belum ada status penyimpanan.',
                    style: GoogleFonts.nunito(fontSize: 13.5, fontWeight: FontWeight.w600),
                  ),
                  if (status?.errorDetails != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Text(
                        status!.errorDetails!,
                        style: const TextStyle(
                          fontSize: 12,
                          fontFamily: 'monospace',
                          color: Color(0xFF334155),
                        ),
                      ),
                    ),
                  ],
                  if (!isCloud) ...[
                    const SizedBox(height: 14),
                    Text(
                      'Langkah perbaikan Supabase:',
                      style: GoogleFonts.nunito(fontSize: 13, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '1. Buka Supabase Dashboard > SQL Editor.\n'
                      '2. Salin isi file "docs/supabase_schema.sql" dan tekan Run.\n'
                      '3. Pastikan sudah login di aplikasi atau aktifkan Anonymous Sign-in di Auth > Providers.',
                      style: GoogleFonts.nunito(fontSize: 12.5, color: AppColors.grey),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text('Tutup', style: GoogleFonts.nunito(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isCloud
              ? const Color(0xFFF0FDF4)
              : const Color(0xFFFFFBEB),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isCloud
                ? const Color(0xFF86EFAC)
                : const Color(0xFFFCD34D),
          ),
        ),
        child: Row(
          children: [
            Icon(
              isCloud ? Icons.cloud_done_rounded : Icons.info_outline_rounded,
              size: 18,
              color: isCloud ? const Color(0xFF16A34A) : const Color(0xFFD97706),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                isCloud
                    ? 'Tersimpan di Supabase Cloud Database'
                    : 'Tersimpan di Lokal (Tap untuk info sinkronisasi Supabase)',
                style: GoogleFonts.nunito(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: isCloud ? const Color(0xFF15803D) : const Color(0xFFB45309),
                ),
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 16,
              color: isCloud ? const Color(0xFF16A34A) : const Color(0xFFD97706),
            ),
          ],
        ),
      ),
    );
  }
}
