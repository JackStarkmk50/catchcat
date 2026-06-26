import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/models/cat_figurine.dart';
import '../../collection/providers/collection_provider.dart';
import '../../../shared/widgets/rarity_badge.dart';

class BattlePreviewScreen extends ConsumerWidget {
  const BattlePreviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final collection = ref.watch(collectionProvider);
    final topCats = collection.take(3).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Text(
                    'ALLEY CLASH',
                    style: GoogleFonts.bebasNeue(
                      fontSize: 36,
                      color: AppColors.textPrimary,
                      letterSpacing: 3,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.warning.withOpacity(0.5)),
                    ),
                    child: Text(
                      'SOON',
                      style: GoogleFonts.bebasNeue(
                        fontSize: 12,
                        color: AppColors.warning,
                        letterSpacing: 2,
                      ),
                    ),
                  ),
                ],
              ).animate().fadeIn(duration: 400.ms),

              const SizedBox(height: 8),
              Text(
                'PvP battles using your real catches as battle cards.\nBuild your squad. Buff with food. Rule the alley.',
                style: GoogleFonts.nunito(
                  fontSize: 14,
                  color: AppColors.textMuted,
                ),
              ).animate(delay: 100.ms).fadeIn(duration: 400.ms),

              const SizedBox(height: 32),

              // Battle arena preview
              _BattleArenaPreview(),

              const SizedBox(height: 32),

              // Your squad
              Text(
                'YOUR SQUAD',
                style: GoogleFonts.shareTechMono(
                  fontSize: 11,
                  color: AppColors.textMuted,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 12),

              ...topCats.asMap().entries.map((entry) => _BattleCard(
                    figurine: entry.value,
                    index: entry.key,
                  )),

              const SizedBox(height: 32),

              // Vote section
              _VoteSection(),
            ],
          ),
        ),
      ),
    );
  }
}

class _BattleArenaPreview extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 200,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.divider),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.epic.withOpacity(0.1),
            AppColors.rare.withOpacity(0.05),
          ],
        ),
      ),
      child: Stack(
        children: [
          // VS
          Center(
            child: Text(
              'VS',
              style: GoogleFonts.bebasNeue(
                fontSize: 72,
                color: AppColors.textMuted.withOpacity(0.15),
                letterSpacing: 8,
              ),
            ),
          ),
          // Left cat
          Positioned(
            left: 30,
            top: 0,
            bottom: 0,
            child: Center(
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.surface,
                  border: Border.all(color: AppColors.rare, width: 2),
                  boxShadow: [
                    BoxShadow(color: AppColors.rare.withOpacity(0.3), blurRadius: 16),
                  ],
                ),
                child: const Icon(Icons.pets, color: AppColors.rare, size: 40),
              ),
            ),
          ),
          // Right cat
          Positioned(
            right: 30,
            top: 0,
            bottom: 0,
            child: Center(
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.surface,
                  border: Border.all(color: AppColors.epic, width: 2),
                  boxShadow: [
                    BoxShadow(color: AppColors.epic.withOpacity(0.3), blurRadius: 16),
                  ],
                ),
                child: const Icon(Icons.pets, color: AppColors.epic, size: 40),
              ),
            ),
          ),
          // Coming soon overlay
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.background.withOpacity(0.5),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Center(
                child: Text(
                  'COMING SOON',
                  style: GoogleFonts.bebasNeue(
                    fontSize: 28,
                    color: AppColors.textPrimary,
                    letterSpacing: 4,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ).animate(delay: 200.ms).scale(
          begin: const Offset(0.95, 0.95),
          duration: 400.ms,
          curve: Curves.easeOut,
        );
  }
}

class _BattleCard extends StatelessWidget {
  final CatFigurine figurine;
  final int index;

  const _BattleCard({required this.figurine, required this.index});

  @override
  Widget build(BuildContext context) {
    final rarityColor = AppColors.rarityColor(figurine.rarity);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: rarityColor.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: AppColors.surface,
              border: Border.all(color: rarityColor.withOpacity(0.4)),
            ),
            child: const Icon(Icons.pets, color: AppColors.textMuted, size: 26),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      figurine.breed.toUpperCase(),
                      style: GoogleFonts.bebasNeue(
                        fontSize: 16,
                        color: AppColors.textPrimary,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(width: 8),
                    RarityBadge(rarity: figurine.rarity, small: true),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text('HP ${figurine.hp}', style: _statStyle(AppColors.success)),
                    const SizedBox(width: 12),
                    Text('ATK ${figurine.atk}', style: _statStyle(AppColors.error)),
                    const SizedBox(width: 12),
                    Text('SPD ${figurine.spd}', style: _statStyle(AppColors.warning)),
                  ],
                ),
              ],
            ),
          ),
          Text(
            '${figurine.power}\nPWR',
            textAlign: TextAlign.center,
            style: GoogleFonts.bebasNeue(
              fontSize: 20,
              color: rarityColor,
              height: 1.1,
            ),
          ),
        ],
      ),
    )
        .animate(delay: Duration(milliseconds: 300 + index * 80))
        .slideX(begin: 0.2, duration: 300.ms, curve: Curves.easeOut)
        .fadeIn(duration: 300.ms);
  }

  TextStyle _statStyle(Color color) => GoogleFonts.shareTechMono(
        fontSize: 10,
        color: color,
        letterSpacing: 0.5,
      );
}

class _VoteSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final modes = ['1v1 Ranked', 'Squad Battle (3v3)', 'Alley Royale (8 players)'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'VOTE FOR NEXT MODE',
          style: GoogleFonts.shareTechMono(
            fontSize: 11,
            color: AppColors.textMuted,
            letterSpacing: 2,
          ),
        ),
        const SizedBox(height: 12),
        ...modes.asMap().entries.map(
          (entry) => Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.divider),
            ),
            child: Row(
              children: [
                Text(
                  entry.value,
                  style: GoogleFonts.nunito(
                    fontSize: 14,
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Icon(Icons.thumb_up_outlined, color: AppColors.textMuted, size: 18),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
