import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/analysis_service.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_button.dart';
import '../widgets/face_mesh_painter.dart';
import 'result_screen.dart';

class AnalysisScreen extends StatefulWidget {
  const AnalysisScreen({super.key, this.isActive = true});

  final bool isActive;

  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  CameraController? _cameraController;
  List<CameraDescription> _cameras = [];
  int _selectedCameraIndex = 0;

  bool _isCameraInitializing = false;
  String? _cameraError;

  // State untuk proses scan langsung di tampilan kamera (tanpa pindah halaman)
  bool _isScanning = false;
  Uint8List? _capturedBytes;
  int _detectedPoints = 0;
  double _scanProgressVal = 0.0;
  String _activeZone = 'T-ZONE';
  String _scanTitle = 'Siap Memindai Wajah';
  String _scanSubtitle = 'Posisikan wajah di tengah bingkai, lalu tekan Scan Wajah';
  String? _scanError;
  Timer? _pointTimer;

  // Animasi laser scan naik-turun
  late final AnimationController _scanCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2000),
  )..repeat(reverse: true);

  // Animasi pembukaan jaring 3D mesh dari atas ke bawah
  late final AnimationController _revealCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );

  // Animasi denyut/pulse HUD
  late final AnimationController _pulseCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.isActive) {
      _initCamera();
    }
  }

  @override
  void didUpdateWidget(covariant AnalysisScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      _initCamera();
    } else if (!widget.isActive && oldWidget.isActive) {
      _disposeCamera();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!widget.isActive) return;
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      _disposeCamera();
    } else if (state == AppLifecycleState.resumed) {
      if (!_isScanning) {
        _initCamera();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pointTimer?.cancel();
    _disposeCamera();
    _scanCtrl.dispose();
    _revealCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  Future<void> _initCamera({int? cameraIndex}) async {
    if (_isCameraInitializing) return;
    setState(() {
      _isCameraInitializing = true;
      _cameraError = null;
    });

    try {
      if (_cameras.isEmpty) {
        _cameras = await availableCameras();
      }
      if (_cameras.isEmpty) {
        if (!mounted) return;
        setState(() {
          _cameraError = 'Kamera tidak ditemukan pada perangkat ini.';
          _isCameraInitializing = false;
        });
        return;
      }

      if (cameraIndex != null) {
        _selectedCameraIndex = cameraIndex % _cameras.length;
      } else {
        // Default otomatis ke kamera depan (selfie) agar langsung menghadap wajah
        final frontIdx = _cameras.indexWhere(
          (c) => c.lensDirection == CameraLensDirection.front,
        );
        _selectedCameraIndex = frontIdx != -1 ? frontIdx : 0;
      }

      await _cameraController?.dispose();
      final controller = CameraController(
        _cameras[_selectedCameraIndex],
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      _cameraController = controller;

      await controller.initialize();
      if (!mounted) return;
      setState(() {
        _isCameraInitializing = false;
        _cameraError = null;
      });
    } on CameraException catch (e) {
      if (!mounted) return;
      String msg = 'Gagal mengakses kamera (${e.code}).';
      if (e.code == 'CameraAccessDenied' || e.code == 'CameraAccessDeniedWithoutPrompt') {
        msg = 'Izin kamera ditolak. Mohon izinkan akses kamera pada pengaturan aplikasi.';
      }
      setState(() {
        _cameraError = msg;
        _isCameraInitializing = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _cameraError = 'Tidak dapat membuka kamera: $e';
        _isCameraInitializing = false;
      });
    }
  }

  Future<void> _disposeCamera() async {
    final ctrl = _cameraController;
    _cameraController = null;
    if (ctrl != null) {
      try {
        await ctrl.dispose();
      } catch (_) {}
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2 || _isScanning || _isCameraInitializing) return;
    HapticFeedback.selectionClick();
    await _initCamera(cameraIndex: _selectedCameraIndex + 1);
  }

  bool get _isFrontCamera {
    if (_cameras.isEmpty || _selectedCameraIndex >= _cameras.length) return true;
    return _cameras[_selectedCameraIndex].lensDirection == CameraLensDirection.front;
  }

  /// Menjalankan scan & analisis wajah LANGSUNG di tampilan kamera (tanpa pindah halaman)
  Future<void> _startInPlaceScan() async {
    final ctrl = _cameraController;
    if (ctrl == null || !ctrl.value.isInitialized || _isScanning) return;

    HapticFeedback.heavyImpact();

    setState(() {
      _isScanning = true;
      _scanError = null;
      _detectedPoints = 0;
      _scanProgressVal = 0.12;
      _activeZone = 'T-ZONE';
      _scanTitle = 'Mengambil Frame Wajah...';
      _scanSubtitle = 'Mengunci kontur wajah untuk pemetaan 468 titik';
    });

    try {
      // 1. Ambil frame langsung dari live camera
      final xFile = await ctrl.takePicture();
      final bytes = await xFile.readAsBytes();
      if (!mounted) return;

      setState(() {
        _capturedBytes = bytes;
        _scanProgressVal = 0.25;
        _scanTitle = 'Memetakan 468 Titik Face Mesh';
        _scanSubtitle = 'Mendeteksi T-Zone, kadar minyak & pori-pori';
      });

      // Mulai animasi jaring 3D mesh & counter 468 titik
      _revealCtrl.reset();
      _revealCtrl.forward();
      _startPointCounter();

      // Mulai pemanggilan analisis AI secara paralel dengan animasi pemindaian
      final analysisFuture = SkinApiService.analyze(
        imageBytes: bytes,
        filename: 'carein_scan_${DateTime.now().millisecondsSinceEpoch}.jpg',
      );

      // Tahap visual 1: T-Zone
      await Future.delayed(const Duration(milliseconds: 900));
      if (!mounted || !_isScanning) return;
      HapticFeedback.selectionClick();
      setState(() {
        _scanProgressVal = 0.55;
        _activeZone = 'CHEEKS';
        _scanTitle = 'Menganalisis Pipi & Jerawat';
        _scanSubtitle = 'Mendeteksi jerawat aktif, flek & kemerahan';
      });

      // Tahap visual 2: Dagu & Tekstur
      await Future.delayed(const Duration(milliseconds: 900));
      if (!mounted || !_isScanning) return;
      HapticFeedback.selectionClick();
      setState(() {
        _scanProgressVal = 0.80;
        _activeZone = 'CHIN';
        _scanTitle = 'Kalkulasi Skor Kesehatan Kulit';
        _scanSubtitle = 'Mencocokkan kondisi wajah & rekomendasi skincare';
      });

      // Tunggu hasil analisis selesai
      final apiResult = await analysisFuture;
      if (!mounted || !_isScanning) return;

      setState(() {
        _scanProgressVal = 0.92;
        _activeZone = 'OVERALL';
        _scanTitle = 'Menyimpan Foto ke Riwayat...';
        _scanSubtitle = 'Otomatis menyimpan foto wajah & hasil analisis';
      });

      // Simpan hasil & foto wajah secara otomatis ke Riwayat Analisis (Cloud & Lokal)
      final analysisResult = apiResult.toAnalysisResult();
      final saveStatus = await AnalysisService.saveAnalysis(
        analysisResult,
        imageBytes: bytes,
      );
      debugPrint('[AnalysisScreen] Status simpan riwayat: ${saveStatus.message}');

      if (!mounted || !_isScanning) return;
      HapticFeedback.mediumImpact();
      setState(() {
        _scanProgressVal = 1.0;
        _detectedPoints = 468;
        _scanTitle = 'Analisis Selesai! ✅';
        _scanSubtitle = 'Foto wajah tersimpan di riwayat analisis';
      });

      await Future.delayed(const Duration(milliseconds: 550));
      if (!mounted) return;

      final finalResult = AnalysisService.latestResult;

      // Reset state pemindaian agar saat kembali dari halaman hasil, kamera langsung siap lagi
      _pointTimer?.cancel();
      setState(() {
        _isScanning = false;
        _capturedBytes = null;
        _scanProgressVal = 0.0;
        _detectedPoints = 0;
        _scanTitle = 'Siap Memindai Wajah';
        _scanSubtitle = 'Posisikan wajah di tengah bingkai, lalu tekan Scan Wajah';
      });

      // Tampilkan halaman Hasil Analisis
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ResultScreen(
            result: finalResult,
            imageBytes: bytes,
          ),
        ),
      );
    } catch (e) {
      _pointTimer?.cancel();
      if (!mounted) return;
      setState(() {
        _isScanning = false;
        _capturedBytes = null;
        _scanError = 'Gagal menganalisis wajah: $e';
      });
    }
  }

  void _startPointCounter() {
    _pointTimer?.cancel();
    int current = 0;
    _pointTimer = Timer.periodic(const Duration(milliseconds: 30), (timer) {
      if (!mounted || !_isScanning) {
        timer.cancel();
        return;
      }
      setState(() {
        current = (current + 12).clamp(0, 468);
        _detectedPoints = current;
        if (current >= 468) timer.cancel();
      });
    });
  }

  void _cancelScan() {
    _pointTimer?.cancel();
    setState(() {
      _isScanning = false;
      _capturedBytes = null;
      _scanProgressVal = 0.0;
      _detectedPoints = 0;
      _scanError = null;
      _scanTitle = 'Siap Memindai Wajah';
      _scanSubtitle = 'Posisikan wajah di tengah bingkai, lalu tekan Scan Wajah';
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final viewportHeight = (screenHeight * 0.56).clamp(360.0, 520.0);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header Title ──────────────────────────────────────────────────
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pindai Wajah AI',
                        style: GoogleFonts.nunito(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: AppTheme.textPrimary(context),
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Live Camera • MediaPipe 468 Titik',
                        style: GoogleFonts.nunito(
                          fontSize: 13,
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                // Live Landmark Counter / Camera Badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00E5FF).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFF00E5FF).withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.hub_rounded, size: 14, color: Color(0xFF0EA5E9)),
                      const SizedBox(width: 5),
                      Text(
                        _isScanning ? '$_detectedPoints / 468 PTS' : '468 PTS',
                        style: GoogleFonts.nunito(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF0EA5E9),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ── Live Embedded Camera & In-Place 3D Face Mesh Scanner ──────────
            _buildLiveCameraViewport(viewportHeight),
            const SizedBox(height: 16),

            // ── Error Banner (jika gagal) ─────────────────────────────────────
            if (_scanError != null) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.softRose,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline_rounded, color: AppColors.danger, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _scanError!,
                        style: GoogleFonts.nunito(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.danger,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],

            // ── Status & Progress Bar saat sedang scanning ────────────────────
            if (_isScanning) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color(0xFF00E5FF).withValues(alpha: 0.55),
                    width: 1.5,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Color(0xFF00E5FF),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _scanTitle,
                            style: GoogleFonts.nunito(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        Text(
                          '${(_scanProgressVal * 100).round()}%',
                          style: GoogleFonts.nunito(
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            color: const Color(0xFF00E5FF),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _scanSubtitle,
                      style: GoogleFonts.nunito(
                        fontSize: 12,
                        color: const Color(0xFF94A3B8),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: _scanProgressVal,
                        minHeight: 7,
                        backgroundColor: Colors.white.withValues(alpha: 0.12),
                        valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF00E5FF)),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _cancelScan,
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        ),
                        child: Text(
                          'Batalkan Scan',
                          style: GoogleFonts.nunito(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.danger,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              // ── Tombol Utama: SCAN WAJAH ────────────────────────────────────
              AppButton(
                label: 'Scan Wajah Sekarang',
                icon: Icons.face_retouching_natural_rounded,
                useGradient: true,
                onPressed: (_cameraController != null &&
                        _cameraController!.value.isInitialized)
                    ? _startInPlaceScan
                    : () => _initCamera(),
              ),
              const SizedBox(height: 12),
              Center(
                child: Text(
                  'Pastikan pencahayaan cukup terang dan wajah menghadap lurus ke kamera',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.nunito(
                    fontSize: 12,
                    color: AppColors.grey,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildLiveCameraViewport(double height) {
    final isReady =
        _cameraController != null && _cameraController!.value.isInitialized;

    return Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFF090D16),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: const Color(0xFF00E5FF).withValues(alpha: _isScanning ? 0.9 : 0.5),
          width: 2.0,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00E5FF).withValues(alpha: _isScanning ? 0.30 : 0.16),
            blurRadius: 26,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // ── 1. Layer Kamera Live / Frozen Captured Frame ───────────────────
          if (_capturedBytes != null)
            Image.memory(
              _capturedBytes!,
              fit: BoxFit.cover,
              alignment: Alignment.center,
            )
          else if (isReady)
            _buildCameraPreviewFill(_cameraController!)
          else if (_cameraError != null)
            _buildCameraErrorState()
          else
            _buildCameraLoadingState(),

          // ── 2. Subtle Vignette Overlay agar jaring putih lebih tajam ───────
          IgnorePointer(
            child: Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.center,
                  radius: 0.90,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: _isScanning ? 0.42 : 0.25),
                  ],
                ),
              ),
            ),
          ),

          // ── 3. Overlay Jaring Topologi 3D Putih + Sudut Cyber Cyan ─────────
          if (_isScanning)
            AnimatedBuilder(
              animation: Listenable.merge([_scanCtrl, _revealCtrl, _pulseCtrl]),
              builder: (context, _) {
                return CustomPaint(
                  painter: FaceMeshOverlayPainter(
                    scanProgress: _scanCtrl.value,
                    meshRevealProgress: _revealCtrl.value.clamp(0.25, 1.0),
                    pulseValue: _pulseCtrl.value,
                    showBoundingBoxes: false,
                    showCornerBrackets: true,
                    activeZone: _activeZone,
                  ),
                );
              },
            )
          else if (isReady) ...[
            // Live Preview Mode: Sudut Cyber Cyan + Panduan Jaring Tipis
            const _CyberScannerCorners(),
            IgnorePointer(
              child: AnimatedBuilder(
                animation: _pulseCtrl,
                builder: (context, _) {
                  return Opacity(
                    opacity: 0.28 + (_pulseCtrl.value * 0.12),
                    child: CustomPaint(
                      painter: FaceMeshOverlayPainter(
                        scanProgress: _pulseCtrl.value,
                        meshRevealProgress: 1.0,
                        pulseValue: _pulseCtrl.value,
                        showBoundingBoxes: false,
                        showCornerBrackets: false,
                        activeZone: 'OVERALL',
                      ),
                    ),
                  );
                },
              ),
            ),
          ],

          // ── 4. Top HUD Bar: Status & Tombol Ganti Kamera Depan/Belakang ────
          Positioned(
            top: 14,
            left: 14,
            right: 14,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.68),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: const Color(0xFF00E5FF).withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: _isScanning
                              ? const Color(0xFF00E5FF)
                              : const Color(0xFF10B981),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _isScanning
                            ? 'MEMINDAI • $_activeZone'
                            : (_isFrontCamera ? 'KAMERA DEPAN' : 'KAMERA BELAKANG'),
                        style: GoogleFonts.nunito(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),

                // Tombol Ganti Kamera Depan / Belakang
                if (!_isScanning && _cameras.length >= 2)
                  GestureDetector(
                    onTap: _switchCamera,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.68),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.cameraswitch_rounded,
                              size: 16, color: Color(0xFF00E5FF)),
                          const SizedBox(width: 5),
                          Text(
                            'Balik',
                            style: GoogleFonts.nunito(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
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

          // ── 5. Bottom Hint di dalam viewport kamera ────────────────────────
          if (isReady && !_isScanning)
            Positioned(
              bottom: 16,
              left: 24,
              right: 24,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: const Color(0xFF00E5FF).withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    'Posisikan wajah di tengah jaring, lalu tekan Scan Wajah',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.nunito(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Menampilkan CameraPreview secara proporsional penuh tanpa distorsi (cover)
  Widget _buildCameraPreviewFill(CameraController controller) {
    final previewSize = controller.value.previewSize;
    if (previewSize == null) {
      return CameraPreview(controller);
    }
    // Di Web (webcam Chrome/Edge), previewSize sudah sesuai orientasi landscape.
    // Di Android/iOS portrait, previewSize sensor landscape sehingga width & height dibalik.
    final previewWidth = kIsWeb ? previewSize.width : previewSize.height;
    final previewHeight = kIsWeb ? previewSize.height : previewSize.width;
    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: previewWidth,
          height: previewHeight,
          child: CameraPreview(controller),
        ),
      ),
    );
  }

  Widget _buildCameraLoadingState() {
    return Container(
      color: const Color(0xFF090D16),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: Color(0xFF00E5FF)),
            const SizedBox(height: 14),
            Text(
              'Menghidupkan kamera...',
              style: GoogleFonts.nunito(
                color: Colors.white,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCameraErrorState() {
    return Container(
      color: const Color(0xFF090D16),
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.danger.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.videocam_off_rounded,
                  size: 36, color: AppColors.danger),
            ),
            const SizedBox(height: 14),
            Text(
              _cameraError ?? 'Kamera tidak tersedia',
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => _initCamera(),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text('Izinkan & Coba Lagi',
                  style: GoogleFonts.nunito(fontWeight: FontWeight.w800)),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF00E5FF),
                foregroundColor: const Color(0xFF090D16),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Sudut bingkai bracket cyan (#00E5FF) tebal dan telemetri digital vertikal
/// persis seperti pada gambar referensi pengguna.
class _CyberScannerCorners extends StatelessWidget {
  const _CyberScannerCorners();

  @override
  Widget build(BuildContext context) {
    const cornerSize = 42.0;
    const thickness = 4.5;
    const cyanColor = Color(0xFF00E5FF);

    return IgnorePointer(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Stack(
          children: [
            // Top Left (┌)
            Positioned(
              top: 0,
              left: 0,
              child: Container(
                width: cornerSize,
                height: cornerSize,
                decoration: const BoxDecoration(
                  border: Border(
                    top: BorderSide(color: cyanColor, width: thickness),
                    left: BorderSide(color: cyanColor, width: thickness),
                  ),
                ),
              ),
            ),
            // Top Right (┐)
            Positioned(
              top: 0,
              right: 0,
              child: Container(
                width: cornerSize,
                height: cornerSize,
                decoration: const BoxDecoration(
                  border: Border(
                    top: BorderSide(color: cyanColor, width: thickness),
                    right: BorderSide(color: cyanColor, width: thickness),
                  ),
                ),
              ),
            ),
            // Bottom Left (└)
            Positioned(
              bottom: 0,
              left: 0,
              child: Container(
                width: cornerSize,
                height: cornerSize,
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: cyanColor, width: thickness),
                    left: BorderSide(color: cyanColor, width: thickness),
                  ),
                ),
              ),
            ),
            // Bottom Right (┘)
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                width: cornerSize,
                height: cornerSize,
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: cyanColor, width: thickness),
                    right: BorderSide(color: cyanColor, width: thickness),
                  ),
                ),
              ),
            ),
            // Telemetri Digital Biner Vertikal di sisi kiri
            Positioned(
              bottom: 52,
              left: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: ['1', '0', '0', '1', '1', '0', '1'].map((char) {
                  return Text(
                    char,
                    style: const TextStyle(
                      color: cyanColor,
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
      ),
    );
  }
}
