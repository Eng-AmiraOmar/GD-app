// ============================================================
// الملف: widgets/custom_back_button.dart
// الوظيفة: زر رجوع ذكي يتكيف مع لون الـ AppBar واتجاه اللغة
// المكانة: Widget Layer — مكوّن UI مستقل قابل لإعادة الاستخدام
//
// 🎯 لماذا هذا الـ Widget موجود؟
//   Flutter يوفر زر رجوع افتراضي لكنه لا يتكيف مع:
//   1. اتجاه اللغة العربية (RTL): السهم يجب أن يكون →
//      بدلاً من ← (الذي يكون للإنجليزية LTR)
//   2. لون الخلفية: على خلفية داكنة → سهم أبيض
//      على خلفية فاتحة → سهم أخضر داكن
//   3. حالة لا يمكن الرجوع: الذهاب للـ Home بدلاً من التعطل
//
// 🔍 ما هو StatelessWidget؟
//   Widget لا يحتفظ بحالة داخلية تتغير مع الوقت.
//   كل ما يحتاجه يأتي من parameters (color هنا).
//   أبسط وأسرع من StatefulWidget.
// ============================================================

import 'package:flutter/material.dart';

class CustomBackButton extends StatelessWidget {
  // اللون الاختياري — إذا لم يُحدَّد يُختار تلقائياً بناءً على الـ AppBar
  final Color? color;
  const CustomBackButton({super.key, this.color});

  @override
  Widget build(BuildContext context) {
    // ============================================================
    // BLOCK 1: حساب لون السهم تلقائياً
    //
    // 🔍 منطق التحديد:
    //   1. إذا أعطى المستخدم لوناً صريحاً (color != null) → استخدمه مباشرة
    //   2. إذا AppBar لها foregroundColor صريح → استخدمه (هو يحكم لون الأيقونات)
    //   3. إذا AppBar لها backgroundColor → احسب luminance (سطوع)
    //      - luminance < 0.4 = خلفية داكنة → سهم أبيض
    //      - luminance >= 0.4 = خلفية فاتحة → سهم أخضر داكن
    //   4. إذا لا شيء → اعتمد على brightness الثيم العام
    //
    // 🔍 computeLuminance():
    //   دالة Flutter تحسب "سطوع" اللون من 0.0 (أسود) إلى 1.0 (أبيض).
    //   Colors.black.computeLuminance() = 0.0
    //   Colors.white.computeLuminance() = 1.0
    //   نقطة الفصل 0.4 اختيار تجريبي لأفضل مقروئية.
    //
    // 🔍 AppBarTheme.of(context) vs Theme.of(context).appBarTheme:
    //   كلاهما يجلب إعدادات AppBar، لكن AppBarTheme.of(context)
    //   يأخذ الـ override المباشر على هذا الـ AppBar المحدد.
    // ============================================================
    Color arrowColor;
    if (color != null) {
      arrowColor = color!; // ! = نحن متأكدون أنه ليس null هنا
    } else {
      final appBarColor = AppBarTheme.of(context).backgroundColor 
          ?? Theme.of(context).appBarTheme.backgroundColor;
      
      final foreground = AppBarTheme.of(context).foregroundColor;
      if (foreground != null) {
        arrowColor = foreground; // لون AppBar الصريح يأخذ الأولوية
      } else if (appBarColor != null) {
        // حساب السطوع (0.0 = أسود، 1.0 = أبيض)
        final luminance = appBarColor.computeLuminance();
        arrowColor = luminance < 0.4 ? Colors.white : const Color(0xFF1E6F5C);
      } else {
        // احتياط أخير: يعتمد على الثيم العام
        arrowColor = Theme.of(context).brightness == Brightness.dark
            ? Colors.white
            : const Color(0xFF1E6F5C);
      }
    }

    // ============================================================
    // BLOCK 2: تحديد أيقونة السهم بناءً على اتجاه اللغة
    //
    // 🔍 Directionality.of(context):
    //   يُحدِّد اتجاه الكتابة في الـ Widget Tree الحالي.
    //   TextDirection.rtl → عربية (يمين لليسار)
    //   TextDirection.ltr → إنجليزية (يسار لليمين)
    //
    // 🔍 لماذا نعكس السهم؟
    //   في RTL، الشاشات تُرتَّب من اليمين لليسار.
    //   زر الرجوع "للخلف" = التنقل للشاشة الأعمق.
    //   في RTL: الشاشة الأعمق على اليسار → السهم للأمام (→) يعني الرجوع.
    //   في LTR: الشاشة الأعمق على اليمين → السهم للخلف (←) يعني الرجوع.
    // ============================================================
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final IconData backIcon = isRtl
        ? Icons.arrow_forward_ios_rounded  // RTL عربي → سهم يمين
        : Icons.arrow_back_ios_new_rounded; // LTR إنجليزي → سهم يسار

    // ============================================================
    // BLOCK 3: الزر نفسه مع منطق الضغط
    //
    // 🔍 Navigator.canPop(context):
    //   يتحقق: هل يمكن الرجوع للشاشة السابقة؟
    //   true → يوجد شاشة سابقة في الـ Stack → نرجع إليها
    //   false → هذه أول شاشة → ننتقل للـ Home
    //
    // 🔍 Navigator.pushReplacementNamed(context, '/home'):
    //   مثل push لكن يُزيل الشاشة الحالية من الـ Stack.
    //   لمنع التراكم: لا نريد أن يبقى شاشات غير ضرورية في الذاكرة.
    // ============================================================
    return IconButton(
      icon: Icon(backIcon, size: 20, color: arrowColor),
      onPressed: () {
        if (Navigator.canPop(context)) {
          Navigator.pop(context); // رجوع للشاشة السابقة
        } else {
          Navigator.pushReplacementNamed(context, '/home'); // الذهاب للـ Home إذا لا يمكن الرجوع
        }
      },
    );
  }
}
