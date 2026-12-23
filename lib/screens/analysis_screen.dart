import 'dart:async';
import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../services/analysis_service.dart';
import '../services/api_service.dart';
import '../services/app_settings_service.dart';
import '../services/face_mesh_service.dart';
import '../theme/app_theme.dart';
import '../widgets/aurora_widgets.dart';
import '../widgets/face_mesh_painter.dart';
import 'result_screen.dart';

/// Full-bleed Live AI Face Scanner bergaya Aurora Glassmorphism:
/// - Live Camera (HP Android/iOS + Webcam Chrome)
/// - Real-Time 468-Point Google ML Kit Face Mesh tracking
/// - Galeri upload via ImagePicker
/// - Sweeping translucent violet-blue laser curtain + frosted orb shutter
class AnalysisScreen extends StatefulWidget {
  const AnalysisScreen({super.key, this.isActive = true});

  final bool isActive;

  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  static const _screenFlashChannel = MethodChannel('carein/screen_flash');

  CameraController? _cameraController;
  List<CameraDescription> _cameras = [];
  int _selectedCameraIndex = 0;

  bool _isCameraInitializing = false;
  String? _cameraError;

  // Real-time 468-point Google ML Kit Face Mesh tracker
  final FaceMeshTracker _meshTracker = FaceMeshTracker();
  LiveFaceMeshData? _liveMesh;
  bool _isProcessingFrame = false;
  bool _isStreaming = false;
  DateTime _lastFrameTime = DateTime.fromMillisecondsSinceEpoch(0);

  // State pemindaian & flash
  bool _isScanning = false;
  bool _isPickingFromGallery = false;
  bool _showTips = false;
  bool _flashEnabled = AppSettingsService.autoFlashOnScan;
  bool _isScreenFlashActive = false;
  Uint8List? _capturedBytes;
  bool _capturedFromGallery = false;
  String _statusText = 'Posisikan wajah di dalam bingkai';
  String? _scanError;

  // Animasi laser curtain naik-turun
  late final AnimationController _laserCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  )..repeat(reverse: true);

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
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!widget.isActive) return;
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _disposeCamera();
    } else if (state == AppLifecycleState.resumed &&
        !_isScanning &&
        !_isPickingFromGallery) {
      _initCamera();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _restoreScreenBrightness();
    _disposeCamera();
    _meshTracker.dispose();
    _laserCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  Future<void> _setMaxScreenBrightness() async {
    if (kIsWeb) return;
    try {
      await _screenFlashChannel.invokeMethod('setMaxBrightness');
    } catch (_) {}
  }

  Future<void> _restoreScreenBrightness() async {
    if (kIsWeb) return;
    try {
      await _screenFlashChannel.invokeMethod('restoreBrightness');
    } catch (_) {}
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
        final frontIdx = _cameras.indexWhere(
          (c) => c.lensDirection == CameraLensDirection.front,
        );
        _selectedCameraIndex = frontIdx != -1 ? frontIdx : 0;
      }

      await _disposeCamera();

      final ImageFormatGroup formatGroup;
      if (kIsWeb) {
        formatGroup = ImageFormatGroup.jpeg;
      } else if (defaultTargetPlatform == TargetPlatform.android) {
        formatGroup = ImageFormatGroup.nv21;
      } else if (defaultTargetPlatform == TargetPlatform.iOS) {
        formatGroup = ImageFormatGroup.bgra8888;
      } else {
        formatGroup = ImageFormatGroup.jpeg;
      }

      final controller = CameraController(
        _cameras[_selectedCameraIndex],
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: formatGroup,
      );

      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _cameraController = controller;
        _isCameraInitializing = false;
        _cameraError = null;
        _liveMesh = null;
      });

      if (_meshTracker.isSupported && !kIsWeb) {
        await _startLiveMeshStream(controller);
      }
    } on CameraException catch (e) {
      if (!mounted) return;
      setState(() {
        _cameraError = e.code.contains('Denied')
            ? 'Izin kamera ditolak. Izinkan akses kamera di pengaturan.'
            : 'Gagal mengakses kamera (${e.code}).';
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

  Future<void> _startLiveMeshStream(CameraController controller) async {
    if (_isStreaming || !controller.value.isInitialized || _isScanning) return;
    try {
      _isStreaming = true;
      await controller.startImageStream((CameraImage image) async {
        if (_isProcessingFrame || _isScanning || !mounted) return;
        final now = DateTime.now();
        if (now.difference(_lastFrameTime).inMilliseconds < 95) return;
        _lastFrameTime = now;
        _isProcessingFrame = true;

        try {
          if (_selectedCameraIndex >= _cameras.length) return;
          final mesh = await _meshTracker.processCameraImage(
            image,
            _cameras[_selectedCameraIndex],
          );
          if (!mounted || _isScanning) return;
          setState(() => _liveMesh = mesh);
        } finally {
          _isProcessingFrame = false;
        }
      });
    } catch (e) {
      _isStreaming = false;
      debugPrint('[AnalysisScreen] Stream tidak tersedia: $e');
    }
  }

  Future<void> _stopLiveMeshStream(CameraController? controller) async {
    if (!_isStreaming || controller == null) return;
    _isStreaming = false;
    try {
      if (controller.value.isInitialized && controller.value.isStreamingImages) {
        await controller.stopImageStream();
      }
    } catch (_) {}
  }

  Future<void> _disposeCamera() async {
    final ctrl = _cameraController;
    if (ctrl == null) return;
    _cameraController = null;
    if (mounted) {
      setState(() {
        _liveMesh = null;
      });
    }
    await _stopLiveMeshStream(ctrl);
    try {
      await ctrl.dispose();
    } catch (_) {}
  }

  bool get _isFrontCamera {
    if (_cameras.isEmpty || _selectedCameraIndex >= _cameras.length) return true;
    return _cameras[_selectedCameraIndex].lensDirection ==
        CameraLensDirection.front;
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2 || _isScanning || _isCameraInitializing) return;
    HapticFeedback.selectionClick();
    await _initCamera(cameraIndex: _selectedCameraIndex + 1);
  }

  Future<void> _pickFromGallery() async {
    if (_isScanning || _isPickingFromGallery) return;
    _isPickingFromGallery = true;
    try {
      // Lepas kamera dengan aman sebelum membuka Galeri agar tidak crash disposed CameraController
      await _disposeCamera();

      final picker = ImagePicker();
      final file = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 90,
      );
      if (file == null || !mounted) {
        _isPickingFromGallery = false;
        if (mounted) _initCamera();
        return;
      }
      final bytes = await file.readAsBytes();
      _isPickingFromGallery = false;
      if (!mounted) return;
      await _runAnalysisWithBytes(bytes, fromGallery: true);
    } catch (e) {
      _isPickingFromGallery = false;
      if (!mounted) return;
      setState(() => _scanError = 'Gagal membuka galeri: $e');
      _initCamera();
    }
  }

  Future<void> _captureAndScan() async {
    final ctrl = _cameraController;
    if (ctrl == null || !ctrl.value.isInitialized || _isScanning) return;

    HapticFeedback.heavyImpact();
    setState(() {
      _isScanning = true;
      _scanError = null;
      _showTips = false;
      _statusText = 'Mengambil frame wajah...';
    });

    try {
      await _stopLiveMeshStream(ctrl);

      // Aktifkan flash bersamaan saat scan ditekan
      if (_flashEnabled) {
        if (!_isFrontCamera && !kIsWeb) {
          // Kamera belakang: nyalakan LED Flash hardware penuh
          try {
            await ctrl.setFlashMode(FlashMode.torch);
          } catch (_) {}
          await Future.delayed(const Duration(milliseconds: 340));
        } else {
          // Kamera depan / selfie: naikkan kecerahan layar HP ke 100% MAX (Retina Flash)
          // + tampilkan layar putih penuh terang + picu flash hardware jika ada
          await _setMaxScreenBrightness();
          if (mounted) {
            setState(() => _isScreenFlashActive = true);
          }
          if (!kIsWeb) {
            try {
              await ctrl.setFlashMode(FlashMode.always);
            } catch (_) {}
          }
          await Future.delayed(const Duration(milliseconds: 380));
        }
      }

      final xFile = await ctrl.takePicture();

      // Matikan flash & kembalikan kecerahan layar otomatis segera setelah jepret
      if (mounted && _isScreenFlashActive) {
        setState(() => _isScreenFlashActive = false);
      }
      await _restoreScreenBrightness();
      if (!kIsWeb) {
        try {
          await ctrl.setFlashMode(FlashMode.off);
        } catch (_) {}
      }

      final bytes = await xFile.readAsBytes();
      if (!mounted) return;
      await _runAnalysisWithBytes(bytes, fromGallery: false);
    } catch (e) {
      if (mounted && _isScreenFlashActive) {
        setState(() => _isScreenFlashActive = false);
      }
      await _restoreScreenBrightness();
      if (!kIsWeb) {
        try {
          await ctrl.setFlashMode(FlashMode.off);
        } catch (_) {}
      }
      if (!mounted) return;
      setState(() {
        _isScanning = false;
        _capturedBytes = null;
        _scanError = 'Gagal mengambil foto: $e';
        _statusText = 'Posisikan wajah di dalam bingkai';
      });
      if (_meshTracker.isSupported && !kIsWeb) {
        final activeCtrl = _cameraController;
        if (activeCtrl != null && activeCtrl.value.isInitialized) {
          _startLiveMeshStream(activeCtrl);
        }
      }
    }
  }

  Future<void> _runAnalysisWithBytes(
    Uint8List bytes, {
    required bool fromGallery,
  }) async {
    setState(() {
      _isScanning = true;
      _scanError = null;
      _showTips = false;
      _capturedBytes = bytes;
      _capturedFromGallery = fromGallery;
      _statusText = 'Memindai 6 metrik dermatologis...';
    });

    try {
      final analysisFuture = SkinApiService.analyze(
        imageBytes: bytes,
        filename: 'carein_scan_${DateTime.now().millisecondsSinceEpoch}.jpg',
      );

      await Future.delayed(const Duration(milliseconds: 900));
      if (!mounted || !_isScanning) return;
      setState(() => _statusText = 'Menghitung skor kesehatan 0–100...');

      final apiResult = await analysisFuture;
      if (!mounted || !_isScanning) return;

      setState(() => _statusText = 'Menyimpan hasil...');
      final analysisResult = apiResult.toAnalysisResult();
      await AnalysisService.saveAnalysis(analysisResult, imageBytes: bytes);

      if (!mounted) return;
      HapticFeedback.mediumImpact();
      final finalResult = AnalysisService.latestResult;

      setState(() {
        _isScanning = false;
        _capturedBytes = null;
        _statusText = 'Posisikan wajah di dalam bingkai';
      });

      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ResultScreen(
            result: finalResult,
            imageBytes: bytes,
            mirrorImage: !fromGallery && _isFrontCamera && !kIsWeb,
          ),
        ),
      );

      if (mounted) {
        final activeCtrl = _cameraController;
        if (activeCtrl == null || !activeCtrl.value.isInitialized) {
          _initCamera();
        } else if (_meshTracker.isSupported && !kIsWeb) {
          _startLiveMeshStream(activeCtrl);
        }
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isScanning = false;
        _capturedBytes = null;
        _scanError = e is SkinApiException ? e.message : 'Analisis gagal: $e';
        _statusText = 'Posisikan wajah di dalam bingkai';
      });
      final activeCtrl = _cameraController;
      if (activeCtrl == null || !activeCtrl.value.isInitialized) {
        _initCamera();
      } else if (_meshTracker.isSupported && !kIsWeb) {
        _startLiveMeshStream(activeCtrl);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isReady =
        _cameraController != null && _cameraController!.value.isInitialized;
    final hasLiveFace = _liveMesh != null && _liveMesh!.hasFace;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: Container(
          color: const Color(0xFFEFECE6),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // ── 1. Full-Bleed Camera Feed / Frozen Frame ───────────────────
              if (_capturedBytes != null)
                Transform.flip(
                  flipX: !_capturedFromGallery && _isFrontCamera && !kIsWeb,
                  child: Image.memory(
                    _capturedBytes!,
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                  ),
                )
              else if (isReady)
                _buildCameraPreviewFill(_cameraController!)
              else if (_cameraError != null)
                _buildCameraError()
              else
                const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),

              // ── 2. Real-Time Google ML Kit 468-Point Face Mesh Overlay ─────
              if ((isReady || _capturedBytes != null) &&
                  hasLiveFace &&
                  AppSettingsService.showFaceMeshOverlay)
                IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _laserCtrl,
                    builder: (context, _) => CustomPaint(
                      painter: FaceMeshOverlayPainter(
                        scanProgress: _laserCtrl.value,
                        meshRevealProgress: 1.0,
                        pulseValue: _pulseCtrl.value,
                        showBoundingBoxes: false,
                        showCornerBrackets: false,
                        showScanBeam: false,
                        liveMesh: _liveMesh,
                      ),
                    ),
                  ),
                ),

              // ── 3. Rounded White Alignment Reticle + Violet-Blue Laser ─────
              if (isReady || _capturedBytes != null)
                IgnorePointer(
                  child: Align(
                    alignment: const Alignment(0, -0.14),
                    child: FractionallySizedBox(
                      widthFactor: 0.84,
                      heightFactor: 0.42,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          _RoundedReticleCorners(hasError: _scanError != null),
                          // Sweeping Laser Line + Translucent Gradient Curtain
                          AnimatedBuilder(
                            animation: _laserCtrl,
                            builder: (context, _) {
                              return LayoutBuilder(
                                builder: (context, box) {
                                  final travel =
                                      (box.maxHeight - 96).clamp(0.0, 400.0);
                                  final top = _laserCtrl.value * travel;
                                  return Positioned(
                                    top: top,
                                    left: -4,
                                    right: -4,
                                    child: Column(
                                      children: [
                                        Container(
                                          height: 2.2,
                                          decoration: BoxDecoration(
                                            borderRadius:
                                                BorderRadius.circular(99),
                                            gradient: const LinearGradient(
                                              colors: [
                                                Color(0x597486EC),
                                                Color(0xFF687CE8),
                                                Color(0xFF7D8FF5),
                                                Color(0xFF687CE8),
                                                Color(0x597486EC),
                                              ],
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: AppColors.laserCore
                                                    .withValues(alpha: 0.85),
                                                blurRadius: 12,
                                              ),
                                              BoxShadow(
                                                color: AppColors.auroraSky
                                                    .withValues(alpha: 0.6),
                                                blurRadius: 24,
                                              ),
                                            ],
                                          ),
                                        ),
                                        Container(
                                          height: 90,
                                          decoration: const BoxDecoration(
                                            gradient: LinearGradient(
                                              begin: Alignment.topCenter,
                                              end: Alignment.bottomCenter,
                                              colors: [
                                                Color(0x5784A1FF),
                                                Color(0x2EB6C1F0),
                                                Color(0x12E3C9F8),
                                                Color(0x00FFFFFF),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              // ── 4. Top Frosted Glass Controls ──────────────────────────────
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        GlassCircleButton(
                          icon: Icons.close_rounded,
                          onTap: () => Navigator.of(context).maybePop(),
                        ),
                        Row(
                          children: [
                            // Galeri Pill
                            GestureDetector(
                              onTap: _pickFromGallery,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: BackdropFilter(
                                  filter:
                                      ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                                  child: Container(
                                    height: 38,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 13),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.white.withValues(alpha: 0.76),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: Colors.white
                                            .withValues(alpha: 0.86),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.photo_library_outlined,
                                          size: 15,
                                          color: AppColors.navy,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          'Galeri',
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.navy,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            if (_cameras.length >= 2) ...[
                              const SizedBox(width: 8),
                              GlassCircleButton(
                                icon: Icons.cameraswitch_outlined,
                                onTap: _switchCamera,
                              ),
                            ],
                            const SizedBox(width: 8),
                            GlassCircleButton(
                              icon: _flashEnabled
                                  ? Icons.flash_on_rounded
                                  : Icons.flash_off_rounded,
                              iconColor: _flashEnabled
                                  ? const Color(0xFFD97706)
                                  : AppColors.navy,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() => _flashEnabled = !_flashEnabled);
                              },
                            ),
                            const SizedBox(width: 8),
                            GlassCircleButton(
                              icon: Icons.info_outline_rounded,
                              onTap: () =>
                                  setState(() => _showTips = !_showTips),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // ── 5. Tips Popover ────────────────────────────────────────────
              if (_showTips)
                Positioned(
                  top: 96,
                  right: 18,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                      child: Container(
                        width: 255,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.90),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.12),
                              blurRadius: 28,
                              offset: const Offset(0, 12),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Panduan Validasi Wajah AI',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.navy,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '• Hadapkan wajah lurus ke depan dalam bingkai.\n'
                              '• Pastikan pencahayaan merata & tidak buram.\n'
                              '• Lepas kacamata agar 6 metrik terbaca akurat.',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11.5,
                                height: 1.45,
                                color: AppColors.grey,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

              // ── 6. Error Toast Banner ──────────────────────────────────────
              if (_scanError != null)
                Positioned(
                  top: 102,
                  left: 20,
                  right: 20,
                  child: Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: const Color(0xE8FFF7F8),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppColors.rose.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline_rounded,
                            color: AppColors.rose, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _scanError!,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFFB42336),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              // ── 7. Bottom Frosted White Scan Orb & Live Status ─────────────
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 30),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GestureDetector(
                          onTap: _isScanning
                              ? null
                              : (isReady ? _captureAndScan : _initCamera),
                          child: Container(
                            width: 74,
                            height: 74,
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withValues(alpha: 0.32),
                            ),
                            child: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white.withValues(alpha: 0.92),
                                border: Border.all(color: Colors.white),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.12),
                                    blurRadius: 22,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: Center(
                                child: _isScanning
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.4,
                                          color: AppColors.primary,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.center_focus_strong_rounded,
                                        size: 24,
                                        color: AppColors.navy,
                                      ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            _isScanning
                                ? _statusText
                                : (hasLiveFace
                                    ? 'Wajah Terdeteksi · ${_liveMesh!.points.length} Titik'
                                    : _statusText),
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.navy,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // ── 8. Screen Flash Overlay (Retina Flash untuk Kamera Depan) ──
              if (_isScreenFlashActive)
                Positioned.fill(
                  child: IgnorePointer(
                    child: Container(color: Colors.white),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCameraPreviewFill(CameraController controller) {
    final previewSize = controller.value.previewSize;
    if (previewSize == null) {
      return CameraPreview(controller);
    }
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

  Widget _buildCameraError() {
    return Container(
      color: AppColors.bg,
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.videocam_off_rounded,
              size: 46, color: AppColors.rose),
          const SizedBox(height: 12),
          Text(
            _cameraError ?? 'Kamera tidak tersedia',
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: _pickFromGallery,
            icon: const Icon(Icons.photo_library_outlined, size: 18),
            label: const Text('Pilih Foto dari Galeri'),
          ),
        ],
      ),
    );
  }
}

class _RoundedReticleCorners extends StatelessWidget {
  const _RoundedReticleCorners({required this.hasError});

  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final color = hasError
        ? AppColors.rose
        : Colors.white.withValues(alpha: 0.94);

    return Stack(
      children: [
        _corner(top: 0, left: 0, color: color, tl: true),
        _corner(top: 0, right: 0, color: color, tr: true),
        _corner(bottom: 0, left: 0, color: color, bl: true),
        _corner(bottom: 0, right: 0, color: color, br: true),
      ],
    );
  }

  Widget _corner({
    double? top,
    double? bottom,
    double? left,
    double? right,
    required Color color,
    bool tl = false,
    bool tr = false,
    bool bl = false,
    bool br = false,
  }) {
    const size = 34.0;
    const stroke = 2.6;
    const radius = Radius.circular(14);

    return Positioned(
      top: top,
      bottom: bottom,
      left: left,
      right: right,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.only(
            topLeft: tl ? radius : Radius.zero,
            topRight: tr ? radius : Radius.zero,
            bottomLeft: bl ? radius : Radius.zero,
            bottomRight: br ? radius : Radius.zero,
          ),
          border: Border(
            top: (tl || tr) ? BorderSide(color: color, width: stroke) : BorderSide.none,
            bottom: (bl || br) ? BorderSide(color: color, width: stroke) : BorderSide.none,
            left: (tl || bl) ? BorderSide(color: color, width: stroke) : BorderSide.none,
            right: (tr || br) ? BorderSide(color: color, width: stroke) : BorderSide.none,
          ),
        ),
      ),
    );
  }
}
