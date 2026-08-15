import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

class ThemeProvider extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.system;
  double _fontScale = 1.0;

  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  double get fontScale => _fontScale;

  ThemeProvider() {
    _loadFromHive();
  }

  void _loadFromHive() {
    try {
      final box = Hive.box('settings');
      final saved = box.get('themeMode', defaultValue: 'system') as String;
      _themeMode = _modeFromString(saved);
      _fontScale = (box.get('fontScale', defaultValue: 1.0) as num).toDouble();
    } catch (_) {}
  }

  ThemeMode _modeFromString(String value) {
    switch (value) {
      case 'dark':   return ThemeMode.dark;
      case 'light':  return ThemeMode.light;
      default:       return ThemeMode.system;
    }
  }

  String _modeToString(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.dark:   return 'dark';
      case ThemeMode.light:  return 'light';
      default:               return 'system';
    }
  }

  /// تغيير الوضع مع الحفظ التلقائي في Hive
  void setThemeMode(ThemeMode mode) {
    _themeMode = mode;
    try {
      Hive.box('settings').put('themeMode', _modeToString(mode));
    } catch (_) {}
    notifyListeners();
  }

  /// للتوافق مع الكود القديم (toggle بين dark/light فقط)
  void toggleTheme(bool isOn) {
    setThemeMode(isOn ? ThemeMode.dark : ThemeMode.light);
  }

  void setFontScale(double scale) {
    // Clamp between 0.8 and 1.4
    _fontScale = scale.clamp(0.8, 1.4);
    try {
      Hive.box('settings').put('fontScale', _fontScale);
    } catch (_) {}
    notifyListeners();
  }
}