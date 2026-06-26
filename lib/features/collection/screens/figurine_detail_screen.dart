import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/models/cat_figurine.dart';
import '../../../shared/widgets/rarity_badge.dart';
import '../../../shared/widgets/stat_chip.dart';
import '../providers/collection_provider.dart';

class FigurineDetailScreen extends ConsumerWidget {
  final String figurineId;

  const FigurineDetailScreen({super.key, required this.figurineId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final collection = ref.watch(collectionProvider);
    final figurine = collection.cast<CatFigurine?>().firstWhere(
      (f) => f?.id == figurineId,
      orElse: () => null,
    );
    if (figurine == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: const Center(child: Icon(Icons.pets, color: AppColors.textMuted, size: 60)),
      );
    }
    final rarityColor = AppColors.rarityColor(figurine.rarity);

    return Scaffold(
      backgroundColor: AppColors.background,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: GestureDetector(
          onTap: () => context.pop(),
          child: Container(
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.card.withOpacity(0.8),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.arrow_back_ios_new, color: AppColors.textPrimary, size: 18),
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.card.withOpacity(0.8),
              borderRadius: BorderRadius.circular(10),
            ),
            child: IconButton(
              icon: const Icon(Icons.more_horiz, color: AppColors.textPrimary, size: 20),
              onPressed: () {},
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Hero photo
            _HeroPhoto(figurine: figurine, rarityColor: rarityColor),

            // Content
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 20),

                  // Name + rarity
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          figurine.displayName.toUpperCase(),
                          style: GoogleFonts.bebasNeue(
                            fontSize: 40,
                            color: AppColors.textPrimary,
                            letterSpacing: 2,
                            height: 0.9,
                          ),
                        ),
                      ),
                      RarityBadge(rarity: figurine.rarity),
                    ],
                  ).animate().slideX(begin: -0.2, duration: 400.ms).fadeIn(duration: 400.ms),

                  const SizedBox(height: 4),

                  // Breed + element + class
                  Row(
                    children: [
                      _InfoTag(label: figurine.breed),
                      const SizedBox(width: 8),
                      _InfoTag(label: figurine.element, color: rarityColor),
                      const SizedBox(width: 8),
                      _InfoTag(label: figurine.catClass),
                    ],
                  ).animate(delay: 100.ms).fadeIn(duration: 300.ms),

                  const SizedBox(height: 24),

                  // Stats
                  Text(
                    'BATTLE STATS',
                    style: GoogleFonts.shareTechMono(
                      fontSize: 11,
                      color: AppColors.textMuted,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: StatChip(label: 'HP', value: figurine.hp, color: AppColors.success)),
                      const SizedBox(width: 8),
                      Expanded(child: StatChip(label: 'ATK', value: figurine.atk, color: AppColors.error)),
                      const SizedBox(width: 8),
                      Expanded(child: StatChip(label: 'DEF', value: figurine.def, color: AppColors.scanner)),
                      const SizedBox(width: 8),
                      Expanded(child: StatChip(label: 'SPD', value: figurine.spd, color: AppColors.warning)),
                    ],
                  ).animate(delay: 200.ms).fadeIn(duration: 400.ms),

                  const SizedBox(height: 12),

                  // Power bar
                  _PowerBar(power: figurine.power, color: rarityColor),

                  const SizedBox(height: 24),

                  // Level + XP
                  _LevelSection(figurine: figurine),

                  const SizedBox(height: 24),

                  // Catch info
                  _CatchInfo(figurine: figurine),

                  const SizedBox(height: 40),

                  // Actions
                  Row(
                    children: [
                      Expanded(
                        child: _ActionButton(
                          label: 'SET SHOWCASE',
                          icon: Icons.star_outline,
                          color: AppColors.warning,
                          onTap: () {},
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _ActionButton(
                          label: 'SEND TO BATTLE',
                          icon: Icons.shield,
                          color: rarityColor,
                          onTap: () => context.go('/battle'),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 100),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroPhoto extends StatelessWidget {
  final CatFigurine figurine;
  final Color rarityColor;

  const _HeroPhoto({required this.figurine, required this.rarityColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 320,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Photo or placeholder
          figurine.photoPath.isNotEmpty
              ? Image.file(File(figurine.photoPath), fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => _placeholder())
              : _placeholder(),

          // Gradient overlay
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  AppColors.background,
                ],
                stops: const [0.4, 1.0],
              ),
            ),
          ),

          // Rarity glow top
          Positioned(
            top: -50,
            left: -50,
            right: -50,
            height: 150,
            child: Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [rarityColor.withOpacity(0.2), Colors.transparent],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      color: AppColors.surface,
      child: const Center(
        child: Icon(Icons.pets, color: AppColors.textMuted, size: 80),
      ),
    );
  }
}

class _InfoTag extends StatelessWidget {
  final String label;
  final Color? color;

  const _InfoTag({required this.label, this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: (color ?? AppColors.textMuted).withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: (color ?? AppColors.textMuted).withOpacity(0.3),
        ),
      ),
      child: Text(
        label,
        style: GoogleFonts.nunito(
          fontSize: 12,
          color: color ?? AppColors.textSecondary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _PowerBar extends StatelessWidget {
  final int power;
  final Color color;

  const _PowerBar({required this.power, required this.color});

  @override
  Widget build(BuildContext context) {
    final pct = (power / 200).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: [
          Text(
            'POWER',
            style: GoogleFonts.shareTechMono(
              fontSize: 11,
              color: AppColors.textMuted,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: pct,
                backgroundColor: AppColors.divider,
                color: color,
                minHeight: 6,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            power.toString(),
            style: GoogleFonts.bebasNeue(
              fontSize: 20,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _LevelSection extends StatelessWidget {
  final CatFigurine figurine;

  const _LevelSection({required this.figurine});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'LEVEL',
                style: GoogleFonts.shareTechMono(
                  fontSize: 10,
                  color: AppColors.textMuted,
                  letterSpacing: 2,
                ),
              ),
              Text(
                figurine.level.toString(),
                style: GoogleFonts.bebasNeue(
                  fontSize: 36,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'XP',
                      style: GoogleFonts.shareTechMono(
                        fontSize: 10,
                        color: AppColors.textMuted,
                        letterSpacing: 2,
                      ),
                    ),
                    Text(
                      '${figurine.xp} / ${figurine.level * 100}',
                      style: GoogleFonts.shareTechMono(
                        fontSize: 10,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: figurine.xp / (figurine.level * 100),
                    backgroundColor: AppColors.divider,
                    color: AppColors.primary,
                    minHeight: 6,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CatchInfo extends StatelessWidget {
  final CatFigurine figurine;

  const _CatchInfo({required this.figurine});

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat('MMM d, yyyy • HH:mm').format(figurine.caughtAt);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'CAUGHT AT',
            style: GoogleFonts.shareTechMono(
              fontSize: 10,
              color: AppColors.textMuted,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.calendar_today, color: AppColors.primary, size: 14),
              const SizedBox(width: 8),
              Text(dateStr, style: GoogleFonts.nunito(fontSize: 13, color: AppColors.textSecondary)),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.location_on, color: AppColors.primary, size: 14),
              const SizedBox(width: 8),
              Text(
                '${figurine.lat.toStringAsFixed(4)}, ${figurine.lng.toStringAsFixed(4)}',
                style: GoogleFonts.shareTechMono(fontSize: 11, color: AppColors.textSecondary),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.4)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(width: 8),
            Text(
              label,
              style: GoogleFonts.bebasNeue(
                fontSize: 14,
                color: color,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
