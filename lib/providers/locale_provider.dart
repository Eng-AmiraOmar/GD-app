// ============================================================
// الملف: providers/locale_provider.dart
// الوظيفة: إدارة لغة التطبيق (عربي / إنجليزي)
// المكانة: State Management Layer
//
// 🎯 ما الذي يديره LocaleProvider؟
//   - اللغة الحالية للتطبيق
//   - حفظ اختيار اللغة بين جلسات الاستخدام
//
// 🔍 ما هو Locale في Flutter؟
//   Locale هو كلاس يُمثِّل لغة + بلد (اختياري).
//   Locale('ar') → العربية (RTL - يمين لليسار)
//   Locale('en') → الإنجليزية (LTR - يسار لليمين)
//   عند تغيير الـ Locale في MaterialApp، يتغير:
//   - اتجاه الكتابة
//   - النصوص المترجمة (من ملفات ARB)
//   - بعض مكونات UI (مثل عناصر Calendar)
//
// 🔍 لماذا نستخدم SharedPreferences هنا وليس Hive؟
//   SharedPreferences أبسط لحفظ قيمة واحدة (String).
//   Hive أقوى لكن قد يكون زائداً لاختيار لغة فقط.
//   (كلاهما يحفظ على الجهاز محلياً)
//
// 🔗 من يستمع لـ LocaleProvider؟
//   - AllergyAssistantApp في main.dart:
//     locale: localeProvider.locale
// ============================================================

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocaleProvider with ChangeNotifier {
  // اللغة الافتراضية: العربية
  Locale _locale = const Locale('ar');

  // Getter للقراءة من خارج الـ Provider
  Locale get locale => _locale;

  // ============================================================
  // Constructor — تحميل اللغة المحفوظة عند البدء
  // ============================================================
  LocaleProvider() {
    _loadSavedLocale(); // قراءة اللغة من SharedPreferences في الخلفية
  }

  // ============================================================
  // setLocale() — تغيير اللغة والحفظ
  //
  // 🔍 Data Flow:
  //   1. المستخدم يضغط "English" أو "عربي" في SettingsScreen
  //   2. SettingsScreen تستدعي: localeProvider.setLocale(Locale('en'))
  //   3. نتحقق أن اللغة مدعومة (en أو ar فقط)
  //   4. _locale يتغير
  //   5. notifyListeners() → يُخبر main.dart → MaterialApp يتغير
  //   6. في الخلفية: نحفظ اللغة في SharedPreferences
  //
  // 🔍 لماذا التحقق بـ ['en', 'ar'].contains()?
  //   لمنع إدخال لغة غير مدعومة مثل Locale('fr')
  //   التطبيق يدعم عربي وإنجليزي فقط.
  //
  // 🔍 لماذا نستدعي notifyListeners() قبل الحفظ في SharedPreferences؟
  //   لأن الحفظ async وقد يستغرق لحظة.
  //   نُحدِّث الـ UI فوراً (Optimistic UI) ثم نحفظ في الخلفية.
  // ============================================================
  void setLocale(Locale locale) async {
    // التحقق من أن اللغة مدعومة
    if (!['en', 'ar'].contains(locale.languageCode)) return;

    _locale = locale;
    notifyListeners(); // تحديث الـ UI فوراً

    // حفظ اختيار اللغة في SharedPreferences (للجلسات القادمة)
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('language_code', locale.languageCode);
  }

  // ============================================================
  // _loadSavedLocale() — تحميل اللغة المحفوظة
  //
  // 🔍 SharedPreferences.getInstance():
  //   تُرجع Future لأن قراءة الـ Preferences تستغرق لحظة.
  //   await → ننتظر حتى تنتهي.
  //
  // 🔍 prefs.getString('language_code'):
  //   تُرجع String? (nullable) → إذا لم تُحفظ بعد، تُرجع null.
  //   إذا null → نستخدم 'ar' الافتراضية (لم يُجرِ المستخدم أي تغيير).
  // ============================================================
  void _loadSavedLocale() async {
    final prefs = await SharedPreferences.getInstance();
    final languageCode = prefs.getString('language_code'); // String? — قد يكون null
    if (languageCode != null) {
      _locale = Locale(languageCode); // إنشاء Locale من الكود المحفوظ
      notifyListeners(); // تحديث الـ UI بعد التحميل
    }
    // إذا null → نبقى على 'ar' الافتراضية بدون تغيير
  }
}
