// lib/theme/app_theme.dart
import 'package:flutter/material.dart';

class AppTheme {
  final bool isDark;
  
  AppTheme({this.isDark = false});
  
  // --- EXISTING COLORS ---
  static const Color primaryColor = Color(0xFF3DDC84);
  static const Color lightGrey = Color(0xFFF5F5F5);
  static const Color darkGrey = Color(0xFF757575);

  // --- NEW COLORS ---
  // Light Theme
  static const Color lightPrimary = Color(0xFFF9FAFB);
  static const Color lightBackground = Colors.white;
  static const Color lightAccent = Color(0xFF10B981);
  static const Color lightText = Color(0xFF111827);
  static const Color lightTextSecondary = Color(0xFF6B7280);
  static const Color lightTextUser = Colors.white;
  static const Color lightTextError = Color(0xFFB91C1C);
  static const List<Color> lightUserBubble = [Color(0xFF1F2937), Color(0xFF374151)];
  static const List<Color> lightAiBubble = [Color(0xFFE5E7EB), Color(0xFFF3F4F6)];
  static const List<Color> lightDbBubble = [Color(0xFF10B981), Color(0xFF34D399)];
  static const List<Color> lightErrorBubble = [Color(0xFFFEE2E2), Color(0xFFFECACA)];
  static const List<Color> lightChartColors = [
    Color(0xFF10B981),
    Color(0xFF3B82F6),
    Color(0xFFEF4444),
    Color(0xFFF59E0B),
    Color(0xFF8B5CF6),
  ];

  // Dark Theme
  static const Color darkPrimary = Color(0xFF1F2937);
  static const Color darkBackground = Color(0xFF111827);
  static const Color darkAccent = Color(0xFF34D399);
  static const Color darkText = Color(0xFFF9FAFB);
  static const Color darkTextSecondary = Color(0xFF9CA3AF);
  static const Color darkTextUser = Color(0xFF1F2937);
  static const Color darkTextError = Color(0xFFFCA5A5);
  static const List<Color> darkUserBubble = [Color(0xFFA5F3FC), Color(0xFF67E8F9)];
  static const List<Color> darkAiBubble = [Color(0xFF374151), Color(0xFF4B5563)];
  static const List<Color> darkDbBubble = [Color(0xFF34D399), Color(0xFF6EE7B7)];
  static const List<Color> darkErrorBubble = [Color(0xFF450a0a), Color(0xFF7f1d1d)];
  static const List<Color> darkChartColors = [
    Color(0xFF34D399),
    Color(0xFF60A5FA),
    Color(0xFFF87171),
    Color(0xFFFBBF24),
    Color(0xFFA78BFA),
  ];

  // --- DYNAMIC COLOR GETTERS ---
  
  Color get primary => isDark ? darkPrimary : lightPrimary;
  Color get background => isDark ? darkBackground : lightBackground;
  Color get accent => isDark ? darkAccent : lightAccent;
  Color get text => isDark ? darkText : lightText;
  Color get textSecondary => isDark ? darkTextSecondary : lightTextSecondary;
  Color get textUser => isDark ? darkTextUser : lightTextUser;
  Color get textError => isDark ? darkTextError : lightTextError;
  
  List<Color> get userBubble => isDark ? darkUserBubble : lightUserBubble;
  List<Color> get aiBubble => isDark ? darkAiBubble : lightAiBubble;
  List<Color> get dbBubble => isDark ? darkDbBubble : lightDbBubble;
  List<Color> get errorBubble => isDark ? darkErrorBubble : lightErrorBubble;
  List<Color> get chartColors => isDark ? darkChartColors : lightChartColors;

  // --- EXISTING THEME DATA ---
  static final ThemeData lightTheme = ThemeData(
    primaryColor: primaryColor,
    scaffoldBackgroundColor: Colors.white,
    fontFamily: 'Inter',
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      elevation: 0,
      iconTheme: IconThemeData(color: Colors.black),
      titleTextStyle: TextStyle(
          color: Colors.black, fontSize: 18, fontWeight: FontWeight.w600),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15.0),
        ),
        padding: const EdgeInsets.symmetric(vertical: 16),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.grey[100],
        contentPadding:
        const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        hintStyle: const TextStyle(color: darkGrey)),
  );

  // Dark theme data
  static final ThemeData darkTheme = ThemeData(
    primaryColor: darkAccent,
    scaffoldBackgroundColor: darkBackground,
    fontFamily: 'Inter',
    appBarTheme: const AppBarTheme(
      backgroundColor: darkPrimary,
      elevation: 0,
      iconTheme: IconThemeData(color: darkText),
      titleTextStyle: TextStyle(
          color: darkText, fontSize: 18, fontWeight: FontWeight.w600),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: darkAccent,
        foregroundColor: darkTextUser,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15.0),
        ),
        padding: const EdgeInsets.symmetric(vertical: 16),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: darkPrimary,
        contentPadding:
        const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        hintStyle: const TextStyle(color: darkTextSecondary)),
  );

  // Get the appropriate theme data
  ThemeData get themeData => isDark ? darkTheme : lightTheme;
}