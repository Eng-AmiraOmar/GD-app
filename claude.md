# 🤖 CLAUDE.md — AI Agent Instructions for Dawaey (NutriSafe)

> **This file is the single source of truth for any AI coding assistant working on this project.**
> Read it completely before making ANY changes.

---

## 📋 Project Identity

| Field            | Value                                                                 |
|------------------|-----------------------------------------------------------------------|
| **Name**         | Dawaey (NutriSafe) — غذائي دوائي                                     |
| **Description**  | منصة صحية وغذائية ذكية متكاملة تستهدف المستخدمين الذين يعانون من مشاكل هضمية وحساسية غذائية ومرض السكري في ليبيا |
| **Platform**     | Flutter (Android, iOS, Web, Windows)                                 |
| **Language**     | Dart (Flutter SDK ^3.7.2)                                            |
| **Min SDK**      | Android API 21+ / iOS 12+                                            |
| **Locale**       | Bilingual (Arabic 🇱🇾 primary RTL + English 🇬🇧 LTR)                |
| **Admin Email**  | `memehasan26999@gmail.com`                                                  |
| **Package Name** | `dawaey`                                                             |

---

## 🛠️ Technology Stack

### Core Framework
- **Flutter** (^3.7.2) with **Material 3** design system
- **Dart** as the primary language

### State Management
- **Provider** (^6.1.5+1) — ChangeNotifier pattern
  - `CartProvider` — سلة التسوق
  - `ThemeProvider` — الثيم (فاتح/غامق) + حجم الخط
  - `HealthProvider` — الملف الصحي + النقاط + الـ XP + الماء + السعرات
  - `SymptomProvider` — تتبع الأعراض
  - `MealProvider` — مفكرة الطعام
  - `LocaleProvider` — تبديل اللغة (عربي/إنجليزي)

### Backend & Cloud
- **Firebase Auth** (^6.3.0) — تسجيل الدخول (إيميل + كلمة مرور)
- **Cloud Firestore** (^6.3.0) — قاعدة البيانات السحابية
- **Firebase Storage** (^13.3.0) — رفع الصور
- **Firebase Messaging** (^16.2.0) — Push Notifications

### Local Database
- **Hive** (^2.2.3) + **Hive Flutter** (^1.1.0) — تخزين محلي بـ 4 boxes:
  - `settings` — الإعدادات العامة
  - `health_profile` — البيانات الصحية
  - `symptoms` — سجل الأعراض
  - `meals` — مفكرة الطعام
- **Shared Preferences** (^2.5.5) — إعدادات بسيطة

### External APIs
- **Spoonacular API** — وصفات دولية صحية
- **Groq AI (LLama 4 Scout)** — مستشار طبي ذكي + تحليل صور الطعام بالـ Vision
- **Edamam API** — معلومات غذائية
- **ImgBB API** — رفع الصور

### UI & Animation
- **Google Fonts** (^6.2.1) — خط Tajawal (عربي) كخط رئيسي
- **Flutter Animate** (^4.5.2) — أنيميشن سلس
- **Shimmer** (^3.0.0) — مؤشرات تحميل هيكلية
- **FL Chart** (^1.2.0) — رسوم بيانية
- **Confetti** (^0.7.0) — تأثيرات احتفالية
- **Lottie** (^3.1.0) — أنيميشن متقدم
- **Font Awesome Flutter** (^11.0.0) — أيقونات إضافية

### Background Processing
- **Workmanager** (^0.6.0) — مزامنة خلفية كل 15 دقيقة
- **Flutter Local Notifications** (^18.0.1) — إشعارات محلية مجدولة

### Other Packages
- **Mobile Scanner** (^6.0.4) — ماسح الباركود
- **PDF** (^3.11.1) + **Printing** (^5.13.2) — إنشاء تقارير PDF
- **Syncfusion Flutter PDF** (^25.1.35) — قراءة وتحليل ملفات PDF
- **File Picker** (^8.0.0) — اختيار ملفات
- **Share Plus** (^12.0.2) — مشاركة المحتوى
- **URL Launcher** (^6.3.2) — فتح روابط خارجية
- **Image Picker** (^1.2.1) — التقاط صور

---

## 🏗️ Architecture Style

### Pattern: Feature-Based Layered Architecture

```
lib/
├── main.dart                  # Entry point + MultiProvider setup + Routes
├── app_config.dart            # API keys & admin config (⚠️ SENSITIVE)
├── firebase_options.dart      # Firebase auto-generated config
│
├── models/                    # Data classes (fromMap/toMap pattern)
│   ├── product.dart
│   ├── recipe.dart
│   ├── user_profile.dart
│   ├── symptom.dart
│   ├── meal.dart
│   ├── app_order.dart
│   ├── review.dart
│   ├── shipping_address.dart
│   └── app_notification.dart
│
├── providers/                 # ChangeNotifier state management
│   ├── cart_provider.dart
│   ├── health_provider.dart   # ★ أهم Provider - يدير الملف الصحي كامل
│   ├── theme_provider.dart
│   ├── symptom_provider.dart
│   ├── meal_provider.dart
│   └── locale_provider.dart
│
├── services/                  # Business logic & API communication
│   ├── api_service.dart       # ★ الخدمة الأساسية (Spoonacular, Groq AI, Edamam)
│   ├── firebase_service.dart  # CRUD operations with Firestore
│   ├── notification_service.dart  # إشعارات ذكية مخصصة
│   ├── food_service.dart      # بيانات الأكلات الليبية والبدائل الصحية
│   ├── pdf_service.dart       # إنشاء تقارير PDF عربية
│   ├── local_db_service.dart  # Hive wrapper
│   ├── sync_service.dart      # مزامنة البيانات المعلقة
│   ├── ai_calorie_service.dart # حساب السعرات بالـ AI
│   └── auth_service.dart      # Authentication wrapper
│
├── screens/                   # UI pages (32 screen)
│   ├── splash_screen.dart
│   ├── welcome_screen.dart
│   ├── login_screen.dart
│   ├── sign_up_screen.dart
│   ├── forgot_password_screen.dart
│   ├── home_screen.dart           # ★ الداشبورد الرئيسي
│   ├── profile_screen.dart        # الملف الشخصي
│   ├── settings_screen.dart       # الإعدادات
│   ├── health_dashboard_screen.dart
│   ├── health_onboarding_screen.dart
│   ├── chat_screen.dart           # المستشار الطبي AI
│   ├── barcode_scanner_screen.dart # ماسح الباركود
│   ├── stores_screen.dart
│   ├── store_categories_screen.dart
│   ├── all_products_screen.dart
│   ├── product_details_screen.dart
│   ├── search_products_screen.dart
│   ├── all_recipes_screen.dart
│   ├── recipe_details_screen.dart
│   ├── libyan_food_screen.dart
│   ├── healthy_alternatives_screen.dart
│   ├── food_diary_screen.dart
│   ├── symptoms_screen.dart
│   ├── medications_screen.dart
│   ├── smart_planner_screen.dart
│   ├── cart_screen.dart
│   ├── checkout_screen.dart
│   ├── my_orders_screen.dart
│   ├── favorites_screen.dart
│   ├── notifications_screen.dart
│   ├── privacy_policy_screen.dart
│   └── admin_panel_screen.dart    # ★ لوحة الإدارة
│
├── widgets/                   # Reusable UI components
│   ├── custom_back_button.dart
│   ├── notification_settings_dialog.dart
│   ├── reviews_section.dart
│   └── social_button.dart
│
├── theme/
│   └── app_theme.dart         # AppColors + AppTheme (Light & Dark)
│
├── l10n/                      # Localization (ARB files)
│   └── app_localizations.dart
│
└── assets/                    # Static assets
```

### Data Flow Pattern
```
UI (Screen) → Provider (State) → Service (Logic) → Firebase/API/Hive
```

### Navigation Pattern
- Named routes defined in `main.dart`
- `Navigator.pushNamed()` for navigation
- 11 registered routes: `/`, `/welcome`, `/login`, `/signup`, `/home`, `/profile`, `/health_setup`, `/scanner`, `/settings`, `/favorites`, `/notifications`

---

## 📏 AI Agent Rules & Guidelines

### 🟢 DO (يجب):
1. **اتبع نمط الكود الموجود** — استخدم `Provider` + `ChangeNotifier` لإدارة الحالة. لا تُدخل BLoC أو Riverpod أو GetX.
2. **استخدم `AppColors`** من `theme/app_theme.dart` لجميع الألوان. لا تستخدم ألوان مباشرة (`Colors.red`).
3. **استخدم خط Tajawal** عبر `GoogleFonts.tajawal()` للنصوص العربية.
4. **اكتب التعليقات بالعربية** في الكود (نفس نمط المشروع الحالي).
5. **اتبع نمط fromMap/toMap** لجميع الـ Models مع التعامل مع `Timestamp` من Firestore.
6. **احفظ البيانات في Hive أولاً ثم Firebase** (Offline-First approach).
7. **استخدم `LocalDbService`** للتعامل مع Hive و `FirebaseService` للـ Firestore.
8. **أضف `addPendingTask`** عند فشل الاتصال بـ Firebase للمزامنة لاحقاً.
9. **استخدم Material 3** (`useMaterial3: true`).
10. **دعم RTL** — التطبيق يدعم العربية كلغة أساسية.
11. **استخدم `flutter_animate`** للأنيميشن بدلاً من الأنيميشن اليدوي.
12. **تحقق من `userId != null`** قبل أي عملية Firebase.
13. **استخدم الـ Shimmer** كـ loading placeholder بدلاً من CircularProgressIndicator العادي.

### 🔴 DON'T (ممنوع):
1. **لا تُغيّر `app_config.dart`** — يحتوي على مفاتيح API حساسة.
2. **لا تُغيّر `firebase_options.dart`** — ملف مُولّد تلقائياً.
3. **لا تُدخل state management جديد** (BLoC, Riverpod, GetX, etc.).
4. **لا تستخدم ألوان hardcoded** — استخدم `AppColors` أو `Theme.of(context)`.
5. **لا تكسر الـ Offline-First pattern** — احفظ في Hive قبل Firebase.
6. **لا تحذف التعليقات العربية الموجودة** في الكود.
7. **لا تُغيّر هيكل الملفات** بدون سبب واضح.
8. **لا تستخدم `print()` في Production** — استخدمه فقط للـ debugging مع emoji واضح (✅❌🔔).
9. **لا تُنشئ ملفات في `lib/` بدون وضعها في المجلد المناسب** (models/, services/, screens/, etc.).
10. **لا تستخدم `setState` في Screens** التي تستخدم Provider — استخدم `context.read` أو `context.watch`.

### 🟡 CONVENTIONS (اتفاقيات):
- **تسمية الملفات:** `snake_case.dart` (مثال: `health_dashboard_screen.dart`)
- **تسمية الكلاسات:** `PascalCase` (مثال: `HealthDashboardScreen`)
- **تسمية المتغيرات:** `camelCase` مع بادئة `_` للخاصة (مثال: `_waterIntake`)
- **Emoji في التعليقات:** استخدم emojis للتعليقات الرئيسية (🔔 للإشعارات، 📦 للتخزين، 🏆 للإنجازات، 💊 للأدوية)
- **Error Handling:** استخدم try-catch مع طباعة واضحة للخطأ
- **Null Safety:** استخدم `??` و `?.` بكثرة للتعامل مع البيانات القادمة من Firebase

### 🔒 Security Rules:
- `app_config.dart` يجب أن يكون في `.gitignore`
- `google-services.json` يجب أن يكون في `.gitignore`
- `GoogleService-Info.plist` يجب أن يكون في `.gitignore`
- لا ترفع أي API keys في الكود مباشرة

---

## 🗺️ Named Routes

```dart
'/':              SplashScreen
'/welcome':       WelcomeScreen
'/login':         LoginScreen
'/signup':        SignUpScreen
'/home':          HomeScreen
'/profile':       ProfileScreen
'/health_setup':  HealthOnboardingScreen
'/scanner':       BarcodeScannerScreen
'/settings':      SettingsScreen
'/favorites':     FavoritesScreen
'/notifications': NotificationsScreen
```

---

## 🧪 Testing
- Widget tests in `test/widget_test.dart`
- Run tests: `flutter test`
- Build: `flutter build apk --release`
- Run dev: `flutter run -d windows` or `flutter run -d chrome`

---

## 📚 Key Business Logic

### Health Score Calculation
- **BMR Formula:** Mifflin-St Jeor equation
  - Male: `(10 × weight) + (6.25 × height) - (5 × age) + 5`
  - Female: `(10 × weight) + (6.25 × height) - (5 × age) - 161`
- **Water Target:** `weight × 35 ml`
- **XP System:** Points for actions (5 XP per meal/water, 20 XP for goal completion, 50 XP for profile setup)
- **Level System:** `XP needed = level × 100`
- **Streak System:** Consecutive daily login tracking

### Supported Medical Conditions
- حساسية الجلوتين (Gluten Sensitivity)
- حساسية اللاكتوز (Lactose Intolerance)
- القولون العصبي (IBS)
- مرض السكري (Diabetes)
- دايت عام (General Diet)
