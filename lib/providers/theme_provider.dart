import 'package:flutter/material.dart';

import '../services/theme_preferences_service.dart';

class ThemeProvider extends ChangeNotifier {
  ThemeProvider(this._preferences);

  final ThemePreferencesDataSource _preferences;

  bool _isDark = false;
  bool _initialized = false;
  double _recipeTextScale = 1;

  bool get isDark => _isDark;
  bool get initialized => _initialized;
  ThemeMode get themeMode => _isDark ? ThemeMode.dark : ThemeMode.light;
  double get recipeTextScale => _recipeTextScale;

  void setRecipeTextScale(double scale) {
    if (_recipeTextScale == scale) return;
    _recipeTextScale = scale.clamp(0.9, 1.15).toDouble();
    notifyListeners();
  }

  Future<void> load() async {
    if (_initialized) return;
    _isDark = await _preferences.loadDarkMode();
    _initialized = true;
    notifyListeners();
  }

  Future<void> toggleTheme() => setDarkMode(!_isDark);

  Future<void> setDarkMode(bool value) async {
    if (_isDark == value) return;
    _isDark = value;
    notifyListeners();
    await _preferences.saveDarkMode(value);
  }
}
