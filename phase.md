# 📋 PHASE.md — Development Phases for Dawaey (NutriSafe)

> **This file organizes the development into structured phases.**
> AI agents must complete each phase fully before moving to the next.
> Mark tasks as ✅ when completed, 🔄 when in progress, and ⬜ when pending.

---

## 📌 Phase Status Legend

| Symbol | Meaning         |
|--------|-----------------|
| ⬜     | لم يبدأ بعد      |
| 🔄     | جاري العمل عليه  |
| ✅     | مكتمل            |
| 🐛     | يحتاج إصلاح      |
| ⏸️     | معلق/مؤجل        |

---

## 🏗️ Phase 1: Foundation & Core Setup ✅
> **الأساس والبنية التحتية**
> *الهدف: تجهيز بيئة العمل والهيكل الأساسي*

- [x] إنشاء مشروع Flutter جديد باسم `dawaey`
- [x] إعداد Firebase (Auth, Firestore, Storage, Messaging)
- [x] إعداد `pubspec.yaml` مع جميع التبعيات
- [x] إنشاء هيكل المجلدات (models, providers, services, screens, widgets, theme)
- [x] إعداد نظام اللغات (l10n) — عربي + إنجليزي
- [x] إنشاء `app_config.dart` مع API keys
- [x] إعداد `firebase_options.dart`
- [x] إعداد `.gitignore` لحماية الملفات الحساسة

**📂 الملفات المتأثرة:** `pubspec.yaml`, `main.dart`, `firebase_options.dart`, `app_config.dart`, `.gitignore`

---

## 🎨 Phase 2: Theme & Design System ✅
> **نظام التصميم والهوية البصرية**
> *الهدف: إنشاء نظام ألوان وتصميم موحد*

- [x] إنشاء `AppColors` مع جميع الألوان (Light + Dark)
- [x] إنشاء `AppTheme` مع `lightTheme` و `darkTheme`
- [x] إعداد خط Tajawal عبر Google Fonts
- [x] تصميم الأزرار (ElevatedButton theme)
- [x] تصميم حقول الإدخال (InputDecoration theme)
- [x] إعداد `ThemeProvider` لتبديل الثيم
- [x] دعم تغيير حجم الخط (Font Scale)
- [x] تصميم Forest Dark Theme 🌲

**📂 الملفات المتأثرة:** `theme/app_theme.dart`, `providers/theme_provider.dart`

---

## 🔐 Phase 3: Authentication System ✅
> **نظام تسجيل الدخول والحسابات**
> *الهدف: تسجيل دخول آمن وسلس*

- [x] شاشة Splash مع أنيميشن
- [x] شاشة Welcome مع تصميم جذاب
- [x] شاشة Login (بريد إلكتروني + كلمة مرور)
- [x] شاشة Sign Up مع validation
- [x] شاشة Forgot Password
- [x] إنشاء `UserProfile` model
- [x] إنشاء ملف المستخدم في Firestore عند التسجيل
- [x] إعداد Named Routes في `main.dart`
- [x] تأمين وحماية نظام تسجيل الدخول (Input Validation, Rate Limiting, Progressive Lockout, Google Sign-In) 🛡️

**📂 الملفات المتأثرة:** `screens/splash_screen.dart`, `screens/welcome_screen.dart`, `screens/login_screen.dart`, `screens/sign_up_screen.dart`, `screens/forgot_password_screen.dart`, `models/user_profile.dart`, `utils/input_validators.dart`, `services/auth_security_service.dart`, `services/auth_service.dart`

---

## 🏥 Phase 4: Health Profile & Onboarding ✅
> **الملف الصحي والإعداد الأولي**
> *الهدف: جمع البيانات الصحية من المستخدم*

- [x] شاشة Health Onboarding متعددة الخطوات
- [x] اختيار الحالة الطبية (جلوتين، لاكتوز، قولون، سكري، دايت)
- [x] إدخال الأعراض والمحفزات
- [x] إدخال القياسات (وزن، طول، عمر، جنس)
- [x] حساب BMR وهدف السعرات تلقائياً
- [x] حساب هدف الماء اليومي
- [x] إنشاء `HealthProvider` مع كل الـ getters و setters
- [x] حفظ البيانات في Hive + Firebase
- [x] نظام النقاط والخبرة (XP/Level system)
- [x] نظام الأيام المتتالية (Streak system)

**📂 الملفات المتأثرة:** `screens/health_onboarding_screen.dart`, `providers/health_provider.dart`, `services/local_db_service.dart`

---

## 🏠 Phase 5: Home Dashboard ✅
> **الشاشة الرئيسية والداشبورد**
> *الهدف: واجهة رئيسية غنية بالمعلومات*

- [x] تصميم الداشبورد الرئيسي
- [x] بطاقة الحالة الصحية (Health Status Card)
- [x] عدادات الماء والسعرات الدائرية
- [x] قسم الوصفات المقترحة (أفقي)
- [x] قسم المتاجر القريبة
- [x] قسم الأكلات الليبية
- [x] Bottom Navigation Bar مع أنيميشن
- [x] Drawer جانبي مع معلومات المستخدم
- [x] إشعارات في الـ AppBar

**📂 الملفات المتأثرة:** `screens/home_screen.dart`

---

## 🛒 Phase 6: Store & Products System ✅
> **المتاجر والمنتجات الصحية**
> *الهدف: تصفح وشراء المنتجات الصحية*

- [x] شاشة المتاجر (Stores) مع خريطة تفاعلية
- [x] شاشة تصنيفات المتجر (Store Categories)
- [x] شاشة جميع المنتجات (All Products)
- [x] شاشة تفاصيل المنتج (Product Details)
- [x] شاشة البحث في المنتجات
- [x] إنشاء `Product` model
- [x] إنشاء `CartProvider` لسلة التسوق
- [x] شاشة السلة (Cart)
- [x] شاشة الدفع (Checkout)
- [x] شاشة طلباتي (My Orders)
- [x] مزامنة السلة السحابية
- [x] نظام التقييمات والمراجعات

**📂 الملفات المتأثرة:** `screens/stores_screen.dart`, `screens/store_categories_screen.dart`, `screens/all_products_screen.dart`, `screens/product_details_screen.dart`, `screens/search_products_screen.dart`, `screens/cart_screen.dart`, `screens/checkout_screen.dart`, `screens/my_orders_screen.dart`, `models/product.dart`, `models/app_order.dart`, `models/review.dart`, `models/shipping_address.dart`, `providers/cart_provider.dart`, `widgets/reviews_section.dart`

---

## 🍽️ Phase 7: Recipes & Food System ✅
> **الوصفات والأكلات الصحية**
> *الهدف: استكشاف وصفات صحية مناسبة*

- [x] شاشة جميع الوصفات (All Recipes) — من Spoonacular API
- [x] شاشة تفاصيل الوصفة (Recipe Details)
- [x] شاشة الأكلات الليبية (Libyan Food) — بيانات محلية
- [x] شاشة البدائل الصحية (Healthy Alternatives)
- [x] إنشاء `Recipe` model
- [x] إنشاء `FoodService` للأكلات الليبية
- [x] نظام المفضلة (Favorites)
- [x] شاشة المفضلة
- [x] تصفية الوصفات حسب الحالة الصحية (suitableFor)

**📂 الملفات المتأثرة:** `screens/all_recipes_screen.dart`, `screens/recipe_details_screen.dart`, `screens/libyan_food_screen.dart`, `screens/healthy_alternatives_screen.dart`, `screens/favorites_screen.dart`, `models/recipe.dart`, `services/food_service.dart`, `services/api_service.dart`

---

## 📝 Phase 8: Health Tracking & Logs ✅
> **تتبع الصحة والسجلات اليومية**
> *الهدف: تسجيل ومراقبة الحالة الصحية*

- [x] شاشة مفكرة الطعام (Food Diary)
- [x] شاشة تتبع الأعراض (Symptoms Log)
- [x] شاشة الأدوية (Medications)
- [x] شاشة لوحة الصحة (Health Dashboard) مع رسوم بيانية
- [x] إنشاء `Symptom` model
- [x] إنشاء `Meal` model
- [x] إنشاء `SymptomProvider` و `MealProvider`
- [x] تتبع الماء (Water Tracking) مع undo
- [x] تتبع السعرات (Calorie Tracking)
- [x] إنشاء تقرير PDF صحي باللغة العربية
- [x] عرض سجل السعرات الأسبوعي (Weekly Chart)

**📂 الملفات المتأثرة:** `screens/food_diary_screen.dart`, `screens/symptoms_screen.dart`, `screens/medications_screen.dart`, `screens/health_dashboard_screen.dart`, `models/symptom.dart`, `models/meal.dart`, `providers/symptom_provider.dart`, `providers/meal_provider.dart`, `services/pdf_service.dart`

---

## 🤖 Phase 9: AI Features ✅
> **ميزات الذكاء الاصطناعي**
> *الهدف: مستشار طبي ذكي ومُخطط وجبات*

- [x] شاشة المحادثة الذكية (AI Chat Screen) مع Groq API
- [x] تحليل صور الطعام بالـ Vision model
- [x] حساب السعرات بالذكاء الاصطناعي
- [x] ماسح الباركود الذكي (Barcode Scanner)
- [x] تحليل مدى ملاءمة المنتج للحالة الصحية
- [x] المُخطط الذكي (Smart Planner)
- [x] إنشاء `ApiService` مع Spoonacular + Groq
- [x] إنشاء `AiCalorieService`

**📂 الملفات المتأثرة:** `screens/chat_screen.dart`, `screens/barcode_scanner_screen.dart`, `screens/smart_planner_screen.dart`, `services/api_service.dart`, `services/ai_calorie_service.dart`

---

## 🔔 Phase 10: Notifications & Background Sync ✅
> **الإشعارات والمزامنة الخلفية**
> *الهدف: إشعارات ذكية ومزامنة تلقائية*

- [x] إعداد `flutter_local_notifications`
- [x] إعداد `Workmanager` للمزامنة الخلفية (كل 15 دقيقة)
- [x] إشعارات تذكير بشرب الماء
- [x] إشعارات تذكير بالأدوية (مخصصة)
- [x] إشعارات إنجاز الأهداف (ماء، سعرات)
- [x] إشعارات صحية مخصصة حسب الحالة الطبية
- [x] شاشة الإشعارات (Notifications Screen)
- [x] حوار إعدادات الإشعارات
- [x] إنشاء `NotificationService`
- [x] إنشاء `SyncService`
- [x] Offline-First pattern مع pending tasks

**📂 الملفات المتأثرة:** `services/notification_service.dart`, `services/sync_service.dart`, `screens/notifications_screen.dart`, `widgets/notification_settings_dialog.dart`, `models/app_notification.dart`

---

## 🛡️ Phase 11: Admin Panel & Settings ✅
> **لوحة الإدارة والإعدادات**
> *الهدف: أدوات إدارة شاملة وإعدادات متقدمة*

- [x] لوحة تحكم المسؤول (Admin Panel)
- [x] إضافة/تعديل/حذف المنتجات
- [x] إضافة/تعديل/حذف الوصفات
- [x] إدارة المتاجر
- [x] إرسال إشعارات مخصصة للمستخدمين
- [x] شاشة الإعدادات (Settings)
- [x] تبديل الثيم (فاتح/غامق)
- [x] تبديل اللغة (عربي/إنجليزي)
- [x] تغيير حجم الخط
- [x] شاشة سياسة الخصوصية
- [x] تسجيل الخروج وتصفير البيانات

**📂 الملفات المتأثرة:** `screens/admin_panel_screen.dart`, `screens/settings_screen.dart`, `screens/privacy_policy_screen.dart`

---

## 🧪 Phase 12: Testing, Polishing & Documentation ✅
> **الاختبار والتلميع والتوثيق**
> *الهدف: تطبيق مستقر وجاهز للإطلاق*

- [x] كتابة Widget Tests
- [x] إنشاء ERD diagram
- [x] كتابة README.md شامل
- [x] إنشاء Roadmap.md
- [x] إنشاء Project Documentation Template
- [x] مراجعة الأداء وتحسين التحميل
- [x] اختبار Dark Mode على جميع الشاشات
- [x] اختبار RTL على جميع الشاشات
- [x] بناء APK للإنتاج (`flutter build apk --release`)
- [x] تنظيف الكود وإزالة الـ dead code

**📂 الملفات المتأثرة:** `test/widget_test.dart`, `README.md`, `roadmap.md`, `Project_Documentation_Template.md`

---

## 🚀 Phase 13: Future Enhancements ⬜
> **التحسينات المستقبلية**
> *الهدف: تطوير مستمر بناءً على ردود المستخدمين*

- [ ] نظام التقييمات الحقيقي المتقدم
- [ ] محرك البحث الذكي (Algolia أو مشابه)
- [ ] توسيع قاعدة المتاجر (50+ متجر)
- [ ] AI Meal Planner (جدول أسبوعي كامل)
- [ ] قارئ المكونات OCR
- [ ] تكامل Apple Health / Google Fit
- [ ] الدفع الإلكتروني (سداد، تداول)
- [ ] نظام العروض والخصومات
- [ ] اشتراكات Premium
- [ ] خدمة التوصيل مع تتبع حي
- [ ] منتدى التجارب والمجتمع الصحي
- [ ] المسابقات الصحية الجماعية
- [ ] نسخة الأطباء (Doctor Dashboard)

**📂 مرجع:** `roadmap.md`

---

## 📊 Phase Summary

| Phase | Name                         | Status | Screens | Files |
|-------|------------------------------|--------|---------|-------|
| 1     | Foundation & Core Setup      | ✅     | 0       | 5+    |
| 2     | Theme & Design System        | ✅     | 0       | 2     |
| 3     | Authentication System        | ✅     | 5       | 6     |
| 4     | Health Profile & Onboarding  | ✅     | 1       | 3     |
| 5     | Home Dashboard               | ✅     | 1       | 1     |
| 6     | Store & Products System      | ✅     | 7       | 12    |
| 7     | Recipes & Food System        | ✅     | 5       | 6     |
| 8     | Health Tracking & Logs       | ✅     | 4       | 7     |
| 9     | AI Features                  | ✅     | 3       | 4     |
| 10    | Notifications & Background   | ✅     | 1       | 5     |
| 11    | Admin Panel & Settings       | ✅     | 3       | 3     |
| 12    | Testing & Documentation      | ✅     | 0       | 5     |
| 13    | Future Enhancements          | ⬜     | —       | —     |

**Total: 32 Screens | 9 Models | 9 Services | 6 Providers | 4 Widgets**

---

## ⚙️ AI Agent Workflow for New Phases

When an AI agent starts working on a new feature or enhancement:

1. **Read `claude.md`** — فهم القواعد والمعايير
2. **Read `schema.md`** — فهم هيكل البيانات
3. **Read `ui-design.md`** — فهم نظام التصميم
4. **Check this file** — تحديد المرحلة الحالية والمهمة القادمة
5. **Create a branch** — `feature/phase-XX-description`
6. **Implement** — اتبع الأنماط الموجودة في الكود
7. **Test** — `flutter test` + manual testing
8. **Update this file** — حدّث حالة المهام
9. **Commit** — رسالة واضحة بالعربية والإنجليزية

---

> [!IMPORTANT]
> **قاعدة ذهبية:** كل مرحلة يجب أن تكون مستقلة ومكتملة ذاتياً. لا تبدأ مرحلة جديدة قبل إتمام المرحلة الحالية بالكامل.
