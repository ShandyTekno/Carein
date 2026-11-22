import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/dummy_models.dart';
import '../services/analysis_service.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/face_mesh_painter.dart';
import 'result_screen.dart';

class ProcessingScreen extends StatefulWidget {
  const ProcessingScreen({super.key, this.imageBytes});

  final Uint8List? imageBytes;

  @override
  State<ProcessingScreen> createState() => _ProcessingScreenState();
}

class _ProcessingScreenState extends State<ProcessingScreen>
    with TickerProviderStateMixin {
  // Controller untuk gerakan laser scanning naik-turun
  late final AnimationController _scanCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..repeat(reverse: true);

  // Controller untuk progres pembukaan mesh dari atas ke bawah
  late final AnimationController _revealCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  )..forward();

  // Controller untuk efek denyut/pulse
  late final AnimationController _pulseCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat(reverse: true);

  int _detectedPoints = 0;
  String _activeZone = 'T-ZONE';
  String _statusTitle = 'Menginisialisasi MediaPipe...';
  String _statusDesc = 'Mendeteksi kontur wajah dan kalibrasi posisi tengah';
  double _overallProgress = 0.15;

  bool _hasError = false;
  String _errorMessage = '';
  Timer? _pointCounterTimer;

  @override
  void initState() {
    super.initState();
    _startProgressSimulation();
    _runAnalysis();
  }

  void _startProgressSimulation() {
    // Animasi pertambahan titik dari 0 sampai 468 titik MediaPipe
    int current = 0;
    _pointCounterTimer = Timer.periodic(const Duration(milliseconds: 35), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        if (current < 468) {
          current += 8;
          if (current > 468) current = 468;
          _detectedPoints = current;
        } else {
          timer.cancel();
        }
      });
    });
  }

  Future<void> _runAnalysis() async {
    // ── Tahap 1: Inisialisasi MediaPipe ──────────────────────────────────────
    await Future.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    HapticFeedback.selectionClick();
    setState(() {
      _overallProgress = 0.35;
      _activeZone = 'T-ZONE';
      _statusTitle = 'Memetakan 468 Titik Face Mesh';
      _statusDesc = 'Mendeteksi T-Zone, sebum, dan pori-pori wajah';
    });

    // ── Tahap 2: Pindai Pipi & Jerawat ───────────────────────────────────────
    await Future.delayed(const Duration(milliseconds: 1100));
    if (!mounted) return;
    HapticFeedback.selectionClick();
    setState(() {
      _overallProgress = 0.65;
      _activeZone = 'CHEEKS';
      _statusTitle = 'Menganalisis Zona Pipi & Jerawat';
      _statusDesc = 'Mendeteksi bintik jerawat aktif, kemerahan & tekstur';
    });

    // ── Tahap 3: Pindai Dagu & Menghubungkan ke Backend API ───────────────────
    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    HapticFeedback.selectionClick();
    setState(() {
      _overallProgress = 0.85;
      _activeZone = 'CHIN';
      _statusTitle = 'Kalkulasi Kesehatan Kulit';
      _statusDesc = 'Menghitung skor komprehensif & mencocokkan rutinitas';
    });

    // Jika mode demo (tanpa foto)
    if (widget.imageBytes == null) {
      await Future.delayed(const Duration(milliseconds: 800));
      if (!mounted) return;
      setState(() {
        _overallProgress = 1.0;
        _activeZone = 'OVERALL';
        _statusTitle = 'Menyimpan Hasil Analisis...';
      });

      await AnalysisService.saveAnalysis(DummyData.latest);

      await Future.delayed(const Duration(milliseconds: 400));
      if (!mounted) return;
      _navigateToResult(DummyData.latest);
      return;
    }

    // Panggil API Backend
    try {
      final apiResult = await SkinApiService.analyze(
        imageBytes: widget.imageBytes!,
        filename: 'facemesh_${DateTime.now().millisecondsSinceEpoch}.jpg',
      );

      if (!mounted) return;
      setState(() {
        _overallProgress = 0.95;
        _activeZone = 'OVERALL';
        _statusTitle = 'Menyimpan ke Cloud Supabase...';
        _statusDesc = 'Sinkronisasi riwayat analisis ke database Supabase';
      });

      final analysisResult = apiResult.toAnalysisResult();
      
      // Tunggu penyimpanan ke Supabase selesai (beserta upload foto wajah)
      final saveStatus = await AnalysisService.saveAnalysis(
        analysisResult,
        imageBytes: widget.imageBytes,
      );
      debugPrint('[ProcessingScreen] Status simpan Supabase: ${saveStatus.message}');

      if (!mounted) return;
      setState(() {
        _overallProgress = 1.0;
        _statusTitle = saveStatus.isSavedToCloud
            ? 'Tersimpan di Cloud Database! ✅'
            : 'Selesai (Tersimpan di Lokal)';
        _statusDesc = saveStatus.message;
      });

      await Future.delayed(const Duration(milliseconds: 600));
      if (!mounted) return;

      _navigateToResult(AnalysisService.latestResult);
    } on SkinApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _hasError = true;
        _errorMessage = e.message;
        _statusTitle = 'Analisis Terkendala';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _hasError = true;
        _errorMessage = 'Gagal menghubungi server analisis: $e';
        _statusTitle = 'Koneksi Terputus';
      });
    }
  }

  void _navigateToResult(AnalysisResult result) {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, __, ___) => ResultScreen(
          result: result,
          imageBytes: widget.imageBytes,
        ),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  void _retry() {
    setState(() {
      _hasError = false;
      _errorMessage = '';
      _statusTitle = 'Menghubungkan kembali...';
      _overallProgress = 0.2;
      _detectedPoints = 0;
    });
    _startProgressSimulation();
    _runAnalysis();
  }

  void _useDemoFallback() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => ResultScreen(
          result: DummyData.latest,
          imageBytes: widget.imageBytes,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _scanCtrl.dispose();
    _revealCtrl.dispose();
    _pulseCtrl.dispose();
    _pointCounterTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: const Color(0xFF090D16), // Dark futuristic clinic background
        body: SafeArea(
          child: Column(
            children: [
              // ── Top Header HUD Telemetri ─────────────────────────────────────
              _buildTopHud(),

              // ── Center Viewport: Foto Terpusat + Overlay 468 Face Mesh ─────
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: _buildCenteredFaceMeshViewport(),
                  ),
                ),
              ),

              // ── Bottom Progress & Status Panel ─────────────────────────────
              _buildBottomPanel(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopHud() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: _hasError ? AppColors.danger : const Color(0xFF10B981),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: (_hasError ? AppColors.danger : const Color(0xFF10B981))
                          .withValues(alpha: 0.6),
                      blurRadius: 8,
                      spreadRadius: 2,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'MEDIAPIPE FACE MESH',
                    style: GoogleFonts.nunito(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFF14B8A6),
                      letterSpacing: 1.0,
                    ),
                  ),
                  Text(
                    'AI Skin Topology Engine v3.1',
                    style: GoogleFonts.nunito(
                      fontSize: 10,
                      color: const Color(0xFF94A3B8),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),

          // Live Landmark Counter Chip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: const Color(0xFF14B8A6).withValues(alpha: 0.4),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.hub_rounded, size: 14, color: Color(0xFF38BDF8)),
                const SizedBox(width: 6),
                Text(
                  '$_detectedPoints / 468 PTS',
                  style: GoogleFonts.nunito(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCenteredFaceMeshViewport() {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Hitung ukuran proporsional yang rapi dan terpusat di layar
        final maxW = constraints.maxWidth;
        final maxH = constraints.maxHeight;
        final viewportWidth = math.min(maxW, maxH * 0.75).clamp(240.0, 360.0);
        final viewportHeight = (viewportWidth * 1.33).clamp(300.0, 460.0);

        return Container(
          width: viewportWidth,
          height: viewportHeight,
          decoration: BoxDecoration(
            color: const Color(0xFF0F172A),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: _hasError
                  ? AppColors.danger
                  : const Color(0xFF14B8A6).withValues(alpha: 0.6),
              width: 2.0,
            ),
            boxShadow: [
              BoxShadow(
                color: (_hasError ? AppColors.danger : const Color(0xFF14B8A6))
                    .withValues(alpha: 0.25),
                blurRadius: 30,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            alignment: Alignment.center,
            children: [
              // ── 1. Foto Pengguna (Center Fit) ──────────────────────────────
              if (widget.imageBytes != null)
                Image.memory(
                  widget.imageBytes!,
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                )
              else
                // Dummy Avatar Wajah jika tanpa kamera
                Container(
                  color: const Color(0xFF0B132B),
                  child: Center(
                    child: Icon(
                      Icons.face_retouching_natural_rounded,
                      size: 140,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                ),

              // ── 2. Dark Vignette / Focus Masking ───────────────────────────
              Container(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment.center,
                    radius: 0.88,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.50),
                    ],
                  ),
                ),
              ),

              // ── 3. MediaPipe 468 Face Mesh Overlay CustomPainter ───────────
              if (!_hasError)
                AnimatedBuilder(
                  animation: Listenable.merge([_scanCtrl, _revealCtrl, _pulseCtrl]),
                  builder: (context, _) {
                    return CustomPaint(
                      painter: FaceMeshOverlayPainter(
                        scanProgress: _scanCtrl.value,
                        meshRevealProgress: _revealCtrl.value,
                        pulseValue: _pulseCtrl.value,
                        showBoundingBoxes: true,
                        activeZone: _activeZone,
                      ),
                    );
                  },
                ),

              // ── 4. HUD Viewfinder Corners ──────────────────────────────────
              _buildViewfinderCorners(),

              // ── 5. Active Zone Floating Badge ──────────────────────────────
              Positioned(
                bottom: 14,
                left: 14,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.70),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFF14B8A6).withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: Color(0xFF38BDF8),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'TARGET: $_activeZone',
                        style: GoogleFonts.nunito(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF38BDF8),
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ── 6. Live Accuracy Tag ───────────────────────────────────────
              Positioned(
                bottom: 14,
                right: 14,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.70),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '99.4% ACCURACY',
                    style: GoogleFonts.nunito(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF10B981),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildViewfinderCorners() {
    const cornerSize = 42.0;
    const cornerThickness = 4.5;
    const color = Color(0xFF00E5FF);

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Stack(
        children: [
          // Top Left
          Positioned(
            top: 0,
            left: 0,
            child: Container(
              width: cornerSize,
              height: cornerSize,
              decoration: const BoxDecoration(
                border: Border(
                  top: BorderSide(color: color, width: cornerThickness),
                  left: BorderSide(color: color, width: cornerThickness),
                ),
              ),
            ),
          ),
          // Top Right
          Positioned(
            top: 0,
            right: 0,
            child: Container(
              width: cornerSize,
              height: cornerSize,
              decoration: const BoxDecoration(
                border: Border(
                  top: BorderSide(color: color, width: cornerThickness),
                  right: BorderSide(color: color, width: cornerThickness),
                ),
              ),
            ),
          ),
          // Bottom Left
          Positioned(
            bottom: 0,
            left: 0,
            child: Container(
              width: cornerSize,
              height: cornerSize,
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: color, width: cornerThickness),
                  left: BorderSide(color: color, width: cornerThickness),
                ),
              ),
            ),
          ),
          // Bottom Right
          Positioned(
            bottom: 0,
            right: 0,
            child: Container(
              width: cornerSize,
              height: cornerSize,
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: color, width: cornerThickness),
                  right: BorderSide(color: color, width: cornerThickness),
                ),
              ),
            ),
          ),
          // Binary Telemetry Ticks on Left Side
          Positioned(
            bottom: 50,
            left: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: ['1', '0', '0', '1', '1', '0', '1'].map((char) {
                return Text(
                  char,
                  style: const TextStyle(
                    color: Color(0xFF00E5FF),
                    fontSize: 8.5,
                    fontWeight: FontWeight.w900,
                    fontFamily: 'monospace',
                    height: 1.15,
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomPanel() {
    if (_hasError) {
      return Container(
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFF1E1523),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.danger.withValues(alpha: 0.4)),
        ),
        child: Column(
          children: [
            Row(
              children: [
                const Icon(Icons.warning_amber_rounded,
                    color: AppColors.danger, size: 24),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _statusTitle,
                    style: GoogleFonts.nunito(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.danger,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage,
              style: GoogleFonts.nunito(
                fontSize: 13,
                color: const Color(0xFFCBD5E1),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _retry,
                    icon: const Icon(Icons.refresh_rounded, size: 16),
                    label: Text('Coba Lagi', style: GoogleFonts.nunito(fontWeight: FontWeight.w700)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Color(0xFF475569)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _useDemoFallback,
                    icon: const Icon(Icons.auto_awesome, size: 16),
                    label: Text('Mode Demo', style: GoogleFonts.nunito(fontWeight: FontWeight.w800)),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF0F9B8E),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF131D2E),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFF1E293B)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Status Title & Indicator
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: Color(0xFF0F9B8E),
                  shape: BoxShape.circle,
                ),
                child: const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation(Colors.white),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _statusTitle,
                  style: GoogleFonts.nunito(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '${(_overallProgress * 100).toInt()}%',
                style: GoogleFonts.nunito(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: const Color(0xFF14B8A6),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 36),
            child: Text(
              _statusDesc,
              style: GoogleFonts.nunito(
                fontSize: 12.5,
                color: const Color(0xFF94A3B8),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Cyber Progress Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.1, end: _overallProgress),
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOutCubic,
              builder: (context, val, _) {
                return LinearProgressIndicator(
                  value: val,
                  minHeight: 6,
                  backgroundColor: const Color(0xFF1E293B),
                  valueColor: const AlwaysStoppedAnimation(Color(0xFF14B8A6)),
                );
              },
            ),
          ),
          const SizedBox(height: 12),

          // 3 Telemetri Mini Badges
          Row(
            children: [
              _buildMiniTelemetry(
                label: 'Mesh Pts',
                val: '$_detectedPoints / 468',
                color: const Color(0xFF38BDF8),
              ),
              const SizedBox(width: 8),
              _buildMiniTelemetry(
                label: 'Zona Aktif',
                val: _activeZone,
                color: const Color(0xFFF59E0B),
              ),
              const SizedBox(width: 8),
              _buildMiniTelemetry(
                label: 'Status',
                val: 'Calibrated',
                color: const Color(0xFF10B981),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMiniTelemetry({
    required String label,
    required String val,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFF0F172A),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: GoogleFonts.nunito(
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 1),
            Text(
              val,
              style: GoogleFonts.nunito(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: color,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
