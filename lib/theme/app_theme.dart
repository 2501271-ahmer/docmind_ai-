import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Single source of truth for all colors, spacing, radii, and typography.
class AppTheme {
  AppTheme._();

  // --- Core Palette ---
  static const Color background = Color(0xFF0B0908);
  static const Color surface = Color(0xFF151110);
  static const Color surfaceRaised = Color(0xFF1C1714);
  static const Color border = Color(0xFF2A221D);

  static const Color primary = Color(0xFFFF7A1A);
  static const Color gradientStart = Color(0xFFFFB05A);
  static const Color gradientEnd = Color(0xFFF97316);
  static const Color onPrimary = Color(0xFF1A0F05);

  static const Color textPrimary = Color(0xFFF5EFEA);
  static const Color textMuted = Color(0xFFA89C93);

  static const Color success = Color(0xFF22C55E);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);
  static const Color info = Color(0xFF3B82F6);

  // --- Backward-compatible aliases for existing widgets ---
  static const Color primaryOrange = primary;
  static const Color secondaryAmber = gradientStart;
  static const Color glassSurface = surface;
  static const Color glassBorder = border;
  static const Color glassBorderHover = primary;
  static const Color orangeGlow = Color(0x26FF7A1A);
  static const Color textSecondary = textMuted;

  // --- File-type colors ---
  static const Color pdfColor = error;
  static const Color docxColor = info;
  static const Color xlsxColor = success;
  static const Color pptxColor = primary;
  static const Color csvColor = Color(0xFF14B8A6);
  static const Color defaultFileColor = warning;

  static Color fileTypeColor(String ext) {
    switch (ext.toLowerCase()) {
      case 'pdf':
        return pdfColor;
      case 'docx':
      case 'doc':
        return docxColor;
      case 'xlsx':
      case 'xls':
        return xlsxColor;
      case 'pptx':
      case 'ppt':
        return pptxColor;
      case 'csv':
        return csvColor;
      default:
        return defaultFileColor;
    }
  }

  // --- Gradients ---
  static const LinearGradient orangeGradient = LinearGradient(
    colors: [gradientStart, gradientEnd],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const RadialGradient topRightGlow = RadialGradient(
    center: Alignment(0.9, -0.9),
    radius: 1.0,
    colors: [
      Color(0x1AFF7A1A),
      Color(0x05FF7A1A),
      Colors.transparent,
    ],
  );

  // --- Spacing Scale (4, 8, 12, 16, 24, 32) ---
  static const double space4 = 4;
  static const double space8 = 8;
  static const double space12 = 12;
  static const double space16 = 16;
  static const double space24 = 24;
  static const double space32 = 32;

  static const double spaceXs = space4;
  static const double spaceSm = space8;
  static const double spaceMd = space16;
  static const double spaceLg = space24;
  static const double spaceXl = space32;
  static const double maxContentWidth = 1100;

  // --- Radius Scale (8, 12, 16, 24, pill) ---
  static const double radius8 = 8;
  static const double radius12 = 12;
  static const double radius16 = 16;
  static const double radius24 = 24;
  static const double radiusPill = 999;

  static const double radiusSm = radius8;
  static const double radiusMd = radius12;
  static const double radiusLg = radius16;

  static const Duration animFast = Duration(milliseconds: 200);
  static const Duration animNormal = Duration(milliseconds: 280);

  // --- Typography (Inter via google_fonts) ---
  static TextStyle get display => GoogleFonts.inter(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        color: textPrimary,
        letterSpacing: -0.5,
      );

  static TextStyle get title => GoogleFonts.inter(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: textPrimary,
      );

  static TextStyle get subtitle => GoogleFonts.inter(
        fontSize: 15,
        fontWeight: FontWeight.w500,
        color: textMuted,
      );

  static TextStyle get body => GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.5,
        color: textPrimary,
      );

  static TextStyle get label => GoogleFonts.inter(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: textPrimary,
      );

  static TextStyle get caption => GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: textMuted,
      );

  static TextStyle get headingLarge => display;
  static TextStyle get headingMedium => title;
  static TextStyle get bodyMuted => body.copyWith(color: textMuted);

  // --- ThemeData with Component Themes ---
  static ThemeData get darkTheme => ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: background,
        fontFamily: GoogleFonts.inter().fontFamily,
        colorScheme: const ColorScheme.dark(
          primary: primary,
          secondary: gradientStart,
          surface: surface,
          onPrimary: onPrimary,
          onSurface: textPrimary,
          error: error,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: primary,
            foregroundColor: onPrimary,
            minimumSize: const Size(48, 44),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radius12),
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: surface,
          hintStyle: bodyMuted,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(radius12),
            borderSide: const BorderSide(color: border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(radius12),
            borderSide: const BorderSide(color: border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(radius12),
            borderSide: const BorderSide(color: primary),
          ),
        ),
        chipTheme: ChipThemeData(
          backgroundColor: surface,
          selectedColor: primary,
          side: const BorderSide(color: border),
          labelStyle: label,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusPill),
          ),
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: surfaceRaised,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius16),
            side: const BorderSide(color: border),
          ),
        ),
        tooltipTheme: TooltipThemeData(
          decoration: BoxDecoration(
            color: surfaceRaised,
            borderRadius: BorderRadius.circular(radius8),
            border: Border.all(color: border),
          ),
          textStyle: caption.copyWith(color: textPrimary),
        ),
        popupMenuTheme: PopupMenuThemeData(
          color: surfaceRaised,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius12),
            side: const BorderSide(color: border),
          ),
        ),
        snackBarTheme: SnackBarThemeData(
          backgroundColor: surfaceRaised,
          contentTextStyle: body,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius12),
            side: const BorderSide(color: border),
          ),
        ),
        dropdownMenuTheme: DropdownMenuThemeData(
          menuStyle: MenuStyle(
            backgroundColor: WidgetStatePropertyAll(surfaceRaised),
          ),
        ),
        useMaterial3: true,
      );
}
