import 'package:flutter/material.dart';

/// Fondasi visual Resep Nusantara dari dokumen design system.
///
/// Font Playfair Display dan Outfit belum disertakan sebagai file font di repo;
/// keluarga serif/sans-serif sistem menjadi fallback sampai asset font tersedia.
class AppTheme {
  static const Color primary = Color(0xFF522531);
  static const Color primaryContainer = Color(0xFF6D3B47);
  static const Color secondary = Color(0xFF845400);
  static const Color secondaryContainer = Color(0xFFFEB64F);
  static const Color tertiary = Color(0xFF133B1F);
  static const Color background = Color(0xFFFCF8F9);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceContainer = Color(0xFFF6F3F4);
  static const Color outline = Color(0xFFD5C2C4);
  static const Color onSurface = Color(0xFF1B1B1C);

  static const _heading = TextStyle(
    fontFamily: 'Playfair Display',
    fontFamilyFallback: ['serif'],
    fontWeight: FontWeight.w700,
    color: onSurface,
  );

  static const _body = TextStyle(
    fontFamily: 'Outfit',
    fontFamilyFallback: ['sans-serif'],
    color: onSurface,
  );

  static ThemeData get light {
    final colors =
        ColorScheme.fromSeed(
          seedColor: primary,
          brightness: Brightness.light,
        ).copyWith(
          primary: primary,
          onPrimary: Colors.white,
          primaryContainer: primaryContainer,
          onPrimaryContainer: const Color(0xFFEBA8B5),
          secondary: secondary,
          onSecondary: Colors.white,
          secondaryContainer: secondaryContainer,
          onSecondaryContainer: const Color(0xFF714800),
          tertiary: tertiary,
          onTertiary: Colors.white,
          surface: background,
          onSurface: onSurface,
          surfaceContainerLowest: surface,
          surfaceContainerLow: surfaceContainer,
          outline: const Color(0xFF837375),
          outlineVariant: outline,
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colors,
      scaffoldBackgroundColor: background,
      textTheme: TextTheme(
        displayLarge: _heading.copyWith(fontSize: 28, height: 1.21),
        headlineLarge: _heading.copyWith(fontSize: 24, height: 1.25),
        headlineMedium: _heading.copyWith(fontSize: 20, height: 1.3),
        titleLarge: _body.copyWith(fontSize: 18, fontWeight: FontWeight.w600),
        titleMedium: _body.copyWith(fontSize: 15, fontWeight: FontWeight.w600),
        bodyLarge: _body.copyWith(fontSize: 16, height: 1.5),
        bodyMedium: _body.copyWith(fontSize: 14, height: 1.43),
        bodySmall: _body.copyWith(fontSize: 12, height: 1.33),
        labelLarge: _body.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
        labelMedium: _body.copyWith(fontSize: 12, fontWeight: FontWeight.w600),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceContainer,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: const BorderSide(color: outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: const BorderSide(color: outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: const BorderSide(color: primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: const BorderSide(color: Color(0xFFBA1A1A)),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: const BorderSide(color: Color(0xFFBA1A1A), width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          shape: const StadiumBorder(),
          textStyle: _body.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(46),
          foregroundColor: onSurface,
          backgroundColor: surfaceContainer,
          side: const BorderSide(color: outline),
          shape: const StadiumBorder(),
          textStyle: _body.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }

  static ThemeData get dark {
    final colors =
        ColorScheme.fromSeed(
          seedColor: const Color(0xFFF9B4C2),
          brightness: Brightness.dark,
        ).copyWith(
          primary: const Color(0xFFF9B4C2),
          onPrimary: const Color(0xFF4F222E),
          primaryContainer: primaryContainer,
          secondary: const Color(0xFFFFB958),
          tertiary: const Color(0xFFA5D1AA),
          surface: const Color(0xFF131314),
          onSurface: const Color(0xFFE4E2E3),
          outlineVariant: const Color(0xFF514346),
        );
    return ThemeData(
      useMaterial3: true,
      colorScheme: colors,
      scaffoldBackgroundColor: colors.surface,
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontFamily: 'Playfair Display',
          fontFamilyFallback: ['serif'],
          fontWeight: FontWeight.w700,
          fontSize: 28,
        ),
        headlineLarge: TextStyle(
          fontFamily: 'Playfair Display',
          fontFamilyFallback: ['serif'],
          fontWeight: FontWeight.w700,
          fontSize: 24,
        ),
        bodyLarge: TextStyle(
          fontFamily: 'Outfit',
          fontFamilyFallback: ['sans-serif'],
          fontSize: 16,
        ),
        bodyMedium: TextStyle(
          fontFamily: 'Outfit',
          fontFamilyFallback: ['sans-serif'],
          fontSize: 14,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          foregroundColor: colors.onPrimary,
          shape: const StadiumBorder(),
          textStyle: _body.copyWith(
            color: colors.onPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(46),
          foregroundColor: colors.onSurface,
          backgroundColor: const Color(0xFF232021),
          side: BorderSide(color: colors.outlineVariant),
          shape: const StadiumBorder(),
          textStyle: _body.copyWith(
            color: colors.onSurface,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colors.primary,
          textStyle: _body.copyWith(
            color: colors.primary,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
