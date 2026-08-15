import 'package:flutter/material.dart';

class InputValidators {
  // تصفية وتنظيف المدخلات (Sanitization) لمنع حقن الأكواد XSS و SQL Injection
  static String sanitize(String input) {
    String sanitized = input.trim();
    
    // إزالة وسوم HTML و Script لمنع XSS
    sanitized = sanitized.replaceAll(RegExp(r'<[^>]*>'), '');
    sanitized = sanitized.replaceAll(RegExp(r'javascript:', caseSensitive: false), '');
    sanitized = sanitized.replaceAll(RegExp(r'onload\s*=', caseSensitive: false), '');
    sanitized = sanitized.replaceAll(RegExp(r'onerror\s*=', caseSensitive: false), '');
    
    // إزالة الكلمات المفتاحية الخطرة الخاصة بالـ SQL Injection
    sanitized = sanitized.replaceAll(RegExp(r"['\x00\n\r\\\x1a\x22\x27]"), ''); // منع علامات الاقتباس والهروب
    sanitized = sanitized.replaceAll(RegExp(r'UNION\s+SELECT', caseSensitive: false), '');
    sanitized = sanitized.replaceAll(RegExp(r'OR\s+1\s*=\s*1', caseSensitive: false), '');
    sanitized = sanitized.replaceAll(RegExp(r'--'), '');
    
    return sanitized;
  }

  // التحقق من البريد الإلكتروني بشكل آمن
  static String? validateEmail(String? value, BuildContext context) {
    if (value == null || value.trim().isEmpty) {
      return 'الرجاء إدخال البريد الإلكتروني';
    }
    
    final sanitized = sanitize(value);
    if (sanitized.length > 254) {
      return 'البريد الإلكتروني طويل جداً';
    }

    // RFC 5322 Regex للتحقق من صحة الإيميل
    final emailRegex = RegExp(
      r"^[a-zA-Z0-9.!#$%&'*+/=?^_`{|}~-]+@[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,253}[a-zA-Z0-9])?(?:\.[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,253}[a-zA-Z0-9])?)*$",
    );

    if (!emailRegex.hasMatch(sanitized)) {
      return 'البريد الإلكتروني غير صالح';
    }

    return null;
  }

  // التحقق من قوة كلمة المرور
  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'الرجاء إدخال كلمة المرور';
    }

    if (value.length < 8) {
      return 'يجب أن تكون كلمة المرور 8 خانات على الأقل';
    }

    // التحقق من وجود حرف كبير
    if (!value.contains(RegExp(r'[A-Z]'))) {
      return 'يجب أن تحتوي على حرف كبير واحد على الأقل (A-Z)';
    }

    // التحقق من وجود حرف صغير
    if (!value.contains(RegExp(r'[a-z]'))) {
      return 'يجب أن تحتوي على حرف صغير واحد على الأقل (a-z)';
    }

    // التحقق من وجود رقم
    if (!value.contains(RegExp(r'[0-9]'))) {
      return 'يجب أن تحتوي على رقم واحد على الأقل (0-9)';
    }

    // التحقق من وجود رمز خاص
    if (!value.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'))) {
      return "يجب أن تحتوي على رمز خاص واحد على الأقل (مثل @، #، \$)";
    }

    // منع كلمات المرور الشائعة جداً وسهلة التخمين
    List<String> commonPasswords = ['password', '12345678', 'admin123', 'password123', 'qwertyuiop'];
    if (commonPasswords.contains(value.toLowerCase())) {
      return 'كلمة المرور شائعة جداً، يرجى اختيار كلمة مرور أقوى';
    }

    return null;
  }

  // حساب مدى قوة كلمة المرور وتدريجها (لقياس القوة في الواجهة)
  static double getPasswordStrength(String password) {
    if (password.isEmpty) return 0.0;
    double strength = 0.0;
    
    if (password.length >= 8) strength += 0.2;
    if (password.length >= 12) strength += 0.1;
    if (password.contains(RegExp(r'[A-Z]'))) strength += 0.15;
    if (password.contains(RegExp(r'[a-z]'))) strength += 0.15;
    if (password.contains(RegExp(r'[0-9]'))) strength += 0.2;
    if (password.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'))) strength += 0.2;
    
    return strength.clamp(0.0, 1.0);
  }

  // التحقق من الاسم بالكامل ومنع الرموز الغريبة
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

    // التحقق من عدم وجود رموز غريبة أو أرقام
    final nameRegex = RegExp(r'^[\p{L}\s\u0600-\u06FF]+$', unicode: true);
    if (!nameRegex.hasMatch(sanitized)) {
      return 'الرجاء إدخال اسم صالح يحتوي على حروف فقط';
    }

    return null;
  }

  // التحقق من رقم الهاتف الليبي بشكل صحيح
  static String? validateLibyanPhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'الرجاء إدخال رقم الهاتف';
    }

    final sanitized = sanitize(value).replaceAll(RegExp(r'\s+'), ''); // إزالة المسافات

    // أو يبدأ بـ 21891 أو 21892 أو 21894 أو 21895 او 21893 ومكون من 12 رقم
    // أو يبدأ بـ +21891... ومكون من 13 رقم
    final libyanPhoneRegex = RegExp(r'^(\+?218|0)?(9[12345])\d{7}$');

    if (!libyanPhoneRegex.hasMatch(sanitized)) {
      return 'رقم هاتف ليبي غير صالح (مثال: 091XXXXXXX)';
    }

    return null;
  }
}