// ============================================================
// الملف: providers/theme_provider.dart
// الوظيفة: إدارة مظهر التطبيق (فاتح/داكن) وحجم الخط
// المكانة: State Management Layer
//
// 🎯 ما الذي يديره ThemeProvider؟
//   - وضع المظهر: فاتح / داكن / تلقائي (حسب الجهاز)
//   - حجم الخط (fontScale): تكبير أو تصغير النصوص
//   - حفظ الإعدادات في Hive حتى لا تُفقد عند إغلاق التطبيق
//
// 🔍 ما هو ThemeMode في Flutter؟
//   ThemeMode.light  → مظهر فاتح دائماً
//   ThemeMode.dark   → مظهر داكن دائماً
//   ThemeMode.system → يتبع إعدادات الجهاز تلقائياً
//
// 🔗 من يستمع لـ ThemeProvider؟
//   - AllergyAssistantApp في main.dart → يُمرِّر themeMode لـ MaterialApp
//   - SettingsScreen → يعرض Switch للتبديل بين المظهرين
// ============================================================

import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

class ThemeProvider extends ChangeNotifier {
  // المظهر الافتراضي: يتبع الجهاز (system)
  ThemeMode _themeMode = ThemeMode.system;

  // حجم الخط الافتراضي: 1.0 (طبيعي)
  // 0.8 = أصغر، 1.4 = أكبر
  double _fontScale = 1.0;

  // ============================================================
  // Getters — للقراءة من خارج الـ Provider
  //
  // 🔍 isDarkMode → getter محسوب (بدون تخزين):
  //   يُرجع true فقط إذا كان المظهر dark بشكل صريح.
  //   ThemeMode.system لا يُعتبر "dark" حتى لو الجهاز على dark.
  // ============================================================
  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  double get fontScale => _fontScale;

  // ============================================================
  // Constructor — تحميل الإعدادات المحفوظة عند البدء
  // ============================================================
  ThemeProvider() {
    _loadFromHive(); // قراءة الإعدادات من Hive
  }

  // ============================================================
  // _loadFromHive() — قراءة إعدادات المظهر المحفوظة
  //
  // 🔍 Hive.box('settings') — نفتح الـ Box الذي فتحناه في main.dart.
  //   box.get('themeMode', defaultValue: 'system')
  //   → نقرأ قيمة 'themeMode' من Hive
  //   → إذا لم تُحفظ بعد (أول مرة)، استخدم 'system' كقيمة افتراضية
  //
  // 🔍 try/catch {} (فارغ):
  //   إذا Hive لم يُفتح بعد أو حدث خطأ، نتجاهل الخطأ بهدوء
  //   ونستمر بالقيم الافتراضية. أفضل من تعطل التطبيق.
  // ============================================================
  void _loadFromHive() {
    try {
      final box = Hive.box('settings'); // فتح صندوق الإعدادات
      final saved = box.get('themeMode', defaultValue: 'system') as String;
      _themeMode = _modeFromString(saved); // تحويل String → ThemeMode

      // as num → لأن Hive قد يُرجع int أو double
      // .toDouble() → نضمن أن القيمة دائماً double
      _fontScale = (box.get('fontScale', defaultValue: 1.0) as num).toDouble();
    } catch (_) {
      // تجاهل الخطأ والاستمرار بالقيم الافتراضية
    }
  }

  // ============================================================
  // _modeFromString() — تحويل String → ThemeMode
  //
  // 🔍 لماذا نحتاج هذا؟
  //   Hive يحفظ String ('dark', 'light', 'system').
  //   Flutter يستخدم ThemeMode enum.
  //   هذه الدالة تُجري التحويل بين الاثنين.
  // ============================================================
  ThemeMode _modeFromString(String value) {
    switch (value) {
      case 'dark':   return ThemeMode.dark;
      case 'light':  return ThemeMode.light;
      default:       return ThemeMode.system; // أي قيمة أخرى = system
    }
  }

  // ============================================================
  // _modeToString() — تحويل ThemeMode → String للحفظ في Hive
  // ============================================================
  String _modeToString(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.dark:   return 'dark';
      case ThemeMode.light:  return 'light';
      default:               return 'system';
    }
  }

  // ============================================================
  // setThemeMode() — تغيير المظهر والحفظ الفوري في Hive
  //
  // 🔍 Data Flow:
  //   1. المستخدم يضغط زر التغيير في SettingsScreen
  //   2. SettingsScreen تستدعي: themeProvider.setThemeMode(ThemeMode.dark)
  //   3. _themeMode يتغير
  //   4. يُحفظ في Hive ('dark')
  //   5. notifyListeners() → يُخبر main.dart → MaterialApp يتغير مظهره
  // ============================================================
  void setThemeMode(ThemeMode mode) {
    _themeMode = mode;
    try {
      Hive.box('settings').put('themeMode', _modeToString(mode)); // حفظ في Hive
    } catch (_) {
      // تجاهل خطأ Hive إذا حدث
    }
    notifyListeners(); // 🌟 إخبار MaterialApp في main.dart بتغيير المظهر
  }

  // ============================================================
  // toggleTheme() — للتوافق مع الكود القديم
  //
  // 🔍 لماذا هذه الدالة موجودة؟
  //   بعض أجزاء الكود القديمة تستخدم toggle بدلاً من setThemeMode.
  //   isOn = true → dark
  //   isOn = false → light
  // ============================================================
  void toggleTheme(bool isOn) {
    setThemeMode(isOn ? ThemeMode.dark : ThemeMode.light);
  }

  // ============================================================
  // setFontScale() — تغيير حجم الخط
  //
  // 🔍 clamp(0.8, 1.4):
  //   يُقيِّد القيمة بين 0.8 و 1.4.
  //   مثال: clamp(0.5) = 0.8، clamp(1.9) = 1.4
  //   يمنع الأحجام الصغيرة جداً أو الكبيرة جداً التي تُخرب التصميم.
  //
  // 🔍 كيف يُطبَّق fontScale؟
  //   في main.dart، AllergyAssistantApp يُغلِّف التطبيق بـ MediaQuery
  //   يُضرب فيه كل النصوص بقيمة fontScale.
  // ============================================================
  void setFontScale(double scale) {
    _fontScale = scale.clamp(0.8, 1.4); // تقييد بين 80% و 140% من الحجم الطبيعي
    try {
      Hive.box('settings').put('fontScale', _fontScale); // حفظ في Hive
    } catch (_) {}
    notifyListeners();
  }
}