import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Color Palette
  static const Color bgDark = Color(0xFF0A0E1A);
  static const Color bgCard = Color(0xFF111827);
  static const Color bgCardLight = Color(0xFF1C2535);
  static const Color accentCyan = Color(0xFF00E5FF);
  static const Color accentCyanDim = Color(0xFF00B0CC);
  static const Color accentGreen = Color(0xFF00E676);
  static const Color accentGreenDim = Color(0xFF00C853);
  static const Color accentRed = Color(0xFFFF1744);
  static const Color accentRedDim = Color(0xFFD50000);
  static const Color accentOrange = Color(0xFFFF9100);
  static const Color textPrimary = Color(0xFFE8F4F8);
  static const Color textSecondary = Color(0xFF8EAAB8);
  static const Color borderColor = Color(0xFF1E3040);
  static const Color disabledBg = Color(0xFF1A2030);
  static const Color disabledText = Color(0xFF3A4A5A);

  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bgDark,
      colorScheme: const ColorScheme.dark(
        primary: accentCyan,
        secondary: accentGreen,
        surface: bgCard,
        onPrimary: bgDark,
        onSecondary: bgDark,
        onSurface: textPrimary,
      ),
      textTheme: GoogleFonts.outfitTextTheme(
        const TextTheme(
          displayLarge: TextStyle(color: textPrimary),
          displayMedium: TextStyle(color: textPrimary),
          headlineLarge: TextStyle(color: textPrimary, fontWeight: FontWeight.w700),
          headlineMedium: TextStyle(color: textPrimary, fontWeight: FontWeight.w600),
          titleLarge: TextStyle(color: textPrimary, fontWeight: FontWeight.w600),
          titleMedium: TextStyle(color: textSecondary),
          bodyLarge: TextStyle(color: textPrimary),
          bodyMedium: TextStyle(color: textSecondary),
          labelLarge: TextStyle(color: textPrimary, fontWeight: FontWeight.w700, letterSpacing: 1.5),
        ),
      ),
      useMaterial3: true,
    );
  }
}
