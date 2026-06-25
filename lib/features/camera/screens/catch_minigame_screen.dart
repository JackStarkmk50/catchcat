import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/models/cat_figurine.dart';

class CatchMinigameScreen extends StatefulWidget {
  final String breed;
  final String photoPath;

  const CatchMinigameScreen({
    super.key,
    required this.breed,
    required this.photoPath,
  });

  @override
  State<CatchMinigameScreen> createState() => _CatchMinigameScreenState();
}

class _CatchMinigameScreenState extends State<CatchMinigameScreen>
    with TickerProviderStateMixin {
  late AnimationController _canController;
  late AnimationController _catController;
  late Animation<Offset> _canAnimation;
  late Animation<double> _catShakeAnimation;

  bool _isThrown = false;
  bool _isCaught = false;
  bool _showResult = false;
  String? _assignedRarity;
  Offset _canPosition = const Offset(0.5, 0.85);
  Offset _dragOffset = Offset.zero;
  bool _isDragging = false;

  @override
  void initState() {
    super.initState();
    _canController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _catController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _catShakeAnimation = Tween<double>(begin: -8, end: 8).animate(
      CurvedAnimation(parent: _catController, curve: Curves.elasticIn),
    );
  }

  @override
  void dispose() {
    _canController.dispose();
    _catController.dispose();
    super.dispose();
  }

  void _throwCan(Offset targetFraction) {
    if (_isThrown) return;
    setState(() => _isThrown = true);

    // Simulate throw → hit → rarity assignment
    Future.delayed(const Duration(milliseconds: 700), () {
      _catController.repeat(reverse: true);
      Future.delayed(const Duration(milliseconds: 1200), () {
        _catController.stop();
        final rarity = _rollRarity();
        setState(() {
          _isCaught = true;
          _assignedRarity = rarity;
        });
        Future.delayed(const Duration(milliseconds: 600), () {
          setState(() => _showResult = true);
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

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Background photo (blurred)
          Positioned.fill(
            child: ColorFiltered(
              colorFilter: ColorFilter.mode(
                AppColors.background.withOpacity(0.7),
                BlendMode.darken,
              ),
              child: Image.network(
                widget.photoPath,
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
              breed: widget.breed,
              isCaught: _isCaught,
              shakeAnimation: _catShakeAnimation,
            ),
          ),

          // Aim indicator
          if (!_isThrown && !_isCaught)
            Positioned(
              top: size.height * 0.12,
              left: 0,
              right: 0,
              child: Center(
                child: Text(
                  'DRAG & RELEASE TO THROW',
                  style: GoogleFonts.shareTechMono(
                    fontSize: 11,
                    color: AppColors.textMuted,
                    letterSpacing: 2,
                  ),
                ).animate(onPlay: (c) => c.repeat(reverse: true)).fadeOut(
                      duration: 1000.ms,
                    ),
              ),
            ),

          // Can (draggable)
          if (!_isThrown)
            Positioned(
              left: _isDragging
                  ? _canPosition.dx * size.width - 30 + _dragOffset.dx
                  : size.width * 0.5 - 30,
              top: _isDragging
                  ? _canPosition.dy * size.height - 30 + _dragOffset.dy
                  : size.height * 0.8 - 30,
              child: GestureDetector(
                onPanStart: (_) => setState(() => _isDragging = true),
                onPanUpdate: (details) {
                  setState(() => _dragOffset += details.delta);
                },
                onPanEnd: (details) {
                  setState(() => _isDragging = false);
                  _throwCan(const Offset(0.5, 0.35));
                },
                child: _CanWidget(),
              ),
            ),

          // Can throw animation
          if (_isThrown && !_isCaught)
            _ThrowAnimation(size: size),

          // Result overlay
          if (_showResult && _assignedRarity != null)
            _ResultOverlay(
              rarity: _assignedRarity!,
              breed: widget.breed,
              photoPath: widget.photoPath,
              onConfirm: () => context.go('/collection'),
            ),
        ],
      ),
    );
  }
}

class _CatTarget extends StatelessWidget {
  final String breed;
  final bool isCaught;
  final Animation<double> shakeAnimation;

  const _CatTarget({
    required this.breed,
    required this.isCaught,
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
              child: Column(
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
                      fontSize: 28,
                      color: isCaught ? AppColors.textPrimary : AppColors.scanner,
                      letterSpacing: 2,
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
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 60,
      height: 60,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, Color(0xFFFF4500)],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.6),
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
            BoxShadow(
              color: AppColors.primary.withOpacity(0.5),
              blurRadius: 30,
              spreadRadius: 10,
            ),
          ],
        ),
        child: const Icon(Icons.lunch_dining, color: Colors.white, size: 30),
      )
          .animate()
          .slideY(begin: 1.5, end: 0, duration: 600.ms, curve: Curves.easeOut)
          .scale(
            begin: const Offset(1.2, 1.2),
            end: const Offset(0.8, 0.8),
            duration: 600.ms,
          ),
    );
  }
}

class _ResultOverlay extends StatelessWidget {
  final String rarity;
  final String breed;
  final String photoPath;
  final VoidCallback onConfirm;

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
              style: GoogleFonts.bebasNeue(
                fontSize: 72,
                color: rarityColor,
                letterSpacing: 6,
              ),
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
                style: GoogleFonts.bebasNeue(
                  fontSize: 24,
                  color: rarityColor,
                  letterSpacing: 4,
                ),
              ),
            ).animate(delay: 300.ms).fadeIn(duration: 400.ms),

            const SizedBox(height: 32),

            // Figurine preview
            Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: rarityColor, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: rarityColor.withOpacity(0.4),
                    blurRadius: 40,
                    spreadRadius: 10,
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.pets, color: AppColors.primary, size: 64),
                  const SizedBox(height: 12),
                  Text(
                    breed.toUpperCase(),
                    style: GoogleFonts.bebasNeue(
                      fontSize: 20,
                      color: AppColors.textPrimary,
                      letterSpacing: 2,
                    ),
                  ),
                ],
              ),
            ).animate(delay: 200.ms).scale(
                  begin: const Offset(0.8, 0.8),
                  duration: 600.ms,
                  curve: Curves.elasticOut,
                ),

            const SizedBox(height: 40),

            GestureDetector(
              onTap: onConfirm,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [rarityColor, rarityColor.withOpacity(0.7)],
                  ),
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [
                    BoxShadow(
                      color: rarityColor.withOpacity(0.4),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Text(
                  'ADD TO COLLECTION',
                  style: GoogleFonts.bebasNeue(
                    fontSize: 20,
                    color: Colors.white,
                    letterSpacing: 3,
                  ),
                ),
              ),
            ).animate(delay: 600.ms).slideY(begin: 0.3, duration: 400.ms).fadeIn(duration: 400.ms),
          ],
        ),
      ),
    );
  }
}
