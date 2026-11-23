import 'package:flutter/material.dart';

abstract final class Palette {
  static const violet = Color(0xFFA78BFA);
  static const purple = Color(0xFF8053F4);
  static const mint = Color(0xFF6EE7B7);
  static const rose = Color(0xFFFB8EA3);
  static const midnight = Color(0xFF100E1A);
  static const panel = Color(0xFF1A1728);
  static const muted = Color(0xFFA19BAF);
}

abstract final class AppTheme {
  static ThemeData build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: Palette.purple,
      brightness: brightness,
      primary: dark ? Palette.violet : const Color(0xFF6F3DD5),
      surface: dark ? Palette.panel : const Color(0xFFFFFFFF),
    );
    final base = ThemeData(
      fontFamily: 'MoneyMindSans',
      useMaterial3: true,
      colorScheme: scheme,
      brightness: brightness,
    );
    return base.copyWith(
      scaffoldBackgroundColor: dark
          ? Palette.midnight
          : const Color(0xFFF5F3FA),
      textTheme: base.textTheme.apply(
        fontFamily: 'MoneyMindSans',
        bodyColor: dark ? const Color(0xFFF4F0FF) : const Color(0xFF211B35),
        displayColor: dark ? const Color(0xFFF4F0FF) : const Color(0xFF211B35),
      ),
      dividerColor: dark ? const Color(0xFF302B41) : const Color(0xFFE4DFEE),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(
            color: dark ? const Color(0xFF302B41) : const Color(0xFFE4DFEE),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? const Color(0xFF211D32) : const Color(0xFFF2EEF9),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: .4),
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 18,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: Palette.purple,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 17),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontFamily: 'MoneyMindSans',
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 17),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: Palette.purple.withValues(alpha: .2),
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: dark ? Palette.midnight : const Color(0xFFF5F3FA),
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        elevation: 0,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
