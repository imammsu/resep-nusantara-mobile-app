import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/theme_provider.dart';

class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDark;
    return IconButton(
      onPressed: () => context.read<ThemeProvider>().toggleTheme(),
      tooltip: isDark ? 'Gunakan tema terang' : 'Gunakan tema gelap',
      visualDensity: compact ? VisualDensity.compact : null,
      icon: Icon(isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
    );
  }
}
