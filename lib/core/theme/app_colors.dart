import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Backgrounds
  static const background = Color(0xFF0A0A0F);
  static const surface = Color(0xFF12121A);
  static const card = Color(0xFF1A1A2E);
  static const cardElevated = Color(0xFF1F1F38);

  // Accents
  static const primary = Color(0xFFFF6B2B);
  static const primaryDim = Color(0x33FF6B2B);
  static const scanner = Color(0xFF00D4FF);
  static const scannerDim = Color(0x3300D4FF);

  // Text
  static const textPrimary = Color(0xFFF0F0F8);
  static const textSecondary = Color(0xFFAAAAAA);
  static const textMuted = Color(0xFF8888AA);

  // Rarity
  static const common = Color(0xFF9B9B9B);
  static const uncommon = Color(0xFF4ADE80);
  static const rare = Color(0xFF60A5FA);
  static const epic = Color(0xFFA855F7);
  static const legendary = Color(0xFFF97316);

  // Semantic
  static const success = Color(0xFF22C55E);
  static const error = Color(0xFFEF4444);
  static const warning = Color(0xFFFBBF24);

  // Dividers
  static const divider = Color(0xFF2A2A3A);

  static Color rarityColor(String rarity) {
    switch (rarity.toLowerCase()) {
      case 'common':
        return common;
      case 'uncommon':
        return uncommon;
      case 'rare':
        return rare;
      case 'epic':
        return epic;
      case 'legendary':
        return legendary;
      default:
        return common;
    }
  }

  static LinearGradient rarityGradient(String rarity) {
    final color = rarityColor(rarity);
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        color.withOpacity(0.3),
        color.withOpacity(0.05),
      ],
    );
  }
}
