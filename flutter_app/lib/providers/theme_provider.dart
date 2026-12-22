import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_themes.dart';

class ThemeProvider extends ChangeNotifier {
  static const _presetKey = 'theme_preset';
  static const _modeKey = 'theme_mode';

  AppThemePreset _preset = AppThemePreset.freshHarvest;
  ThemeMode _themeMode = ThemeMode.system;

  AppThemePreset get preset => _preset;
  ThemeMode get themeMode => _themeMode;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final savedPreset = prefs.getString(_presetKey);
    if (savedPreset != null) {
      _preset = AppThemePreset.values.firstWhere(
        (p) => p.name == savedPreset,
        orElse: () => AppThemePreset.freshHarvest,
      );
    }

    final savedMode = prefs.getString(_modeKey);
    if (savedMode != null) {
      _themeMode = ThemeMode.values.firstWhere(
        (m) => m.name == savedMode,
        orElse: () => ThemeMode.system,
      );
    }
    notifyListeners();
  }

  Future<void> setPreset(AppThemePreset preset) async {
    if (_preset == preset) return;
    _preset = preset;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_presetKey, preset.name);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_modeKey, mode.name);
  }
}
