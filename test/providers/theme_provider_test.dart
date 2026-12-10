import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:resep_nusantara/providers/theme_provider.dart';
import 'package:resep_nusantara/services/theme_preferences_service.dart';

void main() {
  test('uses light theme by default', () async {
    final preferences = FakeThemePreferences();
    final provider = ThemeProvider(preferences);

    await provider.load();

    expect(provider.isDark, isFalse);
    expect(provider.themeMode, ThemeMode.light);
  });

  test('toggles and persists dark theme', () async {
    final preferences = FakeThemePreferences();
    final provider = ThemeProvider(preferences);
    await provider.load();

    await provider.toggleTheme();

    expect(provider.isDark, isTrue);
    expect(provider.themeMode, ThemeMode.dark);
    expect(preferences.savedValue, isTrue);
  });

  test('loads the previously saved dark theme', () async {
    final preferences = FakeThemePreferences()..storedValue = true;
    final provider = ThemeProvider(preferences);

    await provider.load();

    expect(provider.themeMode, ThemeMode.dark);
  });
}

class FakeThemePreferences implements ThemePreferencesDataSource {
  bool storedValue = false;
  bool? savedValue;

  @override
  Future<bool> loadDarkMode() async => storedValue;

  @override
  Future<void> saveDarkMode(bool isDark) async {
    savedValue = isDark;
    storedValue = isDark;
  }
}
