import 'package:flutter/material.dart';

/// App color palette based on the design system
class AppColors {
  AppColors._();

  // Primary Colors
  static const Color primary = Color(0xFF00E5FF); // Cyan/Neon Blue - AI Vision
  static const Color secondary = Color(0xFF121212); // Dark Background
  
  // Accent Colors
  static const Color safe = Color(0xFF00C853); // Green - Halal/Safe
  static const Color danger = Color(0xFFFF1744); // Red - Banned/Haram
  
  // Background Colors
  static const Color background = Color(0xFF121212);
  static const Color surface = Color(0xFF1E1E1E);
  static const Color cardBackground = Color(0xFF2A2A2A);
  
  // Text Colors
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFB3B3B3);
  static const Color textHint = Color(0xFF757575);
  
  // Ring Colors (Dashboard Progress Rings)
  static const Color caloriesRing = Color(0xFFFF5252); // Red - Outer Ring
  static const Color proteinRing = Color(0xFF69F0AE); // Green - Middle Ring
  static const Color waterRing = Color(0xFF448AFF); // Blue - Inner Ring
  
  // Glassmorphism
  static const Color glassBackground = Color(0x1AFFFFFF); // 10% white
  static const Color glassBorder = Color(0x33FFFFFF); // 20% white
  
  // Gradient Colors
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF00E5FF), Color(0xFF00B8D4)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  static const LinearGradient dangerGradient = LinearGradient(
    colors: [Color(0xFFFF1744), Color(0xFFD50000)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  static const LinearGradient safeGradient = LinearGradient(
    colors: [Color(0xFF00C853), Color(0xFF00E676)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  // Aliases for convenience
  static const Color error = danger;
  static const Color warning = Color(0xFFFFAB00); // Amber - Warnings
}
