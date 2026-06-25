import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/models/cat_figurine.dart';
import '../../../shared/widgets/rarity_badge.dart';

class FigurineCard extends StatelessWidget {
  final CatFigurine figurine;
  final VoidCallback? onTap;
  final int index;

  const FigurineCard({
    super.key,
    required this.figurine,
    this.onTap,
    this.index = 0,
  });

  @override
  Widget build(BuildContext context) {
    final rarityColor = AppColors.rarityColor(figurine.rarity);
    final isLegendary = figurine.rarity == 'legendary';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(16),
            bottomLeft: Radius.circular(4), // angular corner
            bottomRight: Radius.circular(16),
          ),
          border: Border.all(
            color: rarityColor.withOpacity(0.4),
            width: 1.5,
          ),
          gradient: AppColors.rarityGradient(figurine.rarity),
          boxShadow: [
            BoxShadow(
              color: rarityColor.withOpacity(isLegendary ? 0.35 : 0.15),
              blurRadius: isLegendary ? 20 : 10,
              spreadRadius: isLegendary ? 2 : 0,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Photo area
            Expanded(
              flex: 3,
              child: ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(14),
                  topRight: Radius.circular(14),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _buildPhoto(),
                    // Rarity overlay bottom gradient
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      height: 40,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [
                              AppColors.card,
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                    // Level badge
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.7),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'Lv.${figurine.level}',
                          style: GoogleFonts.bebasNeue(
                            fontSize: 12,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Info area
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      figurine.displayName.toUpperCase(),
                      style: GoogleFonts.bebasNeue(
                        fontSize: 15,
                        color: AppColors.textPrimary,
                        letterSpacing: 0.5,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        RarityBadge(rarity: figurine.rarity, small: true),
                        const Spacer(),
                        Text(
                          '${figurine.power} PWR',
                          style: GoogleFonts.shareTechMono(
                            fontSize: 10,
                            color: rarityColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      figurine.element,
                      style: GoogleFonts.nunito(
                        fontSize: 10,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      )
          .animate(delay: Duration(milliseconds: index * 50))
          .fadeIn(duration: 300.ms)
          .slideY(begin: 0.2, duration: 300.ms, curve: Curves.easeOut),
    );
  }

  Widget _buildPhoto() {
    if (figurine.maskPath != null) {
      return Image.file(File(figurine.maskPath!), fit: BoxFit.cover);
    }
    if (figurine.photoPath.isNotEmpty) {
      return Image.file(
        File(figurine.photoPath),
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _placeholder(),
      );
    }
    return _placeholder();
  }

  Widget _placeholder() {
    return Container(
      color: AppColors.surface,
      child: const Center(
        child: Icon(Icons.pets, color: AppColors.textMuted, size: 40),
      ),
    );
  }
}
