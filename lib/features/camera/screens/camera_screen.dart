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
  bool _isCapturing = false;
  bool _isScanning = false;
  bool _flashOn = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive) {
      _controller?.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _initCamera();
    }
  }

  Future<void> _initCamera() async {
    final cameras = await availableCameras();
    if (cameras.isEmpty) return;

    _controller = CameraController(
      cameras.first,
      ResolutionPreset.high,
      enableAudio: false,
    );

    await _controller!.initialize();
    if (mounted) setState(() {});
  }

  Future<void> _capture() async {
    if (_isCapturing || _isScanning || _controller == null) return;
    setState(() => _isCapturing = true);

    try {
      final image = await _controller!.takePicture();
      if (!mounted) return;

      setState(() {
        _isCapturing = false;
        _isScanning = true;
      });

      // Run YOLO on the captured photo
      final bytes = await File(image.path).readAsBytes();
      final detector = ref.read(catDetectorProvider);
      final result = await detector.detect(bytes);

      if (!mounted) return;
      setState(() => _isScanning = false);

      if (result == null || result.confidence < 0.30) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'No cat detected — point at a cat and try again!',
              style: GoogleFonts.shareTechMono(color: AppColors.textPrimary),
            ),
            backgroundColor: AppColors.card,
            duration: const Duration(seconds: 2),
          ),
        );
      } else {
        context.push('/catch',
            extra: CatchArgs(photoPath: image.path, detection: result));
      }
    } catch (_) {
      if (mounted) setState(() { _isCapturing = false; _isScanning = false; });
    }
  }

  Future<void> _toggleFlash() async {
    if (_controller == null || !_controller!.value.isInitialized) return;
    final next = !_flashOn;
    await _controller!.setFlashMode(next ? FlashMode.torch : FlashMode.off);
    if (mounted) setState(() => _flashOn = next);
  }

  @override
  Widget build(BuildContext context) {
    final initialized = _controller?.value.isInitialized ?? false;

    if (!initialized) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Full-screen camera preview
          Positioned.fill(child: CameraPreview(_controller!)),

          // YOLO scanning overlay — shown after capture while detection runs
          if (_isScanning)
            Positioned.fill(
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
                        letterSpacing: 3,
                      ),
                    )
                        .animate(onPlay: (c) => c.repeat(reverse: true))
                        .fadeOut(duration: 600.ms),
                  ],
                ),
              ),
            ),

          // Flash toggle — top right only, no back button (tab navigation)
          Positioned(
            top: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: _IconButton(
                  icon: _flashOn ? Icons.flash_on : Icons.flash_off,
                  onTap: _toggleFlash,
                  active: _flashOn,
                ),
              ),
            ),
          ),

          // Hint label
          Positioned(
            bottom: 160,
            left: 0,
            right: 0,
            child: Center(
              child: Text(
                'POINT AT A CAT & CAPTURE',
                style: GoogleFonts.shareTechMono(
                  fontSize: 11,
                  color: AppColors.textMuted,
                  letterSpacing: 2,
                ),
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
                onTap: (_isCapturing || _isScanning) ? null : _capture,
                child: _CaptureButton(busy: _isCapturing || _isScanning),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool active;
  const _IconButton({required this.icon, required this.onTap, this.active = false});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: active
              ? AppColors.primary.withValues(alpha: 0.8)
              : Colors.black45,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: Colors.white, size: 22),
      ),
    );
  }
}

class _CaptureButton extends StatelessWidget {
  final bool busy;
  const _CaptureButton({required this.busy});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: busy ? AppColors.textMuted : AppColors.primary,
          width: 3,
        ),
      ),
      child: Center(
        child: busy
            ? const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                    color: AppColors.scanner, strokeWidth: 2),
              )
            : Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary.withValues(alpha: 0.85),
                ),
                child: const Icon(Icons.camera_alt,
                    color: Colors.white, size: 28),
              ),
      ),
    );
  }
}
