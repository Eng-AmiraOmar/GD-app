// ============================================================
// الملف: screens/welcome_screen.dart
// الوظيفة: شاشة الترحيب للمستخدمين الجدد غير المسجَّلين
// المكانة: Screen Layer — الشاشة الثانية بعد Splash للمستخدم الجديد
//
// 🎯 ما الذي يفعله هذا الملف؟
//   يعرض صفحة تعريفية جميلة تحتوي على:
//   1. صورة خلفية طعام صحي مع تأثير Gradient
//   2. شعار وعنوان التطبيق
//   3. عنوان رئيسي وعنوان فرعي (من ملفات الترجمة)
//   4. زر "ابدأ رحلتك" → ينتقل لشاشة تسجيل الدخول
//
// 🔍 لماذا StatelessWidget هنا؟
//   لا توجد حالة داخلية تتغير → StatelessWidget أبسط وأكفأ.
//   كل الأنيميشنات تأتي من مكتبة flutter_animate الخارجية.
//
// 🔍 مكتبتان خارجيتان مستخدمتان:
//   - google_fonts: خطوط Google (هنا Poppins)
//   - flutter_animate: أنيميشنات سهلة بـ .animate()
//
// 🔗 من ينتقل لهذه الشاشة؟
//   SplashScreen → إذا لم يكن المستخدم مسجَّلاً
// ============================================================

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/app_theme.dart';
import '../l10n/app_localizations.dart';

// ============================================================
// WelcomeScreen — StatelessWidget
//
// 🔍 StatelessWidget مقابل StatefulWidget:
//   StatelessWidget → لا حالة داخلية، يُبنى مرة واحدة بناءً على parameters
//   StatefulWidget → له State قابل للتغيير مع الوقت
//   هنا لا يوجد شيء يتغير → StatelessWidget هو الأنسب.
// ============================================================
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // ============================================================
    // BLOCK 1: استخراج متغيرات البيئة
    //
    // 🔍 MediaQuery.of(context).size:
    //   يُعطي أبعاد الشاشة (العرض والارتفاع).
    //   size.height → ارتفاع الشاشة بالـ pixels.
    //   يُستخدم لتحديد حجم صورة الخلفية (60% من الارتفاع).
    //
    // 🔍 Theme.of(context).brightness:
    //   Brightness.dark → الثيم الداكن
    //   Brightness.light → الثيم الفاتح
    //   نُغيِّر الألوان بناءً عليه لضمان المقروئية.
    //
    // 🔍 لماذا نستخرج هذه المتغيرات في البداية؟
    //   لاستخدامها في أماكن متعددة دون إعادة حساب.
    //   أوضح وأسرع من استدعاء Theme.of(context) في كل مكان.
    // ============================================================
    final size = MediaQuery.of(context).size;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final subtitleColor = isDark ? Colors.white60 : Colors.grey[700];
    final textColor = isDark ? Colors.white : AppColors.primary;
    final bgColor = isDark ? const Color(0xFF121212) : Colors.white;

    return Scaffold(
      backgroundColor: bgColor,
      body: Stack(
        // ============================================================
        // BLOCK 2: Stack — تراكب عناصر فوق بعض
        //
        // 🔍 ما هو Stack؟
        //   يُرتِّب Widgets فوق بعضها (Z-axis).
        //   العنصر الأول في الـ children هو الأسفل.
        //   العنصر الأخير هو الأعلى (يظهر فوق الجميع).
        //
        //   هنا:
        //   1. صورة الخلفية (الأسفل)
        //   2. محتوى النص والأزرار (فوقها)
        // ============================================================
        children: [
          // ============================================================
          // العنصر 1: صورة الخلفية مع Gradient (التلاشي التدريجي)
          //
          // 🔍 DecorationImage:
          //   يُضيف صورة كخلفية للـ Container.
          //   fit: BoxFit.cover → تملأ الـ Container بالكامل.
          //
          // 🔍 LinearGradient (Gradient التلاشي):
          //   تدرج من أعلى (شبه شفاف) إلى أسفل (bgColor كامل).
          //   begin: Alignment.topCenter → بداية اللون من الأعلى
          //   end: Alignment.bottomCenter → نهاية اللون للأسفل
          //   colors[0]: Colors.black.withAlpha(20) → شفاف جداً في الأعلى
          //   colors[1]: bgColor → لون الخلفية في الأسفل
          //   النتيجة: الصورة تظهر في الأعلى وتتلاشى لأبيض/أسود في الأسفل.
          // ============================================================
          Container(
            height: size.height * 0.6, // الصورة تأخذ 60% من ارتفاع الشاشة
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage('assets/images/healthy_food_faded.jpg'),
                fit: BoxFit.cover, // الصورة تملأ الـ Container
              ),
            ),
            child: Container(
              // Gradient يُتلاشى من الصورة للخلفية
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withAlpha(20), // شفاف جداً في الأعلى
                    bgColor,                     // لون الخلفية في الأسفل
                  ],
                ),
              ),
            ),
          ),

          // ============================================================
          // العنصر 2: المحتوى النصي والأزرار
          //
          // 🔍 SafeArea:
          //   يتجنب مناطق النظام: شريط الحالة، الشق (Notch)، أشرطة التنقل.
          //   يضمن أن المحتوى لا يختفي خلف هذه المناطق.
          //
          // 🔍 CrossAxisAlignment.start:
          //   يُحاذي الـ Column items من اليمين (في RTL).
          //   هذا يجعل النصوص تبدأ من اليمين وليس المنتصف.
          // ============================================================
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(30.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 50),

                  // ============================================================
                  // شعار التطبيق (أيقونة + اسم)
                  //
                  // 🔍 .animate().fadeIn().scale():
                  //   مكتبة flutter_animate تُضيف أنيميشن بسلاسة.
                  //   .fadeIn(duration: 600.ms) → يظهر خلال 0.6 ثانية
                  //   .scale(delay: 100.ms) → يكبر قليلاً بعد 0.1 ثانية
                  //
                  // 🔍 GoogleFonts.poppins():
                  //   استخدام خط Poppins من Google Fonts.
                  //   يُحمَّل تلقائياً من الإنترنت (أو من الكاش).
                  //   أفضل من الخطوط الافتراضية للمظهر الاحترافي.
                  // ============================================================
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.primary.withOpacity(0.1),
                          border: Border.all(color: AppColors.primary.withOpacity(0.2), width: 1.5),
                        ),
                        child: const Icon(Icons.eco_rounded, color: AppColors.primary, size: 28),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        AppLocalizations.of(context)!.appTitle, // النص من ملفات الترجمة
                        style: GoogleFonts.poppins(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ).animate().fadeIn(duration: 600.ms).scale(delay: 100.ms), // أنيميشن ظهور

                  // Spacer يدفع بقية المحتوى للأسفل
                  const Spacer(),

                  // ============================================================
                  // العنوان الرئيسي
                  //
                  // 🔍 AppLocalizations.of(context)!.welcomeTitle:
                  //   نص من ملفات ARB (ترجمة متعددة اللغات).
                  //   ! = نحن متأكدون أن AppLocalizations ليس null.
                  //   (تم تسجيله في MaterialApp في main.dart)
                  //
                  // 🔍 .animate().fadeIn().slideY():
                  //   fadeIn: يظهر تدريجياً
                  //   slideY(begin: 0.3, end: 0): ينزلق من أسفل للأعلى
                  //   Curves.easeOutBack: منحنى حركة يتجاوز قليلاً ثم يعود
                  //   المثال: مثل كرة ترتد خفيفاً عند وصولها
                  // ============================================================
                  Text(
                    AppLocalizations.of(context)!.welcomeTitle,
                    style: TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.bold,
                      height: 1.2, // تباعد الأسطر
                      fontFamily: 'Tajawal',
                      color: textColor,
                    ),
                  ).animate().fadeIn(duration: 800.ms).slideY(begin: 0.3, end: 0, curve: Curves.easeOutBack),

                  const SizedBox(height: 20),

                  // ============================================================
                  // العنوان الفرعي
                  // delay: 300.ms → يظهر بعد العنوان الرئيسي بـ 0.3 ثانية
                  // ============================================================
                  Text(
                    AppLocalizations.of(context)!.welcomeSubtitle,
                    style: TextStyle(
                      fontSize: 16,
                      color: subtitleColor,
                      height: 1.6, // تباعد أسطر مريح للقراءة
                      fontFamily: 'Tajawal',
                    ),
                  ).animate().fadeIn(delay: 300.ms, duration: 800.ms).slideY(begin: 0.2, end: 0),

                  const SizedBox(height: 50),

                  // ============================================================
                  // زر "ابدأ رحلتك"
                  //
                  // 🔍 Navigator.pushReplacementNamed(context, '/login'):
                  //   ينتقل لشاشة LoginScreen.
                  //   pushReplacement → يحذف WelcomeScreen من الـ Stack.
                  //   لا يمكن للمستخدم الرجوع للـ Welcome بعد الضغط.
                  //
                  // 🔍 .shimmer(delay: 1000.ms, duration: 1500.ms):
                  //   أنيميشن تألق (Shimmer) يُضاء على الزر.
                  //   يبدأ بعد 1 ثانية ومدته 1.5 ثانية.
                  //   يجذب انتباه المستخدم للزر.
                  // ============================================================
                  SizedBox(
                    width: double.infinity, // بعرض الشاشة كاملاً
                    height: 55,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pushReplacementNamed(context, '/login');
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                        elevation: 0, // بدون ظل
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            AppLocalizations.of(context)!.startJourney,
                            style: const TextStyle(fontFamily: 'Tajawal', fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(width: 15),
                          const Icon(Icons.arrow_forward_rounded, size: 20),
                        ],
                      ),
                    ),
                  ).animate()
                    .fadeIn(delay: 500.ms, duration: 800.ms) // ظهور تدريجي
                    .shimmer(delay: 1000.ms, duration: 1500.ms), // تألق لجذب الانتباه

                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}