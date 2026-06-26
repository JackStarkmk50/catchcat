import 'dart:async';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/theme/app_colors.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with WidgetsBindingObserver {
  CameraController? _controller;
  List<CameraDescription>? _cameras;
  bool _isCatDetected = false;
  Rect? _detectionBox;
  double _confidence = 0;
  bool _isCapturing = false;
  Timer? _detectionTimer;
  bool _flashOn = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCamera();
    _startMockDetection(); // replace with real YOLOv8n inference
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    _detectionTimer?.cancel();
    super.dispose();
  }

  Future<void> _initCamera() async {
    _cameras = await availableCameras();
    if (_cameras!.isEmpty) return;

    _controller = CameraController(
      _cameras!.first,
      ResolutionPreset.high,
      enableAudio: false,
    );

    await _controller!.initialize();
    if (mounted) setState(() {});
  }

  void _startMockDetection() {
    // TODO: replace with real YOLOv8n TFLite inference on camera frames
    _detectionTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      if (!mounted) return;
      final detected = DateTime.now().second % 3 != 0;
      setState(() {
        _isCatDetected = detected;
        _confidence = detected ? 0.72 + (DateTime.now().millisecond / 10000) : 0;
        _detectionBox = detected
            ? const Rect.fromLTWH(0.2, 0.25, 0.6, 0.5)
            : null;
      });
    });
  }

  Future<void> _capture() async {
    if (!_isCatDetected || _isCapturing || _controller == null) return;
    setState(() => _isCapturing = true);

    try {
      final image = await _controller!.takePicture();
      if (mounted) {
        context.push('/catch', extra: image.path);
      }
    } finally {
      if (mounted) setState(() => _isCapturing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_controller == null || !(_controller?.value.isInitialized ?? false)) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Camera preview
          SizedBox.expand(
            child: FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: _controller!.value.previewSize!.height,
                height: _controller!.value.previewSize!.width,
                child: CameraPreview(_controller!),
              ),
            ),
          ),

          // Detection overlay
          if (_detectionBox != null)
            _DetectionOverlay(
              box: _detectionBox!,
              screenSize: size,
              confidence: _confidence,
              isDetected: _isCatDetected,
            ),

          // Top HUD
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: _TopHUD(
                isDetected: _isCatDetected,
                confidence: _confidence,
                flashOn: _flashOn,
                onFlashToggle: () async {
                  final next = _flashOn ? FlashMode.off : FlashMode.torch;
                  await _controller?.setFlashMode(next);
                  setState(() => _flashOn = !_flashOn);
                },
              ),
            ),
          ),

          // Bottom controls
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: _BottomControls(
                isDetected: _isCatDetected,
                isCapturing: _isCapturing,
                onCapture: _capture,
                onClose: () => context.go('/home'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetectionOverlay extends StatelessWidget {
  final Rect box;
  final Size screenSize;
  final double confidence;
  final bool isDetected;

  const _DetectionOverlay({
    required this.box,
    required this.screenSize,
    required this.confidence,
    required this.isDetected,
  });

  @override
  Widget build(BuildContext context) {
    final left = box.left * screenSize.width;
    final top = box.top * screenSize.height;
    final width = box.width * screenSize.width;
    final height = box.height * screenSize.height;

    return Positioned(
      left: left,
      top: top,
      width: width,
      height: height,
      child: _BracketFrame(confidence: confidence)
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .scaleXY(
            begin: 1.0,
            end: 1.02,
            duration: 800.ms,
            curve: Curves.easeInOut,
          ),
    );
  }
}

class _BracketFrame extends StatelessWidget {
  final double confidence;
  const _BracketFrame({required this.confidence});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Corner brackets
        ..._corners(),
        // Confidence label
        Positioned(
          bottom: -24,
          left: 0,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.scanner.withOpacity(0.9),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              '${(confidence * 100).toStringAsFixed(0)}% CAT',
              style: GoogleFonts.shareTechMono(
                fontSize: 10,
                color: Colors.black,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _corners() {
    const bracketSize = 24.0;
    const strokeWidth = 2.5;
    final color = AppColors.scanner;

    return [
      // Top-left
      Positioned(
        top: 0,
        left: 0,
        child: CustomPaint(
          size: const Size(bracketSize, bracketSize),
          painter: _CornerPainter(
            corner: Corner.topLeft,
            color: color,
            strokeWidth: strokeWidth,
          ),
        ),
      ),
      // Top-right
      Positioned(
        top: 0,
        right: 0,
        child: CustomPaint(
          size: const Size(bracketSize, bracketSize),
          painter: _CornerPainter(
            corner: Corner.topRight,
            color: color,
            strokeWidth: strokeWidth,
          ),
        ),
      ),
      // Bottom-left
      Positioned(
        bottom: 0,
        left: 0,
        child: CustomPaint(
          size: const Size(bracketSize, bracketSize),
          painter: _CornerPainter(
            corner: Corner.bottomLeft,
            color: color,
            strokeWidth: strokeWidth,
          ),
        ),
      ),
      // Bottom-right
      Positioned(
        bottom: 0,
        right: 0,
        child: CustomPaint(
          size: const Size(bracketSize, bracketSize),
          painter: _CornerPainter(
            corner: Corner.bottomRight,
            color: color,
            strokeWidth: strokeWidth,
          ),
        ),
      ),
    ];
  }
}

enum Corner { topLeft, topRight, bottomLeft, bottomRight }

class _CornerPainter extends CustomPainter {
  final Corner corner;
  final Color color;
  final double strokeWidth;

  const _CornerPainter({
    required this.corner,
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.square
      ..style = PaintingStyle.stroke;

    final path = Path();
    switch (corner) {
      case Corner.topLeft:
        path.moveTo(size.width, 0);
        path.lineTo(0, 0);
        path.lineTo(0, size.height);
      case Corner.topRight:
        path.moveTo(0, 0);
        path.lineTo(size.width, 0);
        path.lineTo(size.width, size.height);
      case Corner.bottomLeft:
        path.moveTo(0, 0);
        path.lineTo(0, size.height);
        path.lineTo(size.width, size.height);
      case Corner.bottomRight:
        path.moveTo(size.width, 0);
        path.lineTo(size.width, size.height);
        path.lineTo(0, size.height);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_CornerPainter old) => false;
}

class _TopHUD extends StatelessWidget {
  final bool isDetected;
  final double confidence;
  final bool flashOn;
  final VoidCallback onFlashToggle;

  const _TopHUD({
    required this.isDetected,
    required this.confidence,
    required this.flashOn,
    required this.onFlashToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Status
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.6),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isDetected
                    ? AppColors.scanner.withOpacity(0.8)
                    : AppColors.textMuted.withOpacity(0.3),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isDetected ? AppColors.scanner : AppColors.textMuted,
                  ),
                ).animate(
                  onPlay: (c) => isDetected ? c.repeat() : null,
                ).fadeOut(duration: 500.ms).then().fadeIn(duration: 500.ms),
                const SizedBox(width: 6),
                Text(
                  isDetected ? 'CAT DETECTED' : 'SCANNING...',
                  style: GoogleFonts.shareTechMono(
                    fontSize: 11,
                    color: isDetected ? AppColors.scanner : AppColors.textMuted,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),
          // Flash toggle
          GestureDetector(
            onTap: onFlashToggle,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.6),
                borderRadius: BorderRadius.circular(20),
                border: flashOn
                    ? Border.all(color: AppColors.scanner, width: 1.5)
                    : null,
              ),
              child: Icon(
                flashOn ? Icons.flash_on : Icons.flash_off,
                color: flashOn ? AppColors.scanner : AppColors.textMuted,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BottomControls extends StatelessWidget {
  final bool isDetected;
  final bool isCapturing;
  final VoidCallback onCapture;
  final VoidCallback onClose;

  const _BottomControls({
    required this.isDetected,
    required this.isCapturing,
    required this.onCapture,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [Colors.black.withOpacity(0.8), Colors.transparent],
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          // Close
          GestureDetector(
            onTap: onClose,
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.6),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.divider),
              ),
              child: const Icon(Icons.close, color: AppColors.textPrimary),
            ),
          ),

          // Capture button
          GestureDetector(
            onTap: isDetected && !isCapturing ? onCapture : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDetected ? AppColors.primary : AppColors.surface,
                border: Border.all(
                  color: isDetected ? AppColors.primary : AppColors.divider,
                  width: 3,
                ),
                boxShadow: isDetected
                    ? [
                        BoxShadow(
                          color: AppColors.primary.withOpacity(0.5),
                          blurRadius: 20,
                          spreadRadius: 5,
                        ),
                      ]
                    : [],
              ),
              child: isCapturing
                  ? const CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    )
                  : const Icon(
                      Icons.pets,
                      color: Colors.white,
                      size: 32,
                    ),
            ),
          ),

          // Gallery
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.6),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.divider),
            ),
            child: const Icon(Icons.photo_library_outlined, color: AppColors.textPrimary),
          ),
        ],
      ),
    );
  }
}
