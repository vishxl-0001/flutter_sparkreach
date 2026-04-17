import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Brand Colors
  static const Color primaryGreen = Color(0xFF00E676);
  static const Color primaryTeal = Color(0xFF00897B);
  static const Color electricBlue = Color(0xFF00B0FF);
  static const Color darkSlate = Color(0xFF0D1B2A);
  static const Color darkSurface = Color(0xFF112233);
  static const Color darkCard = Color(0xFF162840);
  static const Color darkBorder = Color(0xFF1E3A52);
  static const Color textPrimary = Color(0xFFE8F5FF);
  static const Color textSecondary = Color(0xFF8BAFC7);
  static const Color errorRed = Color(0xFFFF5252);
  static const Color warningAmber = Color(0xFFFFAB40);
  static const Color successGreen = Color(0xFF69F0AE);

  // Light Mode Colors
  static const Color lightBackground = Color(0xFFF0F9F7);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xFFF5FFFE);
  static const Color lightTextPrimary = Color(0xFF0D1B2A);
  static const Color lightTextSecondary = Color(0xFF4A7A8A);

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: darkSlate,
      colorScheme: const ColorScheme.dark(
        primary: primaryGreen,
        secondary: primaryTeal,
        tertiary: electricBlue,
        surface: darkSurface,
        error: errorRed,
        onPrimary: darkSlate,
        onSecondary: textPrimary,
        onSurface: textPrimary,
      ),
      textTheme: _buildTextTheme(textPrimary, textSecondary),
      appBarTheme: _buildAppBarTheme(darkSurface, textPrimary),
      cardTheme: _buildCardTheme(darkCard, darkBorder),
      elevatedButtonTheme: _buildElevatedButtonTheme(),
      outlinedButtonTheme: _buildOutlinedButtonTheme(darkBorder),
      inputDecorationTheme:
          _buildInputDecorationTheme(darkCard, darkBorder, textSecondary),
      bottomNavigationBarTheme:
          _buildBottomNavTheme(darkSurface, primaryGreen, textSecondary),
      dividerTheme: const DividerThemeData(color: darkBorder, thickness: 1),
      iconTheme: const IconThemeData(color: textSecondary),
      chipTheme: _buildChipTheme(darkCard, primaryGreen),
      snackBarTheme: _buildSnackBarTheme(darkCard),
      dialogTheme: _buildDialogTheme(darkCard),
    );
  }

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: lightBackground,
      colorScheme: const ColorScheme.light(
        primary: primaryTeal,
        secondary: primaryGreen,
        tertiary: electricBlue,
        error: errorRed,
        onSecondary: darkSlate,
        onSurface: lightTextPrimary,
      ),
      textTheme: _buildTextTheme(lightTextPrimary, lightTextSecondary),
      appBarTheme: _buildAppBarTheme(lightSurface, lightTextPrimary),
      cardTheme: _buildCardTheme(lightCard, const Color(0xFFD0EDE9)),
      elevatedButtonTheme: _buildElevatedButtonTheme(),
      outlinedButtonTheme: _buildOutlinedButtonTheme(const Color(0xFFD0EDE9)),
      inputDecorationTheme: _buildInputDecorationTheme(
          lightCard, const Color(0xFFD0EDE9), lightTextSecondary),
      bottomNavigationBarTheme:
          _buildBottomNavTheme(lightSurface, primaryTeal, lightTextSecondary),
      dividerTheme:
          const DividerThemeData(color: Color(0xFFD0EDE9), thickness: 1),
      iconTheme: const IconThemeData(color: lightTextSecondary),
      chipTheme: _buildChipTheme(lightCard, primaryTeal),
      snackBarTheme: _buildSnackBarTheme(lightTextPrimary),
      dialogTheme: _buildDialogTheme(lightSurface),
    );
  }

  static TextTheme _buildTextTheme(Color primary, Color secondary) {
    return TextTheme(
      displayLarge: GoogleFonts.spaceGrotesk(
        fontSize: 57,
        fontWeight: FontWeight.w700,
        color: primary,
        letterSpacing: -2,
      ),
      displayMedium: GoogleFonts.spaceGrotesk(
        fontSize: 45,
        fontWeight: FontWeight.w700,
        color: primary,
        letterSpacing: -1,
      ),
      displaySmall: GoogleFonts.spaceGrotesk(
        fontSize: 36,
        fontWeight: FontWeight.w600,
        color: primary,
      ),
      headlineLarge: GoogleFonts.spaceGrotesk(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        color: primary,
      ),
      headlineMedium: GoogleFonts.spaceGrotesk(
        fontSize: 28,
        fontWeight: FontWeight.w600,
        color: primary,
      ),
      headlineSmall: GoogleFonts.spaceGrotesk(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        color: primary,
      ),
      titleLarge: GoogleFonts.spaceGrotesk(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: primary,
      ),
      titleMedium: GoogleFonts.spaceGrotesk(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        color: primary,
        letterSpacing: 0.15,
      ),
      titleSmall: GoogleFonts.spaceGrotesk(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: primary,
        letterSpacing: 0.1,
      ),
      bodyLarge: GoogleFonts.inter(
          fontSize: 16, fontWeight: FontWeight.w400, color: primary),
      bodyMedium: GoogleFonts.inter(
          fontSize: 14, fontWeight: FontWeight.w400, color: primary),
      bodySmall: GoogleFonts.inter(
          fontSize: 12, fontWeight: FontWeight.w400, color: secondary),
      labelLarge: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: primary,
          letterSpacing: 0.5),
      labelMedium: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: secondary,
          letterSpacing: 0.5),
      labelSmall: GoogleFonts.inter(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: secondary,
          letterSpacing: 0.5),
    );
  }

  static AppBarTheme _buildAppBarTheme(Color bg, Color fg) => AppBarTheme(
        backgroundColor: bg,
        foregroundColor: fg,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.spaceGrotesk(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      );

  static CardThemeData _buildCardTheme(Color cardColor, Color borderColor) {
    return CardThemeData(
      color: cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: borderColor),
      ),
    );
  }

  static ElevatedButtonThemeData _buildElevatedButtonTheme() =>
      ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryGreen,
          foregroundColor: darkSlate,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: GoogleFonts.spaceGrotesk(
              fontSize: 15, fontWeight: FontWeight.w700),
        ),
      );

  static OutlinedButtonThemeData _buildOutlinedButtonTheme(Color border) =>
      OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryGreen,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          side: BorderSide(color: border, width: 1.5),
          textStyle: GoogleFonts.spaceGrotesk(
              fontSize: 15, fontWeight: FontWeight.w600),
        ),
      );

  static const LinearGradient tealGradient = LinearGradient(
    colors: [Color(0xFF00BCD4), Color(0xFF00897B)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static InputDecorationTheme _buildInputDecorationTheme(
          Color fill, Color border, Color hint) =>
      InputDecorationTheme(
        filled: true,
        fillColor: fill,
        hintStyle: GoogleFonts.inter(color: hint, fontSize: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primaryGreen, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: errorRed),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      );

  static BottomNavigationBarThemeData _buildBottomNavTheme(
          Color bg, Color selected, Color unselected) =>
      BottomNavigationBarThemeData(
        backgroundColor: bg,
        selectedItemColor: selected,
        unselectedItemColor: unselected,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        selectedLabelStyle:
            GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600),
        unselectedLabelStyle:
            GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w400),
      );

  static ChipThemeData _buildChipTheme(Color bg, Color selected) =>
      ChipThemeData(
        backgroundColor: bg,
        selectedColor: selected.withOpacity(0.2),
        labelStyle:
            GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w500),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        side: BorderSide.none,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      );

  static SnackBarThemeData _buildSnackBarTheme(Color bg) => SnackBarThemeData(
        backgroundColor: bg,
        contentTextStyle:
            GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        behavior: SnackBarBehavior.floating,
      );

  static DialogThemeData _buildDialogTheme(Color surface) {
    return DialogThemeData(
      backgroundColor: surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
    );
  }
}

// Gradient helpers
class SparkGradients {
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [AppTheme.primaryGreen, AppTheme.electricBlue],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient darkBackgroundGradient = LinearGradient(
    colors: [AppTheme.darkSlate, Color(0xFF0A2540)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient hostGradient = LinearGradient(
    colors: [AppTheme.primaryTeal, Color(0xFF00695C)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient riderGradient = LinearGradient(
    colors: [AppTheme.electricBlue, Color(0xFF0077CC)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cardGlowGradient = LinearGradient(
    colors: [Color(0x2000E676), Color(0x0000B0FF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
