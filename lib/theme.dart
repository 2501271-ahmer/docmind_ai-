import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _kThemeKey = 'theme_mode';
const _kAccentKey = 'theme_accent';

const List<(String, Color)> kThemePresets = [
  ('Orange', Color(0xFFF97316)),
  ('Cyan', Color(0xFF06B6D4)),
  ('Purple', Color(0xFF8B5CF6)),
  ('Emerald', Color(0xFF10B981)),
  ('Rose', Color(0xFFF43F5E)),
  ('Amber', Color(0xFFF59E0B)),
];

Color fileTypeColor(String ext) {
  switch (ext.toLowerCase()) {
    case 'pdf':
      return const Color(0xFFEF4444);
    case 'docx':
    case 'doc':
      return const Color(0xFF3B82F6);
    case 'xlsx':
    case 'xls':
      return const Color(0xFF22C55E);
    case 'pptx':
    case 'ppt':
      return const Color(0xFFF97316);
    case 'csv':
      return const Color(0xFF14B8A6);
    default:
      return const Color(0xFFF59E0B);
  }
}

class AppColors {
  final bool isDark;
  final Color bg;
  final Color card;
  final Color border;
  final Color text;
  final Color muted;
  final Color primary;
  final Color primaryStart;
  final Color primaryEnd;
  final Color onOrange;
  final Color success;
  final Color error;
  final Color warning;
  final Color glow;
  final List<BoxShadow> cardShadow;

  const AppColors({
    required this.isDark,
    required this.bg,
    required this.card,
    required this.border,
    required this.text,
    required this.muted,
    required this.primary,
    required this.primaryStart,
    required this.primaryEnd,
    required this.onOrange,
    required this.success,
    required this.error,
    required this.warning,
    required this.glow,
    required this.cardShadow,
  });

  LinearGradient get primaryGradient => LinearGradient(
        colors: [primaryStart, primaryEnd],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  static const dark = AppColors(
    isDark: true,
    bg: Color(0xFF0F0A07),
    card: Color(0xFF1C1511),
    border: Color(0xFF3A2A1E),
    text: Color(0xFFF5EDE6),
    muted: Color(0xFFA8998C),
    primary: Color(0xFFF97316),
    primaryStart: Color(0xFFFFB45A),
    primaryEnd: Color(0xFFF97316),
    onOrange: Color(0xFF2A1405),
    success: Color(0xFF22C55E),
    error: Color(0xFFEF4444),
    warning: Color(0xFFF59E0B),
    glow: Color(0x28F97316),
    cardShadow: [],
  );

  static const light = AppColors(
    isDark: false,
    bg: Color(0xFFFFF8F1),
    card: Color(0xFFFFFFFF),
    border: Color(0xFFF1E1D2),
    text: Color(0xFF2B1B12),
    muted: Color(0xFF7A6657),
    primary: Color(0xFFF97316),
    primaryStart: Color(0xFFFFA94D),
    primaryEnd: Color(0xFFF97316),
    onOrange: Color(0xFF2A1405),
    success: Color(0xFF16A34A),
    error: Color(0xFFDC2626),
    warning: Color(0xFFD97706),
    glow: Color(0x18FFA94D),
    cardShadow: [
      BoxShadow(color: Color(0x1FF97316), blurRadius: 16, offset: Offset(0, 6)),
    ],
  );

  static AppColors forAccent(bool isDark, Color accent) {
    final hsl = HSLColor.fromColor(accent);
    final lightStart = hsl
        .withLightness((hsl.lightness + 0.14).clamp(0.0, 0.85))
        .toColor();
    final onAccent =
        ThemeData.estimateBrightnessForColor(accent) == Brightness.dark
            ? Colors.white
            : const Color(0xFF1A1008);

    if (isDark) {
      return AppColors(
        isDark: true,
        bg: const Color(0xFF0F0A07),
        card: const Color(0xFF1C1511),
        border: const Color(0xFF3A2A1E),
        text: const Color(0xFFF5EDE6),
        muted: const Color(0xFFA8998C),
        primary: accent,
        primaryStart: lightStart,
        primaryEnd: accent,
        onOrange: onAccent,
        success: const Color(0xFF22C55E),
        error: const Color(0xFFEF4444),
        warning: const Color(0xFFF59E0B),
        glow: accent.withValues(alpha: 0.16),
        cardShadow: const [],
      );
    }

    return AppColors(
      isDark: false,
      bg: const Color(0xFFFFF8F1),
      card: const Color(0xFFFFFFFF),
      border: const Color(0xFFF1E1D2),
      text: const Color(0xFF2B1B12),
      muted: const Color(0xFF7A6657),
      primary: accent,
      primaryStart: lightStart,
      primaryEnd: accent,
      onOrange: onAccent,
      success: const Color(0xFF16A34A),
      error: const Color(0xFFDC2626),
      warning: const Color(0xFFD97706),
      glow: accent.withValues(alpha: 0.10),
      cardShadow: [
        BoxShadow(
          color: accent.withValues(alpha: 0.12),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
      ],
    );
  }

  static AppColors of(BuildContext context) {
    final theme = Theme.of(context);
    return forAccent(
      theme.brightness == Brightness.dark,
      theme.colorScheme.primary,
    );
  }
}

ThemeData _buildTheme(AppColors c) {
  final brightness = c.isDark ? Brightness.dark : Brightness.light;
  final body = GoogleFonts.inter(fontSize: 14, color: c.text);
  final textTheme = TextTheme(
    displaySmall: GoogleFonts.poppins(fontSize: 32, fontWeight: FontWeight.w700, color: c.text),
    headlineSmall: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.w700, color: c.text),
    titleLarge: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.w600, color: c.text),
    titleMedium: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600, color: c.text),
    bodyLarge: GoogleFonts.inter(fontSize: 15, color: c.text),
    bodyMedium: body,
    bodySmall: GoogleFonts.inter(fontSize: 12, color: c.muted),
    labelLarge: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600, color: c.onOrange),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    scaffoldBackgroundColor: c.bg,
    colorScheme: ColorScheme(
      brightness: brightness,
      primary: c.primary,
      onPrimary: c.onOrange,
      secondary: c.primaryStart,
      onSecondary: c.onOrange,
      error: c.error,
      onError: Colors.white,
      surface: c.card,
      onSurface: c.text,
      outline: c.border,
    ),
    textTheme: textTheme,
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: c.text,
      titleTextStyle: textTheme.titleLarge,
    ),
    cardTheme: CardThemeData(
      color: c.card,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: c.border, width: 1),
      ),
    ),
    dividerColor: c.border,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.card,
      hintStyle: TextStyle(color: c.muted, fontSize: 14),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: c.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: c.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: c.primary, width: 1.5),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final active = states.contains(WidgetState.selected);
        return GoogleFonts.inter(
          fontSize: 12,
          fontWeight: active ? FontWeight.w600 : FontWeight.w500,
          color: active ? c.primary : c.muted,
        );
      }),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: c.card,
      contentTextStyle: GoogleFonts.inter(fontSize: 14, color: c.text),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: c.border),
      ),
      behavior: SnackBarBehavior.floating,
    ),
  );
}

ThemeData buildDarkTheme(Color accent) =>
    _buildTheme(AppColors.forAccent(true, accent));
ThemeData buildLightTheme(Color accent) =>
    _buildTheme(AppColors.forAccent(false, accent));

final ThemeData darkTheme = _buildTheme(AppColors.dark);
final ThemeData lightTheme = _buildTheme(AppColors.light);

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    _load();
    return ThemeMode.dark;
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_kThemeKey);
    if (saved == 'light') state = ThemeMode.light;
    if (saved == 'dark') state = ThemeMode.dark;
    if (saved == 'system') state = ThemeMode.system;
  }

  Future<void> setMode(ThemeMode mode) async {
    state = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kThemeKey, mode.name);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

class ThemeAccentNotifier extends Notifier<Color> {
  @override
  Color build() {
    _load();
    return const Color(0xFFF97316);
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getInt(_kAccentKey);
    if (saved != null) {
      state = Color(saved);
    }
  }

  Future<void> setAccent(Color color) async {
    state = color;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kAccentKey, color.toARGB32());
  }
}

final themeAccentProvider = NotifierProvider<ThemeAccentNotifier, Color>(
  ThemeAccentNotifier.new,
);
