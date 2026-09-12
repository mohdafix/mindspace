import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mindspace/core/theme/app_theme.dart';

import 'package:mindspace/core/providers/shared_preferences_provider.dart';

final themeModeProvider = StateNotifierProvider<ThemeModeNotifier, ThemeModeOption>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return ThemeModeNotifier(prefs);
});

class ThemeModeNotifier extends StateNotifier<ThemeModeOption> {
  final SharedPreferences _prefs;
  static const _key = 'theme_mode';

  ThemeModeNotifier(this._prefs) : super(_loadFromPrefs(_prefs));

  static ThemeModeOption _loadFromPrefs(SharedPreferences prefs) {
    final value = prefs.getString(_key);
    if (value != null) {
      return ThemeModeOption.values.firstWhere(
        (e) => e.name == value,
        orElse: () => ThemeModeOption.dark,
      );
    }
    return ThemeModeOption.dark; // Default to dark theme as requested
  }

  void setThemeMode(ThemeModeOption mode) {
    state = mode;
    _prefs.setString(_key, mode.name);
  }
}

final themeColorProvider = StateNotifierProvider<ThemeColorNotifier, ThemeColorOption>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return ThemeColorNotifier(prefs);
});

class ThemeColorNotifier extends StateNotifier<ThemeColorOption> {
  final SharedPreferences _prefs;
  static const _key = 'theme_color';

  ThemeColorNotifier(this._prefs) : super(_loadFromPrefs(_prefs));

  static ThemeColorOption _loadFromPrefs(SharedPreferences prefs) {
    final value = prefs.getString(_key);
    if (value != null) {
      return ThemeColorOption.values.firstWhere(
        (e) => e.name == value,
        orElse: () => ThemeColorOption.purple,
      );
    }
    return ThemeColorOption.purple; // Default to purple accent
  }

  void setThemeColor(ThemeColorOption color) {
    state = color;
    _prefs.setString(_key, color.name);
  }
}
