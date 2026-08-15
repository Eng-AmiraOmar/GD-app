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

const syncTaskName = "syncOfflineDataTask";

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      WidgetsFlutterBinding.ensureInitialized();
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      await Hive.initFlutter();
      await Hive.openBox('settings');
      await Hive.openBox('health_profile');
      await Hive.openBox('symptoms');
      await Hive.openBox('meals');

      await SyncService().syncPendingTasks();
      return Future.value(true);
    } catch (e) {
      print("Error in background task: $e");
      return Future.value(false);
    }
  });
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // 🔔 تهيئة الـ Workmanager
  await Workmanager().initialize(
    callbackDispatcher,
    isInDebugMode: false,
  );
  
  await Workmanager().registerPeriodicTask(
    "1", 
    syncTaskName,
    frequency: const Duration(minutes: 15),
    constraints: Constraints(
      networkType: NetworkType.connected,
    ),
  );

  // 🔔 تهيئة خدمة الإشعارات
  await NotificationService().init();

  // 📦 تهيئة قاعدة البيانات المحلية (Hive)
  await Hive.initFlutter();
  await Hive.openBox('settings'); // للإعدادات العامة
  await Hive.openBox('health_profile'); // للبيانات الصحية
  await Hive.openBox('symptoms'); // لسجل الأعراض
  await Hive.openBox('meals'); // لمفكرة الطعام
  
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => CartProvider()),
        ChangeNotifierProvider(create: (context) => ThemeProvider()),
        ChangeNotifierProvider(create: (context) => HealthProvider()),
        ChangeNotifierProvider(create: (context) => SymptomProvider()),
        ChangeNotifierProvider(create: (context) => MealProvider()),
        ChangeNotifierProvider(create: (context) => LocaleProvider()),
      ],
      child: const AllergyAssistantApp(),
    ),
  );
}

class AllergyAssistantApp extends StatelessWidget {
  const AllergyAssistantApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final localeProvider = Provider.of<LocaleProvider>(context);

    return MaterialApp(
      title: 'Ghidai-Dawaii | مساعد الحساسية',
      debugShowCheckedModeBanner: false,
      themeMode: themeProvider.themeMode,
      locale: localeProvider.locale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('ar'),
        Locale('en'),
      ],
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(themeProvider.fontScale),
          ),
          child: child!,
        );
      },
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      initialRoute: '/',
      routes: {
        '/': (context) => const SplashScreen(),
        '/welcome': (context) => const WelcomeScreen(),
        '/login': (context) => const LoginScreen(),
        '/signup': (context) => const SignUpScreen(),
        '/home': (context) => const HomeScreen(),
        '/profile': (context) => const ProfileScreen(),
        '/health_setup': (context) => const HealthOnboardingScreen(),
        '/scanner': (context) => const BarcodeScannerScreen(),
        '/settings': (context) => const SettingsScreen(),
        '/favorites': (context) => const FavoritesScreen(),
        '/notifications': (context) => const NotificationsScreen(),
      },
    );
  }
}