// ============================================================
// الملف: main.dart
// الوظيفة: نقطة بداية التطبيق — أول ملف ينفّذه Dart عند التشغيل
// المكانة: Configuration Layer — يجمع كل شيء معاً ويُشغّل التطبيق
//
// 🎯 ماذا يفعل هذا الملف؟
//   1. يُهيّئ Firebase (الاتصال بالسحابة)
//   2. يُهيّئ Workmanager (المزامنة في الخلفية)
//   3. يُهيّئ NotificationService (الإشعارات)
//   4. يفتح قواعد بيانات Hive المحلية
//   5. يُنشئ جميع Providers ويضعها في MultiProvider
//   6. يُعرِّف كل Routes (مسارات التنقل) في التطبيق
// ============================================================

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'l10n/app_localizations.dart';
import 'package:provider/provider.dart'; 
import 'firebase_options.dart'; 
import 'package:google_fonts/google_fonts.dart';
import 'theme/app_theme.dart';
import 'package:hive_flutter/hive_flutter.dart';

// استيراد الصفحات
import 'screens/splash_screen.dart';
import 'screens/welcome_screen.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/sign_up_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/health_onboarding_screen.dart';
import 'screens/barcode_scanner_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/favorites_screen.dart';
import 'screens/notifications_screen.dart';

// استيراد الـ Providers
import 'providers/cart_provider.dart';
import 'providers/theme_provider.dart';
import 'providers/health_provider.dart';
import 'providers/symptom_provider.dart';
import 'providers/meal_provider.dart';
import 'providers/locale_provider.dart';
import 'services/notification_service.dart';
import 'services/sync_service.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:workmanager/workmanager.dart';

// ============================================================
// اسم المهمة الدورية للمزامنة في الخلفية
// هذا الاسم يُستخدم كمعرّف للـ Background Task الذي يُشغِّله Workmanager
// ============================================================
const syncTaskName = "syncOfflineDataTask";

// ============================================================
// BLOCK 1: callbackDispatcher — منفّذ المهام في الخلفية
// ============================================================
//
// @pragma('vm:entry-point') → تعليمة ضرورية تُخبر Dart compiler
//   بعدم حذف هذه الدالة أثناء التحسين (Tree Shaking)،
//   لأنها تُستدعى من خارج التطبيق (من Workmanager في الخلفية).
//
// 🔍 لماذا هي دالة منفصلة؟
//   لأن Workmanager يُشغّل المهام في Isolate (خيط تنفيذ مستقل)
//   منفصل عن الـ UI، لذلك يجب أن تكون دالة على مستوى الملف (Top-level).
//
// 🔍 ماذا تفعل هذه الدالة؟
//   عند تنفيذ مهمة الخلفية (كل 15 دقيقة)، تقوم بـ:
//   1. تهيئة Flutter Binding (ضروري قبل أي عملية في Flutter خارج الـ UI)
//   2. الاتصال بـ Firebase
//   3. فتح Hive Boxes
//   4. مزامنة البيانات المعلقة مع Firebase
// ============================================================
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      // تهيئة Flutter Binding — ضرورية عند تشغيل كود Flutter خارج main()
      WidgetsFlutterBinding.ensureInitialized();

      // تهيئة Firebase في الـ Background Isolate أيضاً
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );

      // فتح Hive في الخلفية لاسترجاع البيانات المعلقة
      await Hive.initFlutter();
      await Hive.openBox('settings');
      await Hive.openBox('health_profile');
      await Hive.openBox('symptoms');
      await Hive.openBox('meals');
      await Hive.openBox('chat_sessions');

      // مزامنة البيانات التي لم تُرفع لـ Firebase بسبب انقطاع الإنترنت
      await SyncService().syncPendingTasks();

      // إرجاع true يعني نجاح المهمة → Workmanager لن يُعيد المحاولة
      return Future.value(true);
    } catch (e) {
      print("Error in background task: $e");
      // إرجاع false يعني فشل المهمة → Workmanager قد يُعيد المحاولة
      return Future.value(false);
    }
  });
}

// ============================================================
// BLOCK 2: main() — دالة البداية الفعلية للتطبيق
// ============================================================
//
// 🔍 لماذا هي async؟
//   لأنها تحتوي على عمليات تستغرق وقتاً (await):
//   - الاتصال بـ Firebase
//   - تهيئة Workmanager
//   - تهيئة خدمة الإشعارات
//   - فتح قواعد بيانات Hive
//   يجب أن تنتهي كلها قبل تشغيل التطبيق.
//
// 🔍 ما معنى await؟
//   await تعني: "انتظر حتى تنتهي هذه العملية قبل الانتقال للسطر التالي".
//   بدون await، سينتقل البرنامج للسطر التالي فوراً والعملية لم تنتهِ بعد!
// ============================================================
void main() async {
  // ضروري قبل أي await في main() — يُجهّز Flutter لاستخدام القنوات الأصلية (Platform Channels)
  WidgetsFlutterBinding.ensureInitialized();
  
  // تهيئة Firebase — الاتصال بخدمات Google السحابية
  // DefaultFirebaseOptions.currentPlatform → يختار إعدادات Android أو iOS تلقائياً
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // ============================================================
  // تهيئة Workmanager — مكتبة المزامنة في الخلفية
  // callbackDispatcher هي الدالة التي ستُنفَّذ في الخلفية
  // isInDebugMode: false → لا تطبع logs إضافية في النسخة النهائية
  // ============================================================
  await Workmanager().initialize(
    callbackDispatcher,
    isInDebugMode: false,
  );
  
  // تسجيل مهمة دورية تتكرر كل 15 دقيقة (Periodic Task)
  // "1" → معرّف فريد للمهمة
  // syncTaskName → اسم المهمة (نفس ما يُستخدم في callbackDispatcher)
  // constraints → تنفيذ المهمة فقط عند وجود اتصال بالإنترنت
  await Workmanager().registerPeriodicTask(
    "1", 
    syncTaskName,
    frequency: const Duration(minutes: 15),
    constraints: Constraints(
      networkType: NetworkType.connected,
    ),
  );

  // تهيئة خدمة الإشعارات المحلية (flutter_local_notifications + timezone)
  await NotificationService().init();

  // ============================================================
  // تهيئة Hive — قاعدة البيانات المحلية (Offline Storage)
  //
  // 🔍 ما هو Hive؟
  //   قاعدة بيانات NoSQL محلية سريعة جداً تحفظ البيانات على
  //   الجهاز نفسه دون الحاجة للإنترنت. تعمل مثل مخزن مفاتيح-قيم.
  //
  // 🔍 ما هو Box؟
  //   الـ Box هو "مجلد البيانات" في Hive. كل Box يحفظ نوعاً معيناً
  //   من البيانات. نفتح كل Box مرة واحدة في البداية ثم نستخدمه لاحقاً.
  //
  // لدينا 5 Boxes:
  //   - 'settings' → إعدادات المستخدم (الثيم، اللغة، الأمان)
  //   - 'health_profile' → الملف الصحي (الوزن، الطول، الحالة، الماء)
  //   - 'symptoms' → سجل الأعراض المحفوظ محلياً
  //   - 'meals' → مفكرة الطعام المحفوظة محلياً
  //   - 'chat_sessions' → محادثات الذكاء الاصطناعي
  // ============================================================
  await Hive.initFlutter();
  await Hive.openBox('settings'); // للإعدادات العامة
  await Hive.openBox('health_profile'); // للبيانات الصحية
  await Hive.openBox('symptoms'); // لسجل الأعراض
  await Hive.openBox('meals'); // لمفكرة الطعام
  await Hive.openBox('chat_sessions'); // لسجل محادثات الذكاء الاصطناعي
  
  // ============================================================
  // BLOCK 3: runApp() — تشغيل التطبيق
  // ============================================================
  //
  // 🔍 ما هو MultiProvider؟
  //   MultiProvider هو Widget خاص يُتيح تسجيل أكثر من Provider
  //   في وقت واحد. الـ Providers تُسجَّل هنا مرة واحدة وتكون
  //   متاحة لجميع الصفحات والـ Widgets في التطبيق بالكامل.
  //
  // 🔍 ما هو ChangeNotifierProvider؟
  //   يُنشئ Provider من نوع ChangeNotifier ويجعله متاحاً للـ Widget Tree.
  //   create: (context) => CartProvider() → ينشئ نسخة جديدة من كل Provider.
  //
  // 🔍 لماذا نضع Providers هنا وليس في كل صفحة؟
  //   لأن هذه البيانات مشتركة بين صفحات متعددة. مثلاً: عربة التسوق
  //   تظهر في HomeScreen و CartScreen و ProductDetailsScreen معاً.
  // ============================================================
  runApp(
    MultiProvider(
      providers: [
        // عربة التسوق — تدير المنتجات والكميات والمجموع
        ChangeNotifierProvider(create: (context) => CartProvider()),
        // الثيم — يدير الوضع الفاتح/الداكن وحجم الخط
        ChangeNotifierProvider(create: (context) => ThemeProvider()),
        // الملف الصحي — يدير الماء والسعرات والبيانات الطبية والنقاط
        ChangeNotifierProvider(create: (context) => HealthProvider()),
        // الأعراض — يدير قائمة الأعراض المسجَّلة
        ChangeNotifierProvider(create: (context) => SymptomProvider()),
        // الوجبات — يدير مفكرة الطعام اليومية
        ChangeNotifierProvider(create: (context) => MealProvider()),
        // اللغة — يدير التبديل بين العربية والإنجليزية
        ChangeNotifierProvider(create: (context) => LocaleProvider()),
      ],
      child: const AllergyAssistantApp(),
    ),
  );
}

// ============================================================
// BLOCK 4: AllergyAssistantApp — الـ Widget الجذر للتطبيق
// ============================================================
//
// 🔍 ما هو StatelessWidget؟
//   Widget لا تحتاج لحالة داخلية (State). هي ثابتة بذاتها،
//   لكنها تستطيع القراءة من Providers ويُعاد بناؤها عند تغيّرها.
//
// 🔍 لماذا يمتد من StatelessWidget وليس StatefulWidget؟
//   لأن هذا الـ Widget نفسه لا يحتفظ بحالة خاصة — كل تغيير
//   يأتي من ThemeProvider و LocaleProvider عبر Provider.of().
// ============================================================
class AllergyAssistantApp extends StatelessWidget {
  const AllergyAssistantApp({super.key});

  @override
  Widget build(BuildContext context) {
    // الاستماع لـ ThemeProvider — عند تغيير الثيم، يُعاد بناء هذا الـ Widget
    // Provider.of<T>(context) → يجلب نسخة الـ Provider من الـ Widget Tree
    final themeProvider = Provider.of<ThemeProvider>(context);

    // الاستماع لـ LocaleProvider — عند تغيير اللغة، يُعاد بناء التطبيق بأكمله
    final localeProvider = Provider.of<LocaleProvider>(context);

    // ============================================================
    // MaterialApp — الـ Widget الذي يبني هيكل تطبيق Material Design
    //
    // 🔍 ما هو MaterialApp؟
    //   هو Widget يوفر البنية الأساسية لتطبيق Flutter:
    //   - يدير الـ Routes (مسارات التنقل)
    //   - يدير الـ Theme (المظهر)
    //   - يدير الـ Locale (اللغة)
    //   - يدير Debug Banner
    // ============================================================
    return MaterialApp(
      title: 'Ghidai-Dawaii | مساعد الحساسية',

      // إخفاء شريط Debug الأحمر في زاوية التطبيق
      debugShowCheckedModeBanner: false,

      // themeMode → يحدد ما إذا كان التطبيق في وضع فاتح أو داكن أو تلقائي
      // مرتبط مباشرة بـ ThemeProvider — عند تغييره، يتغير مظهر التطبيق فوراً
      themeMode: themeProvider.themeMode,

      // locale → اللغة الحالية للتطبيق (ar أو en)
      // مرتبط بـ LocaleProvider — عند تغييرها، يتغير اتجاه النصوص والترجمات
      locale: localeProvider.locale,

      // ============================================================
      // إعدادات الترجمة (Localization)
      //
      // 🔍 لماذا نحتاج هذا؟
      //   Flutter لا يعرف العربية أو الإنجليزية تلقائياً.
      //   نحتاج لتسجيل "مندوبي الترجمة" (Delegates) الذين يُترجمون:
      //   - AppLocalizations.delegate → ترجمات مشروعنا (ملفات ARB)
      //   - GlobalMaterialLocalizations → ترجمات Flutter المدمجة (مثل OK, Cancel)
      //   - GlobalWidgetsLocalizations → اتجاه الكتابة (RTL/LTR)
      //   - GlobalCupertinoLocalizations → مكونات iOS
      // ============================================================
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],

      // تحديد اللغات المدعومة في التطبيق
      supportedLocales: const [
        Locale('ar'), // العربية
        Locale('en'), // الإنجليزية
      ],

      // ============================================================
      // builder → يُغلّف كل الـ UI بـ MediaQuery مخصص
      //
      // 🔍 لماذا؟
      //   لتطبيق fontScale (حجم الخط المخصص) من ThemeProvider.
      //   MediaQuery.copyWith() تُنشئ نسخة جديدة من بيانات الشاشة
      //   مع تعديل textScaler فقط.
      //
      // 🔍 ما هو MediaQuery؟
      //   Widget يوفر معلومات عن الشاشة: الحجم، الاتجاه، إعدادات إمكانية الوصول.
      // ============================================================
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            // textScaler → يضرب حجم كل النصوص في التطبيق بقيمة fontScale
            textScaler: TextScaler.linear(themeProvider.fontScale),
          ),
          child: child!,
        );
      },

      // الثيمات — مُعرَّفة في app_theme.dart
      theme: AppTheme.lightTheme,      // الثيم الفاتح
      darkTheme: AppTheme.darkTheme,   // الثيم الداكن

      // ============================================================
      // BLOCK 5: Routes — مسارات التنقل في التطبيق
      //
      // 🔍 ما هي Routes؟
      //   كل route هو "اسم مسار" يرتبط بـ Widget (صفحة).
      //   مثال: Navigator.pushNamed(context, '/home')
      //   يُنتج HomeScreen().
      //
      // 🔍 ما هو initialRoute؟
      //   أول صفحة تظهر عند فتح التطبيق — هي SplashScreen.
      //   هي تتحقق من حالة تسجيل الدخول وتُوجِّه المستخدم.
      // ============================================================
      initialRoute: '/',
      routes: {
        '/': (context) => const SplashScreen(),          // شاشة التحميل (أول ما يرى المستخدم)
        '/welcome': (context) => const WelcomeScreen(),   // شاشة الترحيب
        '/login': (context) => const LoginScreen(),       // تسجيل الدخول
        '/signup': (context) => const SignUpScreen(),     // إنشاء حساب جديد
        '/home': (context) => const HomeScreen(),         // الصفحة الرئيسية
        '/profile': (context) => const ProfileScreen(),   // الملف الشخصي
        '/health_setup': (context) => const HealthOnboardingScreen(), // إعداد الملف الصحي
        '/scanner': (context) => const BarcodeScannerScreen(), // ماسح الباركود
        '/settings': (context) => const SettingsScreen(), // الإعدادات
        '/favorites': (context) => const FavoritesScreen(), // المفضلة
        '/notifications': (context) => const NotificationsScreen(), // الإشعارات
      },
    );
  }
}