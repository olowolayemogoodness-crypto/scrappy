import 'package:flutter/material.dart';
const accents = <String, int>{
  'Orange': 0xFFEA580C,
  'Blue': 0xFF2563EB,
  'Green': 0xFF059669,
  'Purple': 0xFF7C3AED,
  'Pink': 0xFFDB2777,
};
ThemeData buildTheme(Color seed, Brightness brightness) {
  final light = brightness == Brightness.light;
  final scheme = ColorScheme.fromSeed(seedColor: seed, brightness: brightness);
  final bg = light ? const Color(0xFFF7F5F2) : scheme.surface;
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: bg,
    appBarTheme: AppBarTheme(backgroundColor: bg, scrolledUnderElevation: 0),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}

extension Look on BuildContext{
  ColorScheme get cs => Theme.of(this).colorScheme;
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get card => isDark ? cs.surfaceContainerHigh : Colors.white;
  Color get line => isDark ? cs.outlineVariant.withValues(alpha: 0.5) : const Color(0xFFE7E5E4);
  Color get muted => cs.onSurfaceVariant;
}