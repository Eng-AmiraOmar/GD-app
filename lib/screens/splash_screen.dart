// ============================================================
// الملف: screens/splash_screen.dart
// الوظيفة: شاشة الترحيب التي تظهر لثوانٍ عند فتح التطبيق
// المكانة: Screen Layer — أول شاشة تُعرض
//
// 🎯 ما الذي يفعله هذا الملف؟
//   1. يعرض شعار التطبيق مع أنيميشن Fade In لمدة 3 ثوانٍ
//   2. يُشغِّل مزامنة البيانات المعلقة في الخلفية (SyncService)
//   3. يُحدِّد الشاشة التالية:
//      - مستخدم مسجَّل → HomeScreen مباشرة (بدون شاشة دخول)
//      - مستخدم جديد → WelcomeScreen
//
// 🔍 لماذا تحتاج هذه الشاشة بالذات لـ SingleTickerProviderStateMixin؟
//   AnimationController يحتاج Ticker (ساعة الأنيميشن).
//   Ticker يُعطي إشارة في كل Frame (60 مرة/ثانية).
//   SingleTickerProviderStateMixin يُوفِّر Ticker واحداً للـ State.
//   TickerProvider = vsync = مصدر الإيقاع الزمني للأنيميشن.
//
// 🔍 ما هو PageRouteBuilder؟
//   طريقة الانتقال المخصصة بين الشاشات.
//   transitionDuration: مدة الانتقال
//   pageBuilder: الشاشة الجديدة
//   transitionsBuilder: نوع الأنيميشن (هنا FadeTransition)
// ============================================================

import 'package:flutter/material.dart';
import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'welcome_screen.dart';
import 'home_screen.dart';
import '../services/sync_service.dart';
import '../theme/app_theme.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

// ============================================================
// _SplashScreenState with SingleTickerProviderStateMixin
//
// 🔍 لماذا نستخدم with وليس extends أو implements؟
//   with = Mixin = إضافة قدرات لكلاس بدون الوراثة الكاملة.
//   Dart لا يدعم الوراثة المتعددة (extends من أكثر من كلاس).
//   لكن يدعم Mixins متعددة: class X extends A with B, C, D
//   هنا: SingleTickerProviderStateMixin تُضيف قدرة توفير Ticker.
// ============================================================
class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  // ============================================================
  // BLOCK 1: متغيرات الأنيميشن
  //
  // 🔍 late → تعني: "سأُعيِّن هذا المتغير قريباً (في initState)"
  //   لا يمكن تعيينه في وقت الإعلان لأنه يحتاج context.
  //
  // 🔍 AnimationController:
  //   يتحكم في الأنيميشن: البدء، التوقف، السرعة.
  //   vsync: this → هذا الـ State هو مصدر Ticker
  //   duration: مدة الأنيميشن الكاملة (من 0 إلى 1)
  //
  // 🔍 Tween<double>(begin: 0.0, end: 1.0).animate():
  //   Tween = محدد نطاق (من 0.0 إلى 1.0)
  //   .animate(controller) → يربط الـ Tween بالـ Controller
  //   النتيجة: Animation<double> يتغير من 0.0 لـ 1.0 خلال مدة الـ Controller
  //
  // 🔍 هذا الـ Animation يُستخدم في:
  //   FadeTransition(opacity: _fadeAnimation) → يُخفي/يُظهر الشعار تدريجياً
  // ============================================================
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  // ============================================================
  // BLOCK 2: initState() — التهيئة عند بناء الـ Screen
  //
  // 🔍 ما هو initState()؟
  //   يُستدعى مرة واحدة فقط عند إنشاء الـ State لأول مرة.
  //   هنا نُعيِّن الأنيميشن ونبدأ المؤقت.
  //   super.initState() → يجب استدعاؤه أولاً (اتفاقية Flutter).
  //
  // 🔍 _animationController.forward():
  //   يُشغِّل الأنيميشن للأمام (من begin إلى end).
  //   الشعار يظهر تدريجياً من شفاف (0.0) إلى واضح (1.0).
  //
  // 🔍 SyncService().syncPendingTasks():
  //   يُشغَّل في الخلفية بدون await.
  //   لا نريد الانتظار لانتهاء المزامنة قبل الانتقال.
  //   المستخدم يرى الشاشة بشكل طبيعي، والمزامنة تحدث خلف الكواليس.
  //
  // 🔍 Timer(Duration(seconds: 3), callback):
  //   مؤقت يُنفِّذ callback بعد 3 ثوانٍ.
  //   بعد 3 ثوانٍ: تحقق من تسجيل الدخول ثم انتقل.
  //
  // 🔍 if (!mounted) return; داخل Timer:
  //   قد يُغلق المستخدم التطبيق خلال الـ 3 ثوانٍ.
  //   mounted = false يعني الـ Widget أُزيل من الـ Tree.
  //   بدون هذا التحقق: محاولة التنقل في Widget لا يوجد → خطأ.
  //
  // 🔍 منطق اختيار الشاشة التالية:
  //   FirebaseAuth.instance.currentUser:
  //   - User → مسجَّل → HomeScreen
  //   - null → غير مسجَّل → WelcomeScreen
  //
  // 🔍 Navigator.pushReplacement:
  //   ينتقل للشاشة الجديدة ويحذف SplashScreen من الـ Stack.
  //   لا يريد المستخدم الرجوع للـ Splash عند الضغط على Back.
  // ============================================================
  @override
  void initState() {
    super.initState();

    // إعداد الأنيميشن: 2 ثانية من شفاف لواضح
    _animationController = AnimationController(
      vsync: this, // هذا الـ State يوفر Ticker
      duration: const Duration(seconds: 2),
    );
    // ربط الأنيميشن بالـ Controller للتغير من 0.0 إلى 1.0
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(_animationController);
    _animationController.forward(); // ابدأ الأنيميشن

    // بدء مزامنة البيانات المعلقة في الخلفية
    SyncService().syncPendingTasks();

    // الانتقال بعد 3 ثوانٍ
    Timer(const Duration(seconds: 3), () {
      if (!mounted) return; // التحقق من أن الـ Widget لا يزال موجوداً

      // تحديد الشاشة التالية بناءً على حالة تسجيل الدخول
      final user = FirebaseAuth.instance.currentUser;
      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 800), // مدة انتقال سلسة
          pageBuilder: (_, __, ___) => user != null
              ? const HomeScreen()    // مسجَّل → الصفحة الرئيسية
              : const WelcomeScreen(), // جديد → شاشة الترحيب
          // نوع الأنيميشن: Fade (تلاشي)
          transitionsBuilder: (_, animation, __, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      );
    });
  }

  // ============================================================
  // BLOCK 3: dispose() — تنظيف الموارد
  //
  // 🔍 لماذا نحتاج dispose()؟
  //   AnimationController يستخدم موارد (Ticker، ذاكرة).
  //   إذا لم نُوقِفه عند مغادرة الشاشة → تسرب موارد (Memory Leak).
  //   _animationController.dispose() يُحرِّر كل الموارد.
  //   super.dispose() → استدعاء dispose الأصلي للـ State.
  // ============================================================
  @override
  void dispose() {
    _animationController.dispose(); // تحرير موارد الأنيميشن
    super.dispose();
  }

  // ============================================================
  // BLOCK 4: build() — بناء واجهة Splash
  //
  // 🔍 FadeTransition(opacity: _fadeAnimation, child: ...):
  //   يُطبِّق تأثير Fade على محتواه.
  //   opacity تتغير من 0.0 لـ 1.0 خلال 2 ثانية.
  //   الشعار يظهر تدريجياً.
  //
  // 🔍 BoxShape.circle:
  //   يجعل الـ Container دائرياً بدلاً من مستطيل.
  //   يُستخدم مع padding لإنشاء دائرة حول الأيقونة.
  //
  // 🔍 لماذا isDark؟
  //   نُغيِّر لون النص الفرعي حسب الثيم.
  //   Dark Mode → نص فاتح (white54)
  //   Light Mode → نص رمادي (Colors.grey)
  // ============================================================
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Center(
        child: FadeTransition(
          opacity: _fadeAnimation, // تأثير الظهور التدريجي
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // دائرة شعار التطبيق
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1), // خلفية دائرة شفافة
                  shape: BoxShape.circle, // شكل دائري
                ),
                child: const Icon(Icons.eco_rounded, color: AppColors.primary, size: 80),
              ),
              const SizedBox(height: 20),

              // اسم التطبيق
              Text(
                'غذائي دوائي',
                style: TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 10),

              // الشعار الفرعي
              Text(
                'رفيقك الصحي الذكي',
                style: TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 16,
                  color: isDark ? Colors.white54 : Colors.grey, // يتكيف مع الثيم
                  letterSpacing: 1.2, // تباعد الأحرف لمظهر أنيق
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}