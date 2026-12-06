import 'package:flutter/material.dart';

/// Tema awal. TODO (B): sesuaikan palet dan tipografi dengan mockup.
class AppTheme {
  static const Color _seed = Color(0xFFB5451B);

  static ThemeData get light => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: _seed),
      );

  static ThemeData get dark => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _seed,
          brightness: Brightness.dark,
        ),
      );
}
