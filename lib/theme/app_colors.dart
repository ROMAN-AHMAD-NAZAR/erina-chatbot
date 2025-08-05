import 'package:flutter/material.dart';

/// Centralized color configuration for the entire app
/// Original green-based color scheme with excellent contrast
class AppColors {
  // ===== DARK THEME COLORS (Original Green) =====
  static const Map<String, Color> darkTheme = {
    // Primary colors
    'primary': Color(0xFF34D399),           // Green primary
    'primaryLight': Color(0xFF6EE7B7),      // Lighter green
    'primaryDark': Color(0xFF10B981),       // Darker green
    'accent': Color(0xFF6EE7B7),            // Green accent
    'accentLight': Color(0xFFA7F3D0),       // Lighter green accent
    
    // Background colors
    'background': Color(0xFF111827),         // Dark background
    'surface': Color(0xFF1F2937),           // Surface/card background
    'surfaceLight': Color(0xFF374151),      // Lighter surface
    
    // Text colors
    'text': Color(0xFFF9FAFB),              // Bright white text
    'textLight': Color(0xFFD1D5DB),         // Light text
    'textMuted': Color(0xFF9CA3AF),         // Muted text
    
    // UI elements
    'border': Color(0xFF374151),            // Borders
    'shadow': Color(0xFF000000),            // Shadows
    
    // Status colors
    'success': Color(0xFF34D399),           // Success/green
    'warning': Color(0xFFFBBF24),           // Warning/yellow
    'error': Color(0xFFF87171),             // Error/red
    'info': Color(0xFF60A5FA),              // Info/blue
    
    // Gradient colors
    'gradient1': Color(0xFF10B981),
    'gradient2': Color(0xFF34D399),
    'gradient3': Color(0xFF6EE7B7),
    'gradient4': Color(0xFFA7F3D0),
  };

  // ===== LIGHT THEME COLORS (Original Green) =====
  static const Map<String, Color> lightTheme = {
    // Primary colors
    'primary': Color(0xFF2E7D32),           // Green primary
    'primaryLight': Color(0xFF4CAF50),      // Lighter green
    'primaryDark': Color(0xFF1B5E20),       // Darker green
    'accent': Color(0xFF66BB6A),            // Green accent
    'accentLight': Color(0xFF81C784),       // Lighter green accent
    
    // Background colors
    'background': Color(0xFFF8FFF8),        // Light green background
    'surface': Color(0xFFFFFFFF),           // Pure white surface
    'surfaceLight': Color(0xFFF1F8E9),      // Light green surface
    
    // Text colors
    'text': Color(0xFF1B5E20),              // Dark green text
    'textLight': Color(0xFF4CAF50),         // Medium green text
    'textMuted': Color(0xFF689F38),         // Muted green text
    
    // UI elements
    'border': Color(0xFFC8E6C9),            // Light green border
    'shadow': Color(0xFFE8F5E8),            // Light shadow
    
    // Status colors
    'success': Color(0xFF4CAF50),           // Success/green
    'warning': Color(0xFFFF9800),           // Warning/orange
    'error': Color(0xFFF44336),             // Error/red
    'info': Color(0xFF2196F3),              // Info/blue
    
    // Gradient colors
    'gradient1': Color(0xFF2E7D32),
    'gradient2': Color(0xFF4CAF50),
    'gradient3': Color(0xFF66BB6A),
    'gradient4': Color(0xFF81C784),
  };

  /// Get color scheme based on dark mode
  static Map<String, Color> getColorScheme(bool isDark) {
    return isDark ? darkTheme : lightTheme;
  }

  /// Get a specific color from the current theme
  static Color getColor(String colorName, bool isDark) {
    final scheme = getColorScheme(isDark);
    return scheme[colorName] ?? Colors.grey; // Fallback to grey if color not found
  }
} 