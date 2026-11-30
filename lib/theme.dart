import 'package:flutter/material.dart';

/// Brand palette: a calm sunset over the water.
class Palette {
  static const cream = Color(0xFFFBE0C3); // backgrounds
  static const peach = Color(0xFFFFBB98); // highlights, selected items
  static const slate = Color(0xFF7D8E95); // outlines, secondary text
  static const deep = Color(0xFF344648); // primary buttons, main text

  // Lighter and darker shades used for cards and readable text.
  static const creamLight = Color(0xFFFFF4E8);
  static const peachDark = Color(0xFF8A4A2C);
  static const slateLight = Color(0xFFDCE3E6);
}

/// App theme from the brand palette. The winter variant (Remote Config, #16)
/// swaps the warm peach for cool slate tones.
class AppTheme {
  static ThemeData light({bool winter = false}) {
    final accent = winter ? Palette.slateLight : Palette.peach;
    final background = winter ? const Color(0xFFEFF3F5) : Palette.cream;
    final card = winter ? Colors.white : Palette.creamLight;

    final scheme = ColorScheme(
      brightness: Brightness.light,
      primary: Palette.deep,
      onPrimary: Colors.white,
      primaryContainer: accent,
      onPrimaryContainer: Palette.deep,
      secondary: winter ? Palette.slate : Palette.peachDark,
      onSecondary: Colors.white,
      secondaryContainer: accent,
      onSecondaryContainer: Palette.deep,
      tertiary: Palette.slate,
      onTertiary: Colors.white,
      error: const Color(0xFFB3261E),
      onError: Colors.white,
      errorContainer: const Color(0xFFF9DEDC),
      onErrorContainer: const Color(0xFF410E0B),
      surface: background,
      onSurface: Palette.deep,
      onSurfaceVariant: const Color(0xFF4E5E63),
      surfaceContainerLowest: card,
      surfaceContainerLow: card,
      surfaceContainer: card,
      surfaceContainerHigh: card,
      surfaceContainerHighest: winter ? Palette.slateLight : const Color(0xFFF6D3B2),
      outline: Palette.slate,
      outlineVariant: winter ? Palette.slateLight : const Color(0xFFE8C9AA),
    );

    return ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      scaffoldBackgroundColor: background,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: Palette.deep,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: card,
        indicatorColor: accent,
      ),
      chipTheme: ChipThemeData(
        selectedColor: accent,
        side: BorderSide(color: scheme.outlineVariant),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: card,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Palette.slate),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          backgroundColor: Palette.deep,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: Palette.deep,
          side: const BorderSide(color: Palette.slate),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: Palette.peach,
        foregroundColor: Palette.deep,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: Palette.deep,
        linearTrackColor: scheme.outlineVariant,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: Palette.deep,
        thumbColor: Palette.deep,
        inactiveTrackColor: scheme.outlineVariant,
      ),
    );
  }
}
