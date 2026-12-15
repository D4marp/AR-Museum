import 'package:flutter/material.dart';

const river = Color(0xff174c4d);
const paper = Color(0xffffffff);
const ink = Color(0xff192b2b);
const mist = Color(0xfff4f7f7);
const line = Color(0xffe0e8e7);
Color? _color(dynamic value) {
  if (value is! String || !RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(value)) {
    return null;
  }
  return Color(int.parse('ff${value.substring(1)}', radix: 16));
}

double contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (x > y ? x + .05 : y + .05) / (x > y ? y + .05 : x + .05);
}

// Accept a palette only as a complete, accessible unit. No theme-key business logic.
Map<String, Color>? validatedPalette(dynamic raw) {
  if (raw is! Map) return null;
  const keys = [
    'primary',
    'onPrimary',
    'background',
    'surface',
    'textPrimary',
    'textSecondary',
    'accent',
    'border',
    'error',
    'immersiveBg',
  ];
  final colors = <String, Color>{};
  for (final key in keys) {
    final value = _color(raw[key]);
    if (value == null) return null;
    colors[key] = value;
  }
  for (final pair in [
    ['primary', 'onPrimary'],
    ['background', 'textPrimary'],
    ['surface', 'textPrimary'],
    ['background', 'textSecondary'],
    ['surface', 'textSecondary'],
    ['background', 'error'],
  ]) {
    if (contrast(colors[pair[0]]!, colors[pair[1]]!) < 4.5) return null;
  }
  return colors;
}

ThemeData museumTheme([Map<String, Color>? palette]) {
  final primary = palette?['primary'] ?? river;
  final background = palette?['background'] ?? paper;
  final surface = palette?['surface'] ?? mist;
  final text = palette?['textPrimary'] ?? ink;
  final onPrimary = palette?['onPrimary'] ?? Colors.white;
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: 'PlusJakartaSans',
    colorScheme: ColorScheme.fromSeed(seedColor: primary).copyWith(
      primary: primary,
      onPrimary: palette?['onPrimary'] ?? Colors.white,
      surface: surface,
      onSurface: text,
      error: palette?['error'] ?? const Color(0xffa32c32),
    ),
    scaffoldBackgroundColor: background,
  );
  return base.copyWith(
    textTheme: base.textTheme.copyWith(
      displaySmall: TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontSize: 31,
        height: 1.22,
        fontWeight: FontWeight.w700,
        fontVariations: const [FontVariation('wght', 700)],
        letterSpacing: -0.8,
        color: text,
      ),
      headlineMedium: TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontSize: 26,
        height: 1.25,
        fontWeight: FontWeight.w700,
        fontVariations: const [FontVariation('wght', 700)],
        letterSpacing: -0.6,
        color: text,
      ),
      titleLarge: TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontSize: 19,
        height: 1.35,
        fontWeight: FontWeight.w700,
        fontVariations: const [FontVariation('wght', 700)],
        letterSpacing: -0.3,
        color: text,
      ),
      titleMedium: TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontSize: 14,
        height: 1.4,
        fontWeight: FontWeight.w600,
        fontVariations: const [FontVariation('wght', 600)],
        color: text,
      ),
      bodyLarge: TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontSize: 16,
        height: 1.5,
        color: text,
      ),
      bodyMedium: TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontSize: 14,
        height: 1.5,
        color: palette?['textSecondary'] ?? const Color(0xff5e6e6e),
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      foregroundColor: text,
      surfaceTintColor: Colors.transparent,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: background,
      selectedColor: primary,
      checkmarkColor: onPrimary,
      labelStyle: TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontSize: 13,
        color: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.selected) ? onPrimary : text,
        ),
      ),
      side: BorderSide(color: palette?['border'] ?? line),
      shape: const StadiumBorder(),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: background,
      indicatorColor: primary.withValues(alpha: .12),
      labelTextStyle: WidgetStateProperty.all(
        const TextStyle(fontFamily: 'PlusJakartaSans', fontSize: 11),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(
          fontFamily: 'PlusJakartaSans',
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surface,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: palette?['border'] ?? line),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: palette?['border'] ?? line),
      ),
    ),
    dividerColor: palette?['border'] ?? line,
  );
}
