// ============================================================
// الملف: utils/input_validators.dart
// الوظيفة: التحقق من صحة وأمان مدخلات المستخدم
// المكانة: Utilities Layer — أدوات مساعدة للأمان
//
// 🎯 ما الذي يفعله هذا الملف؟
//   1. Sanitization (تعقيم المدخلات): إزالة الأكواد الخطرة
//   2. Validation (التحقق): التأكد من صحة البريد وكلمة المرور والاسم والهاتف
//   3. Password Strength (قوة كلمة المرور): قياسها كنسبة مئوية
//
// 🔍 لماذا الـ Validation مهم أمنياً؟
//   - XSS (Cross-Site Scripting): المهاجم يُدخِل كود JavaScript
//     في حقل النص ليُشغَّل عند عرض البيانات.
//   - SQL Injection: المهاجم يُدخِل استعلام SQL لاستخراج البيانات.
//   في Flutter/Firestore هذا الخطر أقل، لكن التعقيم ممارسة جيدة.
//
// 🔍 لماذا نجعل كل الدوال static؟
//   لا نحتاج لإنشاء نسخة (instance) من InputValidators.
//   نستدعي مباشرة: InputValidators.validateEmail(...)
//   مثل دوال المساعدة (Helper Functions).
// ============================================================

import 'package:flutter/material.dart';

class InputValidators {
  // ============================================================
  // BLOCK 1: sanitize() — تعقيم المدخلات
  //
  // 🔍 ما هو RegExp (Regular Expression)؟
  //   نمط (Pattern) لوصف نص معين.
  //   مثل: r'<[^>]*>' = "أي نص يبدأ بـ < وينتهي بـ >"
  //   يُستخدم للبحث عن نصوص معيَّنة أو استبدالها.
  //
  // 🔍 replaceAll(RegExp, ''):
  //   يستبدل كل تطابق مع الـ Pattern بـ '' (نص فارغ = حذف).
  //
  // 🔍 الأنماط المستخدمة:
  //   r'<[^>]*>' → أي وسم HTML مثل <script>, <b>, <div>
  //   r'javascript:' → منع روابط جافاسكريبت
  //   r'UNION\s+SELECT' → استعلام SQL خطير للدمج
  //   r'OR\s+1\s*=\s*1' → استعلام SQL ثغرة كلاسيكية
  //   r'--' → تعليق SQL لتعطيل باقي الاستعلام
  // ============================================================
  static String sanitize(String input) {
    String sanitized = input.trim(); // إزالة المسافات الأولى والأخيرة
    
    // إزالة وسوم HTML لمنع XSS
    sanitized = sanitized.replaceAll(RegExp(r'<[^>]*>'), '');
    sanitized = sanitized.replaceAll(RegExp(r'javascript:', caseSensitive: false), '');
    sanitized = sanitized.replaceAll(RegExp(r'onload\s*=', caseSensitive: false), '');
    sanitized = sanitized.replaceAll(RegExp(r'onerror\s*=', caseSensitive: false), '');
    
    // إزالة رموز SQL الخطرة
    sanitized = sanitized.replaceAll(RegExp(r"['\x00\n\r\\\x1a\x22\x27]"), ''); // علامات الاقتباس
    sanitized = sanitized.replaceAll(RegExp(r'UNION\s+SELECT', caseSensitive: false), '');
    sanitized = sanitized.replaceAll(RegExp(r'OR\s+1\s*=\s*1', caseSensitive: false), '');
    sanitized = sanitized.replaceAll(RegExp(r'--'), ''); // تعليق SQL
    
    return sanitized;
  }

  // ============================================================
  // BLOCK 2: validateEmail() — التحقق من البريد الإلكتروني
  //
  // 🔍 لماذا نُرجع String? وليس bool?
  //   TextFormField في Flutter يتوقع validator يُرجع:
  //   - null → المدخل صحيح (لا خطأ)
  //   - String → رسالة الخطأ التي تظهر أسفل الحقل
  //
  // 🔍 RFC 5322 Regex:
  //   معيار دولي رسمي لتنسيق البريد الإلكتروني.
  //   Pattern أطول وأكثر دقة من regex البسيط.
  //   يتحقق من: أحرف صالحة + @ + نطاق صالح + امتداد صالح.
  //
  // 🔍 BuildContext context:
  //   مُرَّر لكن لم يُستخدَم في هذه الدالة.
  //   ربما كان مُخطَّطاً له لـ Localization في المستقبل.
  // ============================================================
  static String? validateEmail(String? value, BuildContext context) {
    if (value == null || value.trim().isEmpty) {
      return 'الرجاء إدخال البريد الإلكتروني';
    }
    
    final sanitized = sanitize(value);
    if (sanitized.length > 254) { // الحد الأقصى لطول البريد حسب RFC
      return 'البريد الإلكتروني طويل جداً';
    }

    // RFC 5322 — النمط الرسمي للبريد الإلكتروني
    final emailRegex = RegExp(
      r"^[a-zA-Z0-9.!#$%&'*+/=?^_`{|}~-]+@[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,253}[a-zA-Z0-9])?(?:\.[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,253}[a-zA-Z0-9])?)*$",
    );

    if (!emailRegex.hasMatch(sanitized)) { // hasMatch → هل يتطابق النص مع النمط؟
      return 'البريد الإلكتروني غير صالح';
    }

    return null; // null = لا خطأ = صحيح
  }

  // ============================================================
  // BLOCK 3: validatePassword() — التحقق من قوة كلمة المرور
  //
  // 🔍 متطلبات كلمة المرور القوية:
  //   - 8 أحرف على الأقل
  //   - حرف كبير واحد على الأقل [A-Z]
  //   - حرف صغير واحد على الأقل [a-z]
  //   - رقم واحد على الأقل [0-9]
  //   - رمز خاص واحد على الأقل [!@#$%...]
  //   - ليست من قائمة كلمات المرور الشائعة
  //
  // 🔍 value.contains(RegExp(r'[A-Z]')):
  //   هل يحتوي النص على حرف كبير؟
  //   RegExp(r'[A-Z]') = أي حرف من A إلى Z
  // ============================================================
  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'الرجاء إدخال كلمة المرور';
    }

    if (value.length < 8) {
      return 'يجب أن تكون كلمة المرور 8 خانات على الأقل';
    }

    if (!value.contains(RegExp(r'[A-Z]'))) { // يجب حرف كبير واحد
      return 'يجب أن تحتوي على حرف كبير واحد على الأقل (A-Z)';
    }

    if (!value.contains(RegExp(r'[a-z]'))) { // يجب حرف صغير واحد
      return 'يجب أن تحتوي على حرف صغير واحد على الأقل (a-z)';
    }

    if (!value.contains(RegExp(r'[0-9]'))) { // يجب رقم واحد
      return 'يجب أن تحتوي على رقم واحد على الأقل (0-9)';
    }

    if (!value.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'))) { // يجب رمز خاص
      return "يجب أن تحتوي على رمز خاص واحد على الأقل (مثل @، #، \$)";
    }

    // رفض كلمات المرور الشائعة جداً
    List<String> commonPasswords = ['password', '12345678', 'admin123', 'password123', 'qwertyuiop'];
    if (commonPasswords.contains(value.toLowerCase())) {
      return 'كلمة المرور شائعة جداً، يرجى اختيار كلمة مرور أقوى';
    }

    return null; // جميع الشروط اكتملت → كلمة مرور صالحة
  }

  // ============================================================
  // BLOCK 4: getPasswordStrength() — قياس قوة كلمة المرور
  //
  // 🔍 يُرجع قيمة من 0.0 إلى 1.0:
  //   0.0 = فارغة أو ضعيفة جداً
  //   0.5 = متوسطة
  //   1.0 = قوية جداً
  //
  // 🔍 كيف تُحسَب؟
  //   كل معيار يُضيف نقاطاً للمجموع:
  //   8 أحرف → +0.2
  //   12 حرف → +0.1 إضافية
  //   حرف كبير → +0.15
  //   حرف صغير → +0.15
  //   رقم → +0.2
  //   رمز خاص → +0.2
  //   المجموع الأقصى = 1.0
  //
  // 🔍 strength.clamp(0.0, 1.0):
  //   يُقيِّد القيمة بين 0 و 1.
  //   .clamp() يمنع أن تتعدى 1.0.
  //
  // 🔍 من يستخدم هذه الدالة؟
  //   SignUpScreen → يعرض LinearProgressIndicator (شريط القوة)
  // ============================================================
  static double getPasswordStrength(String password) {
    if (password.isEmpty) return 0.0;
    double strength = 0.0;
    
    if (password.length >= 8) strength += 0.2;   // معيار الحد الأدنى للطول
    if (password.length >= 12) strength += 0.1;  // مكافأة الطول الإضافي
    if (password.contains(RegExp(r'[A-Z]'))) strength += 0.15;
    if (password.contains(RegExp(r'[a-z]'))) strength += 0.15;
    if (password.contains(RegExp(r'[0-9]'))) strength += 0.2;
    if (password.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'))) strength += 0.2;
    
    return strength.clamp(0.0, 1.0); // ضمان القيمة بين 0 و 1
  }

  // ============================================================
  // BLOCK 5: validateFullName() — التحقق من الاسم الكامل
  //
  // 🔍 Unicode regex للأسماء:
  //   r'^[\p{L}\s\u0600-\u06FF]+$'
  //   \p{L} → أي حرف في أي لغة (Unicode Letter)
  //   \s → مسافة بيضاء
  //   \u0600-\u06FF → نطاق أحرف اللغة العربية
  //   ^ و $ → يجب أن يبدأ وينتهي بهذا النمط (الكل)
  //   unicode: true → ضروري لـ \p{L}
  //
  //   هذا يسمح بالأسماء العربية والإنجليزية والفرنسية وغيرها
  //   ويمنع الأرقام والرموز.
  // ============================================================
  static String? validateFullName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'الرجاء إدخال الاسم بالكامل';
    }

    final sanitized = sanitize(value);
    if (sanitized.length < 3) {
      return 'الاسم قصير جداً';
    }
    if (sanitized.length > 50) {
      return 'الاسم طويل جداً';
    }

    // السماح بالحروف فقط (عربية وإنجليزية ومسافات)
    final nameRegex = RegExp(r'^[\p{L}\s\u0600-\u06FF]+$', unicode: true);
    if (!nameRegex.hasMatch(sanitized)) {
      return 'الرجاء إدخال اسم صالح يحتوي على حروف فقط';
    }

    return null;
  }

  // ============================================================
  // BLOCK 6: validateLibyanPhone() — التحقق من رقم هاتف ليبي
  //
  // 🔍 نمط أرقام الهاتف الليبية:
  //   تبدأ بـ 091, 092, 093, 094, 095
  //   أو مع رمز الدولة: +218 91, +218 92, ...
  //   أو 0218 91, ...
  //
  //   Regex: r'^(\+?218|0)?(9[12345])\d{7}$'
  //   (\+?218|0)? → رمز دولة اختياري (+218 أو 0 أو بدون)
  //   (9[12345]) → 91 أو 92 أو 93 أو 94 أو 95
  //   \d{7} → 7 أرقام بعدها
  //
  // 🔍 replaceAll(RegExp(r'\s+'), ''):
  //   إزالة كل المسافات قبل التحقق
  //   المستخدم قد يكتب: 091 1234 567 → تُحوَّل لـ 0911234567
  // ============================================================
  static String? validateLibyanPhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'الرجاء إدخال رقم الهاتف';
    }

    // تعقيم + إزالة المسافات
    final sanitized = sanitize(value).replaceAll(RegExp(r'\s+'), '');

    // نمط أرقام الهاتف الليبية
    final libyanPhoneRegex = RegExp(r'^(\+?218|0)?(9[12345])\d{7}$');

    if (!libyanPhoneRegex.hasMatch(sanitized)) {
      return 'رقم هاتف ليبي غير صالح (مثال: 091XXXXXXX)';
    }

    return null;
  }
}