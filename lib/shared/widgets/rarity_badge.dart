import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_colors.dart';

class RarityBadge extends StatelessWidget {
  final String rarity;
  final bool small;

  const RarityBadge({super.key, required this.rarity, this.small = false});

  @override
  Widget build(BuildContext context) {
    final color = AppColors.rarityColor(rarity);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: small ? 8 : 10,
        vertical: small ? 3 : 4,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(small ? 6 : 8),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Text(
        rarity.toUpperCase(),
        style: GoogleFonts.bebasNeue(
          fontSize: small ? 10 : 12,
          color: color,
          letterSpacing: 1,
        ),
      ),
    );
  }
}

class RarityGlow extends StatelessWidget {
  final String rarity;
  final Widget child;

  const RarityGlow({super.key, required this.rarity, required this.child});

  @override
  Widget build(BuildContext context) {
    final color = AppColors.rarityColor(rarity);
    final isLegendary = rarity == 'legendary';

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(isLegendary ? 0.4 : 0.25),
            blurRadius: isLegendary ? 20 : 12,
            spreadRadius: isLegendary ? 3 : 1,
          ),
        ],
      ),
      child: child,
    );
  }
}
