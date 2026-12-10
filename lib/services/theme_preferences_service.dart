import 'package:shared_preferences/shared_preferences.dart';

abstract interface class ThemePreferencesDataSource {
  Future<bool> loadDarkMode();

  Future<void> saveDarkMode(bool isDark);
}

class ThemePreferencesService implements ThemePreferencesDataSource {
  static const _darkModeKey = 'theme_dark_mode';

  @override
  Future<bool> loadDarkMode() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getBool(_darkModeKey) ?? false;
  }

  @override
  Future<void> saveDarkMode(bool isDark) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_darkModeKey, isDark);
  }
}
