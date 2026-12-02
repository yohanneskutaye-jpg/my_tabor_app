// ============================================================
// app_theme.dart — Tabor App Theme
// ============================================================
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class TaborTheme {
  static const Color primary      = Color(0xFF1E2A6E);
  static const Color primaryLight = Color(0xFF2E3F9E);
  static const Color accent       = Color(0xFFD4AF37);
  static const Color background   = Color(0xFFF5F6FA);
  static const Color surface      = Color(0xFFFFFFFF);
  static const Color textDark     = Color(0xFF1A1D2E);
  static const Color textMed      = Color(0xFF4A4F6A);
  static const Color textLight    = Color(0xFF9EA3BF);
  static const Color success      = Color(0xFF2DB67A);
  static const Color error        = Color(0xFFE53935);
  static const Color cardBg       = Color(0xFFFFFFFF);

  static ThemeData get theme => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primary,
          primary: primary,
          secondary: accent,
          surface: surface,
        ),
        scaffoldBackgroundColor: background,
        textTheme: GoogleFonts.nunitoTextTheme().copyWith(
          displayLarge: GoogleFonts.playfairDisplay(
              color: textDark, fontWeight: FontWeight.w700),
          displayMedium: GoogleFonts.playfairDisplay(
              color: textDark, fontWeight: FontWeight.w600),
          titleLarge: GoogleFonts.nunito(
              color: textDark, fontWeight: FontWeight.w700, fontSize: 20),
          titleMedium: GoogleFonts.nunito(
              color: textDark, fontWeight: FontWeight.w600, fontSize: 16),
          bodyLarge:  GoogleFonts.nunito(color: textMed, fontSize: 15),
          bodyMedium: GoogleFonts.nunito(color: textMed, fontSize: 13),
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
          titleTextStyle: GoogleFonts.playfairDisplay(
              color: Colors.white, fontSize: 20, fontWeight: FontWeight.w600),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14)),
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
            textStyle: GoogleFonts.nunito(
                fontWeight: FontWeight.w700, fontSize: 16),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: Colors.grey.shade200)),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: Colors.grey.shade200)),
          focusedBorder: const OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(14)),
              borderSide: BorderSide(color: primary, width: 2)),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
        cardTheme: CardThemeData(
          color: cardBg,
          elevation: 0,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18)),
        ),
      );
}
