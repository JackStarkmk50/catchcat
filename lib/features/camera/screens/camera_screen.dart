import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_colors.dart';
import '../ml/cat_detector.dart';
import '../providers/camera_providers.dart';

class CameraScreen extends ConsumerStatefulWidget {
  const CameraScreen({super.key});

  @override
  ConsumerState<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends ConsumerState<CameraScreen>
    with WidgetsBindingObserver {
  CameraController? _controller;
  List<CameraDescription>? _cameras;
  bool _isCapturing = false;
  bool _isScanning = false; // true while YOLO runs post-capture
  bool _flashOn = false;

  // Live detection state (updated by image stream)
  bool _catDetected = false;
  double _confidence = 0;
  Rect? _detectionBox;
  bool _streamDetecting = false; // throttle flag
  DateTime? _lastStreamDetection;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.stopImageStream().catchError((_) {});
    _controller?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_controller == null || !_controller!.value.isInitialized) return;
    if (state == AppLifecycleState.inactive) {
      _controller?.stopImageStream().catchError((_) {});
      _controller?.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _initCamera();
    }
  }

  Future<void> _initCamera() async {
    _cameras = await availableCameras();
    if (_cameras == null || _cameras!.isEmpty) return;

    _controller = CameraController(
      _cameras!.first,
      ResolutionPreset.high,
      enableAudio: false,
    );

    await _controller!.initialize();
    if (!mounted) return;
    setState(() {});
    _startLiveDetection();
  }

  // ── Live detection ──────────────────────────────────────────────────────────

  void _startLiveDetection() {
    if (_controller == null || !_controller!.value.isInitialized) return;
    _controller!.startImageStream((CameraImage frame) {
      if (_streamDetecting) return;
      final now = DateTime.now();
      if (_lastStreamDetection != null &&
          now.difference(_lastStreamDetection!).inMilliseconds < 500) return;
      _streamDetecting = true;
      _lastStreamDetection = now;
      _detectFrame(frame).then((_) => _streamDetecting = false);
    });
  }

  Future<void> _detectFrame(CameraImage frame) async {
    try {
      final detector = ref.read(catDetectorProvider);
      final result = await detector.detectFromFrame(frame);
      if (!mounted) return;
      setState(() {
        _catDetected = result != null;
        _confidence = result?.confidence ?? 0;
        if (result != null) {
          final b = result.boundingBox;
          _detectionBox = Rect.fromLTWH(b.left, b.top, b.width, b.height);
        } else {
          _detectionBox = null;
        }
      });
    } catch (_) {}
  }

  // ── Capture ─────────────────────────────────────────────────────────────────

  Future<void> _capture() async {
    if (_isCapturing || _isScanning || _controller == null) return;
    setState(() => _isCapturing = true);

    try {
      // Stop stream before capture to avoid conflicts
      await _controller!.stopImageStream().catchError((_) {});

      final image = await _controller!.takePicture();
      if (!mounted) return;

      setState(() {
        _isCapturing = false;
        _isScanning = true;
      });

      // Run YOLO on the captured JPEG
      final bytes = await File(image.path).readAsBytes();
      final detector = ref.read(catDetectorProvider);
      final result = await detector.detect(bytes);

      if (!mounted) return;
      setState(() => _isScanning = false);

      if (result == null || result.confidence < 0.30) {
        // No cat found — show feedback and restart stream
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'No cat detected — try again!',
              style: GoogleFonts.shareTechMono(color: AppColors.textPrimary),
            ),
            backgroundColor: AppColors.card,
            duration: const Duration(seconds: 2),
          ),
        );
        _startLiveDetection();
      } else {
        // Cat found — navigate to catch screen
        context.push('/catch',
            extra: CatchArgs(photoPath: image.path, detection: result));
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isCapturing = false;
          _isScanning = false;
        });
        _startLiveDetection();
      }
    }
  }

  // ── Flash ───────────────────────────────────────────────────────────────────

  Future<void> _toggleFlash() async {
    if (_controller == null || !_controller!.value.isInitialized) return;
    final next = !_flashOn;
    await _controller!.setFlashMode(next ? FlashMode.torch : FlashMode.off);
    if (mounted) setState(() => _flashOn = next);
  }

  // ── Build ───────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    if (_controller == null || !(_controller?.value.isInitialized ?? false)) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Camera preview
          Positioned.fill(child: CameraPreview(_controller!)),

          // Detection box overlay (live)
          if (_catDetected && _detectionBox != null)
            _DetectionOverlay(box: _detectionBox!, confidence: _confidence),

          // Scanning overlay (post-capture YOLO)
          if (_isScanning) const _ScanningOverlay(),

          // Top controls
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: () => context.pop(),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.black45,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.arrow_back, color: Colors.white, size: 22),
                    ),
                  ),
                  GestureDetector(
                    onTap: _toggleFlash,
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: _flashOn ? AppColors.primary.withValues(alpha: 0.8) : Colors.black45,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        _flashOn ? Icons.flash_on : Icons.flash_off,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Status label
          Positioned(
            top: MediaQuery.of(context).size.height * 0.12,
            left: 0,
            right: 0,
            child: Center(
              child: _catDetected
                  ? Text(
                      'CAT DETECTED  ${(_confidence * 100).toStringAsFixed(0)}%',
                      style: GoogleFonts.shareTechMono(
                          fontSize: 12,
                          color: AppColors.success,
                          letterSpacing: 2),
                    ).animate(onPlay: (c) => c.repeat(reverse: true))
                        .fadeOut(duration: 800.ms)
                  : Text(
                      'AIM AT A CAT',
                      style: GoogleFonts.shareTechMono(
                          fontSize: 12,
                          color: AppColors.textMuted,
                          letterSpacing: 2),
                    ),
            ),
          ),

          // Capture button
          Positioned(
            bottom: 60,
            left: 0,
            right: 0,
            child: Center(
              child: GestureDetector(
                onTap: _isScanning || _isCapturing ? null : _capture,
                child: _CaptureButton(
                  catDetected: _catDetected,
                  busy: _isCapturing || _isScanning,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Widgets ───────────────────────────────────────────────────────────────────

class _DetectionOverlay extends StatelessWidget {
  final Rect box;
  final double confidence;
  const _DetectionOverlay({required this.box, required this.confidence});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Positioned(
      left: box.left * size.width,
      top: box.top * size.height,
      width: box.width * size.width,
      height: box.height * size.height,
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.success, width: 2),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Align(
          alignment: Alignment.topLeft,
          child: Container(
            margin: const EdgeInsets.all(4),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              'CAT ${(confidence * 100).toStringAsFixed(0)}%',
              style: GoogleFonts.shareTechMono(
                  fontSize: 10, color: Colors.white, letterSpacing: 1),
            ),
          ),
        ),
      ),
    );
  }
}

class _ScanningOverlay extends StatelessWidget {
  const _ScanningOverlay();

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Container(
        color: Colors.black54,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(
                color: AppColors.scanner, strokeWidth: 2),
            const SizedBox(height: 20),
            Text(
              'SCANNING FOR CAT...',
              style: GoogleFonts.shareTechMono(
                  fontSize: 14,
                  color: AppColors.scanner,
                  letterSpacing: 3),
            ).animate(onPlay: (c) => c.repeat(reverse: true))
                .fadeOut(duration: 600.ms),
          ],
        ),
      ),
    );
  }
}

class _CaptureButton extends StatelessWidget {
  final bool catDetected;
  final bool busy;
  const _CaptureButton({required this.catDetected, required this.busy});

  @override
  Widget build(BuildContext context) {
    final color = busy
        ? AppColors.textMuted
        : catDetected
            ? AppColors.success
            : AppColors.primary;

    return Container(
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 3),
        color: Colors.transparent,
      ),
      child: Center(
        child: busy
            ? const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                    color: AppColors.textMuted, strokeWidth: 2),
              )
            : Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color.withValues(alpha: 0.85),
                ),
                child: const Icon(Icons.camera_alt, color: Colors.white, size: 28),
              ),
      ),
    );
  }
}
