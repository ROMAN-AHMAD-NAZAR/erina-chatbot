import 'package:flutter/material.dart';
import 'package:untitled/theme/app_colors.dart';

class AppTheme {
  final bool isDark;

  // --- Core UI Colors ---
  late final Color background;
  late final Color primary;
  late final Color accent;
  late final Color text;
  late final Color textSecondary;
  late final Color textUser;

  // --- Bubble Colors ---
  late final List<Color> userBubble;
  late final List<Color> aiBubble;
  late final List<Color> dbBubble;
  late final List<Color> errorBubble;

  // --- NEW: Chart Color Palette ---
  late final List<Color> chartColors;

  AppTheme({required this.isDark}) {
    final colors = AppColors.getColorScheme(isDark);
    
    if (isDark) {
      // --- Dark Theme Palette ---
      background = colors['background']!;
      primary = colors['primary']!;
      accent = colors['accent']!;
      text = colors['text']!;
      textSecondary = colors['textLight']!;
      textUser = text;
      userBubble = [colors['primaryDark']!, colors['primary']!];
      aiBubble = [colors['surface']!, colors['surfaceLight']!];
      dbBubble = [const Color(0xFF3a2a42), const Color(0xFF463452)];
      errorBubble = [colors['error']!, colors['error']!.withOpacity(0.8)];

      chartColors = const [
        Color(0xFF8E44AD), // Purple
        Color(0xFF3498DB), // Blue
        Color(0xFF1ABC9C), // Teal
        Color(0xFFE67E22), // Orange
        Color(0xFF2ECC71), // Green
        Color(0xFFF1C40F), // Yellow
        Color(0xFFE74C3C), // Red
      ];

    } else {
      // --- Light Theme Palette ---
      background = colors['background']!;
      primary = colors['primary']!;
      accent = colors['accent']!;
      text = colors['text']!;
      textSecondary = colors['textLight']!;
      textUser = text;
      userBubble = [colors['primaryLight']!, colors['primary']!];
      aiBubble = [colors['surface']!, colors['surfaceLight']!];
      dbBubble = [const Color(0xFF9575CD), const Color(0xFF7F66A6)];
      errorBubble = [colors['error']!, colors['error']!.withOpacity(0.8)];

      chartColors = const [
        Color(0xFF9B59B6), // Lighter Purple
        Color(0xFF5DADE2), // Lighter Blue
        Color(0xFF48C9B0), // Lighter Teal
        Color(0xFFF5B041), // Lighter Orange
        Color(0xFF58D68D), // Lighter Green
        Color(0xFFF4D03F), // Lighter Yellow
        Color(0xFFEC7063), // Lighter Red
      ];
    }
  }
}