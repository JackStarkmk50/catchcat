import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/services/cat_stat_generator.dart';
import '../../../shared/models/cat_figurine.dart';
import '../ml/breed_classifier.dart';
import '../ml/cat_detector.dart';
import '../ml/cat_segmenter.dart';
import '../providers/camera_providers.dart';

class CatchMinigameScreen extends ConsumerStatefulWidget {
  final String photoPath;
  final DetectionResult? detection;

  const CatchMinigameScreen({
    super.key,
    required this.photoPath,
    this.detection,
  });

  @override
  ConsumerState<CatchMinigameScreen> createState() => _CatchMinigameScreenState();
}

class _CatchMinigameScreenState extends ConsumerState<CatchMinigameScreen>
    with TickerProviderStateMixin {
  late AnimationController _canController;
  late AnimationController _catController;
  late Animation<double> _catShakeAnimation;

  bool _isThrown = false;
  bool _isCaught = false;
  bool _showResult = false;
  String? _assignedRarity;
  Offset _dragOffset = Offset.zero;
  bool _isDragging = false;

  // ML results
  String _detectedBreed = 'Mixed / Street Cat';
  double _breedConfidence = 0.5;
  bool _classifying = true;

  late final BreedClassifier _classifier;
  late final CatSegmenter _segmenter;
  final String _figurineId = const Uuid().v4();
  String? _maskPath;
  Position? _position;
  Future<void>? _segmentationFuture;

  @override
  void initState() {
    super.initState();
    // Reuse models pre-loaded by mlLoadedProvider at app start
    _classifier = ref.read(breedClassifierProvider);
    _segmenter  = ref.read(catSegmenterProvider);
    _canController = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    _catController = AnimationController(vsync: this, duration: const Duration(milliseconds: 300));
    _catShakeAnimation = Tween<double>(begin: -8, end: 8).animate(
      CurvedAnimation(parent: _catController, curve: Curves.elasticIn),
    );
    _classifyAndLocate();
  }

  @override
  void dispose() {
    _canController.dispose();
    _catController.dispose();
    // Riverpod manages model lifecycle — do NOT dispose here
    super.dispose();
  }

  Future<void> _classifyAndLocate() async {
    // Classification first — unblocks throw as soon as breed is ready (~1s)
    await _runClassifier();
    if (mounted) setState(() => _classifying = false);
    // GPS + segmentation in background — don't gate the throw on them
    _getLocation();
    _segmentationFuture = _runSegmentation();
  }

  Future<void> _runClassifier() async {
    try {
      // load() is idempotent — no-op if already loaded by mlLoadedProvider
      await _classifier.load();
      final bytes = await File(widget.photoPath).readAsBytes();
      final result = await _classifier.classify(bytes);
      _detectedBreed = result.breed;
      _breedConfidence = result.confidence;
    } catch (_) {
      // keep defaults
    }
  }

  Future<void> _runSegmentation() async {
    try {
      await _segmenter.load();
      final bytes = await File(widget.photoPath).readAsBytes();
      final dir = await getApplicationDocumentsDirectory();
      final savePath = '${dir.path}/masks/$_figurineId.png';
      _maskPath = await _segmenter.segmentAndSave(bytes, savePath,
          hint: widget.detection?.boundingBox);
    } catch (_) {
      // segmentation optional
    }
  }

  Future<void> _getLocation() async {
    try {
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        await Geolocator.requestPermission();
      }
      _position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
      ).timeout(const Duration(seconds: 5));
    } catch (_) {
      // location optional
    }
  }

  void _throwCan() {
    if (_isThrown || _classifying) return;
    setState(() => _isThrown = true);

    Future.delayed(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      _catController.repeat(reverse: true);
      Future.delayed(const Duration(milliseconds: 1200), () {
        if (!mounted) return;
        _catController.stop();
        final rarity = _rollRarity();
        setState(() {
          _isCaught = true;
          _assignedRarity = rarity;
        });
        Future.delayed(const Duration(milliseconds: 600), () {
          if (mounted) setState(() => _showResult = true);
        });
      });
    });
  }

  String _rollRarity() {
    final rand = Random().nextInt(1000);
    if (rand < 10) return 'legendary';
    if (rand < 70) return 'epic';
    if (rand < 220) return 'rare';
    if (rand < 500) return 'uncommon';
    return 'common';
  }

  Future<void> _saveFigurine() async {
    // Wait up to 8s for FastSAM to finish before saving — avoids null maskPath
    if (_maskPath == null && _segmentationFuture != null) {
      await _segmentationFuture!
          .timeout(const Duration(seconds: 8), onTimeout: () {});
    }
    final rarity = _assignedRarity ?? 'common';
    final stats = CatStatGenerator.generate(_detectedBreed, rarity);
    final figurine = CatFigurine(
      id: _figurineId,
      breed: stats.breed,
      rarity: rarity,
      element: stats.element,
      catClass: stats.catClass,
      hp: stats.hp,
      atk: stats.atk,
      def: stats.def,
      spd: stats.spd,
      photoPath: widget.photoPath,
      maskPath: _maskPath,
      lat: _position?.latitude ?? 0.0,
      lng: _position?.longitude ?? 0.0,
      caughtAt: DateTime.now(),
    );

    final box = Hive.box<CatFigurine>('figurines');
    await box.add(figurine);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Background photo
          Positioned.fill(
            child: ColorFiltered(
              colorFilter: ColorFilter.mode(
                AppColors.background.withOpacity(0.7),
                BlendMode.darken,
              ),
              child: Image.file(
                File(widget.photoPath),
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(color: AppColors.surface),
              ),
            ),
          ),

          // Cat target area
          Positioned(
            top: size.height * 0.15,
            left: size.width * 0.2,
            width: size.width * 0.6,
            height: size.height * 0.45,
            child: _CatTarget(
              breed: _detectedBreed,
              confidence: _breedConfidence,
              isCaught: _isCaught,
              isClassifying: _classifying,
              shakeAnimation: _catShakeAnimation,
            ),
          ),

          // Instructions
          if (!_isThrown && !_isCaught)
            Positioned(
              top: size.height * 0.12,
              left: 0,
              right: 0,
              child: Center(
                child: Text(
                  _classifying ? 'IDENTIFYING BREED...' : 'DRAG & RELEASE TO THROW',
                  style: GoogleFonts.shareTechMono(
                    fontSize: 11,
                    color: _classifying ? AppColors.scanner : AppColors.textMuted,
                    letterSpacing: 2,
                  ),
                ).animate(onPlay: (c) => c.repeat(reverse: true)).fadeOut(duration: 1000.ms),
              ),
            ),

          // Draggable can
          if (!_isThrown)
            Positioned(
              left: _isDragging
                  ? size.width * 0.5 - 30 + _dragOffset.dx
                  : size.width * 0.5 - 30,
              top: _isDragging
                  ? size.height * 0.8 - 30 + _dragOffset.dy
                  : size.height * 0.8 - 30,
              child: GestureDetector(
                onPanStart: (_) => setState(() => _isDragging = true),
                onPanUpdate: (d) => setState(() => _dragOffset += d.delta),
                onPanEnd: (_) {
                  setState(() => _isDragging = false);
                  _throwCan();
                },
                child: _CanWidget(classifying: _classifying),
              ),
            ),

          // Throw animation
          if (_isThrown && !_isCaught) _ThrowAnimation(size: size),

          // Result overlay
          if (_showResult && _assignedRarity != null)
            _ResultOverlay(
              rarity: _assignedRarity!,
              breed: _detectedBreed,
              photoPath: widget.photoPath,
              onConfirm: () async {
                await _saveFigurine();
                if (context.mounted) context.go('/collection');
              },
            ),
        ],
      ),
    );
  }
}

class _CatTarget extends StatelessWidget {
  final String breed;
  final double confidence;
  final bool isCaught;
  final bool isClassifying;
  final Animation<double> shakeAnimation;

  const _CatTarget({
    required this.breed,
    required this.confidence,
    required this.isCaught,
    required this.isClassifying,
    required this.shakeAnimation,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: shakeAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: isCaught ? Offset.zero : Offset(shakeAnimation.value, 0),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.card.withOpacity(0.8),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: isCaught ? AppColors.success : AppColors.scanner,
                width: 1.5,
              ),
            ),
            child: Center(
              child: isClassifying
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const CircularProgressIndicator(color: AppColors.scanner, strokeWidth: 2),
                        const SizedBox(height: 12),
                        Text('SCANNING...', style: GoogleFonts.shareTechMono(
                          fontSize: 12, color: AppColors.scanner, letterSpacing: 2,
                        )),
                      ],
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          isCaught ? Icons.pets : Icons.question_mark,
                          color: isCaught ? AppColors.success : AppColors.scanner,
                          size: 64,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          isCaught ? breed.toUpperCase() : '???',
                          style: GoogleFonts.bebasNeue(
                            fontSize: 24,
                            color: isCaught ? AppColors.textPrimary : AppColors.scanner,
                            letterSpacing: 2,
                          ),
                        ),
                        if (!isCaught)
                          Text(
                            '${(confidence * 100).toStringAsFixed(0)}% MATCH',
                            style: GoogleFonts.shareTechMono(
                              fontSize: 10, color: AppColors.textMuted,
                            ),
                          ),
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }
}

class _CanWidget extends StatelessWidget {
  final bool classifying;
  const _CanWidget({required this.classifying});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 60,
      height: 60,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: classifying
              ? [AppColors.textMuted, AppColors.divider]
              : [AppColors.primary, const Color(0xFFFF4500)],
        ),
        boxShadow: [
          BoxShadow(
            color: (classifying ? AppColors.textMuted : AppColors.primary).withOpacity(0.6),
            blurRadius: 20,
            spreadRadius: 3,
          ),
        ],
      ),
      child: const Icon(Icons.lunch_dining, color: Colors.white, size: 30),
    );
  }
}

class _ThrowAnimation extends StatelessWidget {
  final Size size;
  const _ThrowAnimation({required this.size});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: size.width * 0.5 - 30,
      top: size.height * 0.35 - 30,
      child: Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.primary.withOpacity(0.8),
          boxShadow: [
            BoxShadow(color: AppColors.primary.withOpacity(0.5), blurRadius: 30, spreadRadius: 10),
          ],
        ),
        child: const Icon(Icons.lunch_dining, color: Colors.white, size: 30),
      )
          .animate()
          .slideY(begin: 1.5, end: 0, duration: 600.ms, curve: Curves.easeOut)
          .scale(begin: const Offset(1.2, 1.2), end: const Offset(0.8, 0.8), duration: 600.ms),
    );
  }
}

class _ResultOverlay extends StatelessWidget {
  final String rarity;
  final String breed;
  final String photoPath;
  final Future<void> Function() onConfirm;

  const _ResultOverlay({
    required this.rarity,
    required this.breed,
    required this.photoPath,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    final rarityColor = AppColors.rarityColor(rarity);

    return Positioned.fill(
      child: Container(
        color: Colors.black.withOpacity(0.85),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'CAUGHT!',
              style: GoogleFonts.bebasNeue(fontSize: 72, color: rarityColor, letterSpacing: 6),
            )
                .animate()
                .scale(begin: const Offset(0.5, 0.5), duration: 500.ms, curve: Curves.elasticOut)
                .fadeIn(duration: 300.ms),

            const SizedBox(height: 8),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              decoration: BoxDecoration(
                color: rarityColor.withOpacity(0.15),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: rarityColor.withOpacity(0.5)),
              ),
              child: Text(
                rarity.toUpperCase(),
                style: GoogleFonts.bebasNeue(fontSize: 24, color: rarityColor, letterSpacing: 4),
              ),
            ).animate(delay: 300.ms).fadeIn(duration: 400.ms),

            const SizedBox(height: 32),

            // Photo preview card
            Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: rarityColor, width: 2),
                boxShadow: [
                  BoxShadow(color: rarityColor.withOpacity(0.4), blurRadius: 40, spreadRadius: 10),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.file(File(photoPath), fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            const Icon(Icons.pets, color: AppColors.primary, size: 64)),
                    // Breed label overlay
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [Colors.black.withOpacity(0.85), Colors.transparent],
                          ),
                        ),
                        child: Text(
                          breed.toUpperCase(),
                          textAlign: TextAlign.center,
                          style: GoogleFonts.bebasNeue(
                            fontSize: 16, color: AppColors.textPrimary, letterSpacing: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ).animate(delay: 200.ms).scale(
                  begin: const Offset(0.8, 0.8), duration: 600.ms, curve: Curves.elasticOut),

            const SizedBox(height: 40),

            _ConfirmButton(rarityColor: rarityColor, onConfirm: onConfirm),
          ],
        ),
      ),
    );
  }
}

class _ConfirmButton extends StatefulWidget {
  final Color rarityColor;
  final Future<void> Function() onConfirm;
  const _ConfirmButton({required this.rarityColor, required this.onConfirm});

  @override
  State<_ConfirmButton> createState() => _ConfirmButtonState();
}

class _ConfirmButtonState extends State<_ConfirmButton> {
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _saving
          ? null
          : () async {
              setState(() => _saving = true);
              await widget.onConfirm();
            },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [widget.rarityColor, widget.rarityColor.withOpacity(0.7)],
          ),
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(color: widget.rarityColor.withOpacity(0.4), blurRadius: 20, offset: const Offset(0, 8)),
          ],
        ),
        child: _saving
            ? const SizedBox(
                width: 20, height: 20,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
              )
            : Text(
                'ADD TO COLLECTION',
                style: GoogleFonts.bebasNeue(fontSize: 20, color: Colors.white, letterSpacing: 3),
              ),
      ),
    ).animate(delay: 600.ms).slideY(begin: 0.3, duration: 400.ms).fadeIn(duration: 400.ms);
  }
}
