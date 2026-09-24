// ============================================================
// الملف: screens/home_screen.dart
// الوظيفة: الشاشة الرئيسية للتطبيق (لوحة القيادة)
// المكانة: Screen Layer — قلب التطبيق وواجهته الأساسية
//
// 🎯 ما الذي يفعله هذا الملف؟
//   1. يُدير التنقل بين الصفحات الرئيسية الـ 5 (BottomNavigationBar).
//   2. يعرض لوحة تحكم صحية (الماء، السعرات، تقييم الحالة).
//   3. يُشغِّل أنيميشن احتفالي (Confetti) عند تحقيق هدف صحي.
//   4. يعرض قائمة جانبية (Drawer) مليئة بأدوات متقدمة.
//   5. يجلب ويعرض وصفات مقترحة بناءً على حالة المستخدم الصحية.
//
// 🔍 تصميم هذه الشاشة (StatefulWidget):
//   لأنها تدير `_selectedIndex` وتستمع لتحديثات `HealthProvider`.
// ============================================================

import 'package:flutter/material.dart';
import 'dart:math';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:confetti/confetti.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/recipe.dart';
import '../services/api_service.dart';
import 'package:provider/provider.dart';
import 'recipe_details_screen.dart';
import '../providers/theme_provider.dart';
import '../providers/health_provider.dart';
import '../providers/locale_provider.dart';
import '../l10n/app_localizations.dart';
import 'profile_screen.dart';
import 'admin_panel_screen.dart';
import 'notifications_screen.dart';
import 'symptoms_screen.dart';
import 'food_diary_screen.dart';
import 'stores_screen.dart';
import 'all_products_screen.dart';
import 'libyan_food_screen.dart';
import 'all_recipes_screen.dart';
import 'healthy_alternatives_screen.dart';
import 'favorites_screen.dart';
import 'store_categories_screen.dart';
import 'cart_screen.dart';
import 'chat_screen.dart';
import 'smart_planner_screen.dart';
import '../widgets/notification_settings_dialog.dart';
import 'my_orders_screen.dart';
import '../providers/cart_provider.dart';
import '../app_config.dart';
import 'medications_screen.dart';
import '../theme/app_theme.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // ============================================================
  // BLOCK 1: المتغيرات
  //
  // 🔍 _selectedIndex: يحدد أي صفحة معروضة في BottomNavigationBar
  // 🔍 _confettiController: يتحكم في أنيميشن القصاصات الورقية (احتفال)
  // 🔍 _lastWater / _lastCalories: يتتبع القيم السابقة لمعرفة متى نحتفل
  // 🔍 _recipesFuture:
  //   لماذا Future nullable بدلاً من استدعاء API مباشرة في الـ UI؟
  //   لمنع إعادة استدعاء الـ API في كل مرة يتم فيها بناء الشاشة (rebuild).
  //   هذا يوفر باقة الإنترنت ويُسرع التطبيق جداً.
  // ============================================================
  int _selectedIndex = 0;
  static const kPrimaryColor = Color(0xFF1E6F5C);
  static const kBackgroundColor = Color(0xFFF8F9FA);

  late ConfettiController _confettiController;
  int _lastWater = 0;
  int _lastCalories = 0;

  // nullable بدل late — يمنع LateInitializationError في أول frame
  Future<List<Recipe>>? _recipesFuture;
  HealthProvider? _healthProvider;

  // ============================================================
  // BLOCK 2: initState() — إعداد الشاشة
  //
  // 🔍 WidgetsBinding.instance.addPostFrameCallback:
  //   يُنفذ الكود المكتوب بداخله مرة واحدة فقط *بعد* رسم الشاشة لأول مرة.
  //   نستخدمه هنا لأننا نحتاج الوصول لـ context (Provider) ولا يمكننا
  //   فعل ذلك بشكل مباشر داخل initState قبل بناء الشاشة.
  // ============================================================
  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(duration: const Duration(seconds: 3));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final health = Provider.of<HealthProvider>(context, listen: false);
      _healthProvider = health;
      _lastWater = health.waterIntake;
      _lastCalories = health.caloriesIntake;

      // جلب الوصفات مرة واحدة وحفظها في المتغير المستقبلي
      _recipesFuture = ApiService().getSafeRecipes(diet: health.condition);

      // الاستماع لتحديثات الصحة لتشغيل الأنيميشن عند تحقيق الهدف
      health.addListener(_onHealthUpdate);
    });
  }

  // ============================================================
  // BLOCK 3: _onHealthUpdate() — مراقبة الأهداف الصحية
  //
  // 🔍 كيف نعرف أن المستخدم حقق هدفه للتو؟
  //   إذا كانت القيمة الحالية (waterIntake) >= الهدف
  //   والقيمة السابقة (_lastWater) < الهدف
  //   بهذه الطريقة لا نحتفل في كل مرة يُسجل فيها ماء بعد تجاوز الهدف.
  // ============================================================
  void _onHealthUpdate() {
    if (!mounted) return;
    
    final health = Provider.of<HealthProvider>(context, listen: false);
    if (health.waterIntake >= health.targetWater && _lastWater < health.targetWater) {
      _confettiController.play(); // تشغيل الاحتفال 🎉
    }
    if (health.caloriesIntake >= health.targetCalories && _lastCalories < health.targetCalories) {
      _confettiController.play();
    }
    _lastWater = health.waterIntake;
    _lastCalories = health.caloriesIntake;
  }

  // ============================================================
  // BLOCK 4: dispose() — تنظيف الذاكرة
  //
  // ⚠️ مهم جداً (Memory Leak Fix):
  //   _healthProvider?.removeListener(_onHealthUpdate)
  //   إذا لم نُزِل المستمع، فإن الـ Provider سيستمر في محاولة استدعاء
  //   الدالة حتى لو تم إغلاق HomeScreen → هذا يُسبب Crash.
  // ============================================================
  @override
  void dispose() {
    _healthProvider?.removeListener(_onHealthUpdate); // إزالة المستمع
    _confettiController.dispose();
    super.dispose();
  }

  // ============================================================
  // BLOCK 5: build() — بناء الهيكل الأساسي للرئيسية
  //
  // 🔍 List<Widget> _bottomPages:
  //   هذه قائمة الشاشات المرتبطة بشريط التنقل السفلي.
  //   _selectedIndex (من 0 إلى 4) يُحدد أي شاشة نرى في الـ body.
  //
  // 🔍 Stack:
  //   نضع ConfettiWidget فوق Scaffold لكي تتساقط القصاصات فوق
  //   كل العناصر في الشاشة.
  //
  // 🔍 Scaffold:
  //   - drawer: القائمة الجانبية المليئة بالخيارات
  //   - appBar: الشريط العلوي (يُعرض فقط في الرئيسية، الشاشات
  //             الأخرى لها أشرطتها الخاصة).
  //   - body: الشاشة الحالية من _bottomPages
  //   - bottomNavigationBar: شريط التنقل السفلي المخصص _buildAnimatedNavBar
  //   - floatingActionButton: زر الدردشة مع الذكاء الاصطناعي (اسأل طبيبك)
  // ============================================================
  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final userName = user?.displayName ?? 'ضيف';
    final userEmail = user?.email ?? '';
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // الصفحات الـ 5 لشريط التنقل
    final List<Widget> _bottomPages = [
      _buildHomeContent(context, kPrimaryColor, userName), // الرئيسية 0
      const StoreCategoriesScreen(),                         // المتجر 1
      const AllRecipesScreen(isTab: true),                   // الوصفات 2
      const CartScreen(),                                    // السلة 3
      const ProfileScreen(),                                 // حسابي 4
    ];

    return Stack(
      children: [
        Scaffold(
          resizeToAvoidBottomInset: false, // لا ترفع الشاشة عند ظهور الكيبورد
          backgroundColor: isDark ? AppColors.darkBackground : kBackgroundColor,
          drawer: _buildPremiumDrawer(context, userName, userEmail, l10n, isDark),
          appBar: _selectedIndex == 0 ? AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            centerTitle: false,
            title: _buildAppLogo(size: 26),
            actions: [
              IconButton(icon: Icon(Icons.notifications_active_outlined, color: kPrimaryColor), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const NotificationsScreen()))),
              IconButton(icon: Icon(Icons.favorite_border_rounded, color: kPrimaryColor), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const FavoritesScreen()))),
              const SizedBox(width: 8),
            ],
          ) : null, // AppBar مخصص يظهر في الشاشة الأولى فقط
          body: _bottomPages[_selectedIndex], // تبديل المحتوى حسب الـ index
          bottomNavigationBar: _buildAnimatedNavBar(context, isDark, l10n),
          floatingActionButton: _selectedIndex == 0 ? FloatingActionButton.extended(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const ChatScreen())),
            backgroundColor: kPrimaryColor,
            elevation: 6,
            icon: const Icon(Icons.psychology_rounded, color: Colors.white),
            label: const Text('اسأل طبيبك', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
          ) : null,
        ),
        // أنيميشن الاحتفال (فوق الشاشة)
        Align(
          alignment: Alignment.topCenter,
          child: ConfettiWidget(
            confettiController: _confettiController,
            blastDirection: pi / 2, // للأسفل (90 درجة)
            maxBlastForce: 5,
            minBlastForce: 2,
            emissionFrequency: 0.05,
            numberOfParticles: 50,
            gravity: 0.1,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // BLOCK 6: _buildAnimatedNavBar() — شريط التنقل السفلي المخصص
  //
  // 🔍 لماذا نصممه بأنفسنا بدلاً من BottomNavigationBar الجاهز؟
  //   1. تصميم عائم (Floating) بزوايا مستديرة (borderRadius).
  //   2. أنيميشن قفز (translationValues) عند التحديد.
  //   3. إمكانية عرض شارة صغيرة (Badge) حمراء لعدد عناصر السلة.
  //
  // 🔍 Consumer<CartProvider>:
  //   يستمع لـ CartProvider ويُحدِّث الـ Widget الخاص بالسلة
  //   فقط (دون إعادة بناء الشاشة كلها) عندما يُضيف المستخدم عنصراً.
  //
  // 🔍 AnimatedContainer:
  //   يتحرك صعوداً (translationValues(0, -4, 0)) عندما يكون
  //   العنصر هو الـ isSelected بسلاسة تامة.
  // ============================================================
  Widget _buildAnimatedNavBar(BuildContext context, bool isDark, AppLocalizations l10n) {
    final items = [
      _NavItem(icon: Icons.home_filled, label: l10n.home),
      _NavItem(icon: Icons.storefront_rounded, label: l10n.store),
      _NavItem(icon: Icons.restaurant_menu_rounded, label: l10n.recipes),
      _NavItem(icon: Icons.shopping_cart_rounded, label: l10n.cart, isCart: true),
      _NavItem(icon: Icons.person_rounded, label: l10n.profile),
    ];

    return SafeArea(
      child: Container(
        margin: const EdgeInsets.only(left: 16, right: 16, bottom: 16), // هوامش لجعله عائماً
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : Colors.white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.4 : 0.12),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Consumer<CartProvider>(
          builder: (context, cart, _) => Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(items.length, (i) {
              final item = items[i];
              final isSelected = _selectedIndex == i;
              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _selectedIndex = i), // تغيير الصفحة
                  behavior: HitTestBehavior.opaque,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // أيقونة قفازة وملونة عند التحديد
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOutBack, // يرتد قليلاً عند القفز
                          transform: isSelected ? Matrix4.translationValues(0, -4, 0) : Matrix4.identity(),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: isSelected ? kPrimaryColor : Colors.transparent,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: isSelected ? kPrimaryColor.withOpacity(0.5) : Colors.transparent,
                                blurRadius: 10,
                                offset: const Offset(0, 5),
                              )
                            ],
                          ),
                          child: item.isCart && cart.itemCount > 0
                            ? Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Icon(item.icon, color: isSelected ? Colors.white : Colors.grey, size: 24),
                                  // الشارة الحمراء لعدد العناصر (Badge)
                                  Positioned(
                                    right: -6, top: -6,
                                    child: Container(
                                      padding: const EdgeInsets.all(3),
                                      decoration: const BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle),
                                      child: Text('${cart.itemCount}', style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
                                    ),
                                  ),
                                ],
                              )
                            : Icon(item.icon, color: isSelected ? Colors.white : Colors.grey, size: 24),
                        ),
                        // نص قفاز مع الأيقونة
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          transform: isSelected ? Matrix4.translationValues(0, -2, 0) : Matrix4.identity(),
                          child: Text(
                            item.label,
                            style: TextStyle(
                              fontSize: 10,
                              fontFamily: 'Tajawal',
                              color: isSelected ? kPrimaryColor : Colors.grey,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // BLOCK 7: _buildPremiumDrawer() — القائمة الجانبية (Drawer)
  //
  // 🔍 تحتوي على جميع أقسام التطبيق الفرعية مقسمة لمجموعات.
  // 🔍 AppConfig.adminEmail:
  //   إذا كان إيميل المستخدم يساوي إيميل المسؤول المُعرّف في النظام،
  //   يظهر له خيار "لوحة المسؤول". غير ذلك يُخفى.
  // ============================================================
  Widget _buildPremiumDrawer(BuildContext context, String name, String email, AppLocalizations l10n, bool isDark) {
    return Drawer(
      backgroundColor: isDark ? AppColors.darkElevated : Colors.white,
      child: Column(
        children: [
          _buildDrawerHeader(name, email, isDark),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              children: [
                _buildDrawerSectionTitle('الصحة الشخصية'),
                _buildDrawerItem(Icons.campaign_outlined, 'مركز التنبيهات', () => Navigator.push(context, MaterialPageRoute(builder: (context) => const NotificationsScreen()))),
                _buildDrawerItem(Icons.health_and_safety_outlined, l10n.healthProfile, () => Navigator.pushNamed(context, '/health_setup')),
                _buildDrawerItem(Icons.medication_liquid_rounded, 'جدول الأدوية والتنبيهات', () => Navigator.push(context, MaterialPageRoute(builder: (context) => const MedicationsScreen()))),
                _buildDrawerItem(Icons.history_edu_outlined, l10n.symptomsLog, () => Navigator.push(context, MaterialPageRoute(builder: (context) => const SymptomsScreen()))),
                _buildDrawerItem(Icons.restaurant_outlined, l10n.foodDiary, () => Navigator.push(context, MaterialPageRoute(builder: (context) => const FoodDiaryScreen()))),
                _buildDrawerItem(Icons.soup_kitchen_rounded, 'أكلات ليبية صحية', () => Navigator.push(context, MaterialPageRoute(builder: (context) => const LibyanFoodScreen()))),
                
                _buildDrawerSectionTitle('التسوق والمتاجر'),
                _buildDrawerItem(Icons.storefront_outlined, 'المتجر الشامل', () => setState(() => _selectedIndex = 1)),
                _buildDrawerItem(Icons.qr_code_scanner_rounded, l10n.smartScanner, () => Navigator.pushNamed(context, '/scanner')),
                _buildDrawerItem(Icons.map_outlined, l10n.storesAndMaps, () => Navigator.push(context, MaterialPageRoute(builder: (context) => const StoresScreen()))),
                _buildDrawerItem(Icons.receipt_long_outlined, 'طلباتي', () => Navigator.push(context, MaterialPageRoute(builder: (context) => const MyOrdersScreen()))),
                
                if (email.trim().toLowerCase() == AppConfig.adminEmail) ...[
                  _buildDrawerSectionTitle('أدوات المسؤول'),

                  _buildDrawerItem(Icons.admin_panel_settings_outlined, 'لوحة المسؤول', () => Navigator.push(context, MaterialPageRoute(builder: (context) => const AdminPanelScreen())), color: Colors.blueGrey),
                ],
                _buildDrawerItem(Icons.settings_outlined, l10n.settings, () {
                  Navigator.pop(context); // إغلاق الدرج
                  Navigator.pushNamed(context, '/settings');
                }),
              ],
            ),
          ),
          const Divider(),
          _buildDrawerItem(Icons.logout_rounded, l10n.logout, () => _signOut(context), color: Colors.redAccent),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildDrawerHeader(String name, String email, bool isDark) {
    final user = FirebaseAuth.instance.currentUser;
    return Container(
      padding: const EdgeInsets.only(top: 60, left: 20, right: 20, bottom: 20),
      decoration: BoxDecoration(color: kPrimaryColor.withOpacity(0.05)),
      child: Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: kPrimaryColor,
            backgroundImage: (user?.photoURL != null && user!.photoURL!.isNotEmpty) ? NetworkImage(user.photoURL!) : null,
            child: (user?.photoURL == null || user!.photoURL!.isEmpty) ? const Icon(Icons.person, color: Colors.white, size: 30) : null,
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, fontFamily: 'Tajawal')),
                Text(email, style: TextStyle(color: Colors.grey, fontSize: 12, overflow: TextOverflow.ellipsis)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawerSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 10, left: 10, right: 10),
      child: Text(title, style: TextStyle(color: Colors.grey[600], fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
    );
  }

  Widget _buildAppLogo({double size = 40}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.eco_rounded, color: kPrimaryColor, size: size),
        const SizedBox(width: 8),
        Text(
          AppLocalizations.of(context)!.appTitle,
          style: TextStyle(
            fontSize: size * 0.8,
            fontWeight: FontWeight.bold,
            color: kPrimaryColor,
            fontFamily: 'Tajawal',
          ),
        ),
      ],
    );
  }

  Widget _buildDrawerItem(IconData icon, String title, VoidCallback onTap, {Color? color}) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: color ?? kPrimaryColor, size: 22),
      title: Text(title, style: TextStyle(fontSize: 14, fontFamily: 'Tajawal', color: color)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      dense: true,
    );
  }

  // ============================================================
  // BLOCK 8: _buildHomeContent() — محتوى صفحة الرئيسية (index = 0)
  //
  // 🔍 RefreshIndicator:
  //   يتيح تحديث الشاشة عند السحب للأسفل.
  //   استدعينا Future.delayed(800ms) لإعطاء إحساس بالتحديث
  //   ثم استدعينا setState({}) لفرض رسم الواجهة من جديد.
  //
  // 🔍 AlwaysScrollableScrollPhysics:
  //   حتى لو كان المحتوى لا يملأ الشاشة، يظل قابلاً للسحب لكي يعمل
  //   مؤشر الـ RefreshIndicator.
  // ============================================================
  Widget _buildHomeContent(BuildContext context, Color primaryColor, String userName) {
    final l10n = AppLocalizations.of(context)!;
    return RefreshIndicator(
      color: kPrimaryColor,
      onRefresh: () async {
        setState(() {}); // فرض إعادة البناء
        await Future.delayed(const Duration(milliseconds: 800)); // محاكاة عملية جلب
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(), // لضمان عمل السحب للأسفل
        child: Column(
          children: [
            _buildTimeBasedGreeting(userName),  // تحية مخصصة حسب الوقت
            _buildTopBanner(context, l10n),     // بنر المنتجات
            _buildStatCard(context, l10n),      // بطاقة السعرات والماء
            const SizedBox(height: 10),
            _buildCategoryStrip(context, l10n), // دوائر الأصناف الأفقية
            _buildTipSection(context, l10n),    // نصيحة اليوم العشوائية
            _buildSuggestedRecipes(context, l10n), // قائمة الوصفات المقترحة
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeBasedGreeting(String userName) {
    final hour = DateTime.now().hour;
    String greeting;
    String subGreeting;
    IconData timeIcon;
    Color iconColor;

    if (hour < 12) {
      greeting = 'صباح الخير، $userName!';
      subGreeting = 'كيف فطورك اليوم؟ نتمنى لك يوماً صحياً ومشرقاً.';
      timeIcon = Icons.wb_sunny_rounded;
      iconColor = Colors.orangeAccent;
    } else if (hour < 18) {
      greeting = 'مساء الخير، $userName!';
      subGreeting = 'لا تنسَ شرب الماء وتناول وجبة خفيفة صحية.';
      timeIcon = Icons.cloud_rounded;
      iconColor = Colors.lightBlueAccent;
    } else {
      greeting = 'مساء الخير، $userName!';
      subGreeting = 'وقت الراحة والاسترخاء، تجنب الوجبات الثقيلة قبل النوم.';
      timeIcon = Icons.nightlight_round;
      iconColor = Colors.indigoAccent;
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: kPrimaryColor.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(greeting, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
                const SizedBox(height: 6),
                Text(subGreeting, style: const TextStyle(fontSize: 13, color: Colors.grey, fontFamily: 'Tajawal', height: 1.4)),
              ],
            ),
          ),
          const SizedBox(width: 15),
          Icon(timeIcon, color: iconColor, size: 45)
              .animate(onPlay: (controller) => controller.repeat())
              .shimmer(duration: 2000.ms, delay: 500.ms)
              .moveY(begin: -2, end: 2, duration: 1500.ms, curve: Curves.easeInOut)
              .then()
              .moveY(begin: 2, end: -2, duration: 1500.ms, curve: Curves.easeInOut),
        ],
      ),
    );
  }

  Widget _buildTopBanner(BuildContext context, AppLocalizations l10n) {
    return Container(
      width: double.infinity,
      height: 180,
      margin: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(25),
        image: const DecorationImage(
          image: NetworkImage('https://images.unsplash.com/photo-1543339308-43e59d6b73a6?auto=format&fit=crop&w=800&q=80'),
          fit: BoxFit.cover,
        ),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(25),
          gradient: LinearGradient(
            colors: [Colors.black.withOpacity(0.5), Colors.transparent],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
        ),
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const Text(
              'معدتك في أمان...',
              style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold, fontFamily: 'Tajawal'),
              textAlign: TextAlign.right,
            ),
            const Text(
              'تسوق منتجاتك واكتشف وصفاتك الصحية.',
              style: TextStyle(color: Colors.white70, fontSize: 13, fontFamily: 'Tajawal'),
              textAlign: TextAlign.right,
            ),
            const SizedBox(height: 15),
            ElevatedButton(
              onPressed: () {
                Navigator.push(context, MaterialPageRoute(builder: (context) => const AllProductsScreen()));
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: kPrimaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 10),
                elevation: 0,
              ),
              child: const Text('تسوق الآن', style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(BuildContext context, AppLocalizations l10n) {
    final health = Provider.of<HealthProvider>(context);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 15),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2A8B82), Color(0xFF1E6F5C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E6F5C).withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildStatItem(
              Icons.water_drop, 
              l10n.water, 
              '${health.waterIntake} مل', 
              Colors.white,
              onTap: () => _showWaterTrackerDialog(),
              progress: health.targetWater > 0 ? health.waterIntake / health.targetWater : 0.0,
            ),
          ),
          Container(height: 40, width: 1, color: Colors.white24),
          Expanded(
            child: _buildStatItem(
              Icons.local_fire_department, 
              l10n.calories, 
              'kcal ${health.caloriesIntake}', 
              Colors.white,
              onTap: () => _showCaloriesTrackerDialog(),
              progress: health.targetCalories > 0 ? health.caloriesIntake / health.targetCalories : 0.0,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(IconData icon, String label, String value, Color color, {VoidCallback? onTap, double? progress}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Padding(
        padding: const EdgeInsets.all(5.0),
        child: Column(
          children: [
            if (progress != null)
              SizedBox(
                height: 30,
                width: 30,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CircularProgressIndicator(
                      value: progress > 1.0 ? 1.0 : progress,
                      backgroundColor: color.withOpacity(0.2),
                      color: color,
                      strokeWidth: 2.5,
                    ),
                    Icon(icon, color: color, size: 16),
                  ],
                ),
              )
            else
              Icon(icon, color: color, size: 24),
            const SizedBox(height: 6),
            Text(value, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 16)),
            Text(label, style: TextStyle(color: color.withOpacity(0.8), fontSize: 10, fontFamily: 'Tajawal')),
          ],
        ),
      ),
    );
  }


  Widget _buildCategoryStrip(BuildContext context, AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
         const Padding(
           padding: EdgeInsets.only(right: 25, top: 25, bottom: 15),
           child: Text('الأصناف', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
         ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          reverse: true,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            children: [
              _buildCategoryCircle('ماسح المنتجات\nالذكي', Icons.qr_code_scanner_rounded, const Color(0xFFE8F5E9), () => Navigator.pushNamed(context, '/scanner')),
              _buildCategoryCircle('أكلات\nليبية', Icons.soup_kitchen_rounded, const Color(0xFFFFEBEE), () => Navigator.push(context, MaterialPageRoute(builder: (context) => const LibyanFoodScreen()))),
              _buildCategoryCircle('البديل\nالصحي', Icons.swap_horiz_rounded, const Color(0xFFE1F5FE), () => Navigator.push(context, MaterialPageRoute(builder: (context) => const HealthyAlternativesScreen()))),
              _buildCategoryCircle('مخطط\nالطهي', Icons.calendar_month_outlined, const Color(0xFFFFF3E0), () => Navigator.push(context, MaterialPageRoute(builder: (context) => const SmartPlannerScreen()))),
              _buildCategoryCircle('وصفات\nسهلة', Icons.timer_outlined, const Color(0xFFFFF9C4), () => Navigator.push(context, MaterialPageRoute(builder: (context) => const AllRecipesScreen(title: 'وصفات سهلة وسريعة', category: 'easy')))),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryCircle(String title, IconData icon, Color bgColor, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 90,
        margin: const EdgeInsets.symmetric(horizontal: 8),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: bgColor,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.black12, width: 0.5),
              ),
              child: Icon(icon, color: kPrimaryColor, size: 30),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, fontFamily: 'Tajawal', height: 1.2),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  static const List<String> _dailyTips = [
    'مضغ الطعام ببطء وجيداً يُخفف الضغط على المعدة ويقلل من الانتفاخ بشكل ملحوظ.',
    'تناول وجبات صغيرة كل 3 ساعات أفضل من 3 وجبات كبيرة لمريض حساسية المعدة.',
    'الماء الدافئ على معدة فارغة صباحاً يساعد على تهدئة بطانة المعدة الحساسة.',
    'تجنّب الأكل مباشرة قبل النوم بساعتين على الأقل لمنع ارتداد الحمض.',
    'الزنجبيل الطازج مُضاف للشاي أو الطعام يُقلل الغثيان والالتهاب في المعدة.',
    'الكمون والكزبرة توابل طبيعية تُهدئ القولون وتُحسّن الهضم — أضيفيها لطعامك.',
    'تجنّب المشروبات الغازية تماماً؛ الفقاعات تُسبب ضغطاً على جدار المعدة الحساسة.',
    'النعناع الطازج في الشاي يُخفف تشنجات القولون والمعدة بشكل طبيعي وآمن.',
    'تناول الزبادي الطبيعي يومياً يُعزز البكتيريا النافعة ويحمي بطانة الأمعاء.',
    'اقرئي مكونات كل منتج قبل شرائه — الغلوتين والكازين مخفيّان في كثير من الأطعمة.',
    'الإجهاد النفسي يُهيّج حساسية المعدة — خصصي 10 دقائق يومياً للتنفس العميق.',
    'الموز الناضج خيار آمن لمريضة حساسية المعدة — سهل الهضم ويُهدّئ الأمعاء.',
    'الأرز الأبيض المطبوخ جيداً هو أكثر الحبوب أماناً للمعدة الحساسة والملتهبة.',
    'تجنّبي المُحليات الصناعية كالسوربيتول والإريثريتول — تُسبب ألماً شديداً في الأمعاء.',
    'الشاي الأخضر بدون سكر بديل ممتاز للقهوة؛ القهوة تُهيّج الحمض في المعدة.',
    'النوم على الجانب الأيسر يُساعد المعدة على إفراغ محتواها بشكل أفضل وأسرع.',
    'السمك المشوي والدجاج المطبوخ بالبخار من أفضل مصادر البروتين لمريضة الحساسية.',
    'الزيت الزيتون البكر بملعقة صغيرة يومياً يُقلل الالتهاب في الجهاز الهضمي.',
    'احتفظي بمفكرة طعام لمدة أسبوع لتكتشفي الأطعمة التي تُسبب لك الألم تحديداً.',
    'الكركم مع قليل من الفلفل الأسود يُعتبر من أقوى مضادات الالتهاب الطبيعية للمعدة.',
  ];

  Widget _buildTipSection(BuildContext context, AppLocalizations l10n) {
    final tip = _dailyTips[Random().nextInt(_dailyTips.length)];
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 25),
      padding: const EdgeInsets.all(20),
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF2A2000), AppColors.darkSurface]
              : [Colors.orange[50]!, Colors.white],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: Colors.orange[200]!, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.orange.withOpacity(0.08),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const SizedBox(),
              Row(
                children: [
                  Text('نصيحة اليوم 💡', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, fontFamily: 'Tajawal', color: isDark ? Colors.orange[300] : Colors.orange[800])),
                  const SizedBox(width: 6),
                  const Icon(Icons.lightbulb_outline, color: Colors.orange, size: 22),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            tip,
            style: TextStyle(
              fontSize: 14,
              color: isDark ? Colors.white70 : Colors.black87,
              fontFamily: 'Tajawal',
              fontWeight: FontWeight.w500,
              height: 1.6,
            ),
            textAlign: TextAlign.right,
          ),
        ],
      ),
    );
  }

   Widget _buildSuggestedRecipes(BuildContext context, AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton(
                onPressed: () => setState(() => _selectedIndex = 2), 
                child: Text(l10n.viewAll, style: const TextStyle(color: kPrimaryColor, fontFamily: 'Tajawal', fontWeight: FontWeight.bold))
              ),
              Text(l10n.suggestedRecipes, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
            ],
          ),
        ),
        SizedBox(
          height: 270,
          child: FutureBuilder<List<Recipe>>(
            // ✅ بعد الإصلاح: نستخدم المتغير المخزن مسبقاً في initState
            // الـ API لن يُطلب مجدداً مع كل rebuild للشاشة
            future: _recipesFuture,
            builder: (context, snapshot) {
              // قبل تهيئة الـ Future (أول frame) نعرض مؤشر تحميل
              if (_recipesFuture == null || snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator(color: kPrimaryColor));
              }
              if (!snapshot.hasData || snapshot.data!.isEmpty) return const Center(child: Text('لا توجد وصفات مقترحة حالياً', style: TextStyle(fontFamily: 'Tajawal')));
              
              return ListView.builder(
                scrollDirection: Axis.horizontal,
                reverse: true,
                padding: const EdgeInsets.symmetric(horizontal: 15),
                itemCount: snapshot.data!.length > 5 ? 5 : snapshot.data!.length,
                itemBuilder: (context, index) {
                  final recipe = snapshot.data![index];
                  return GestureDetector(
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => RecipeDetailsScreen(recipe: recipe))),
                    child: Container(
                      width: 170,
                      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardColor,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 4))],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Stack(
                            children: [
                              ClipRRect(
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                                child: Image.network(
                                  recipe.imageUrl,
                                  height: 110,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                  errorBuilder: (ctx, err, st) => Container(height: 110, color: Colors.grey[200], child: const Icon(Icons.restaurant, color: Colors.grey)),
                                ),
                              ),
                              Positioned(
                                bottom: 8,
                                left: 8,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.9), borderRadius: BorderRadius.circular(15), boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4)]),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.check_circle, color: Colors.green, size: 12),
                                      const SizedBox(width: 4),
                                      const Text('مطابق', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, fontFamily: 'Tajawal', color: Colors.green)),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(recipe.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, fontFamily: 'Tajawal'), maxLines: 1, overflow: TextOverflow.ellipsis),
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Row(
                                      children: [
                                        Text('4.9', style: TextStyle(color: Colors.grey, fontSize: 11)),
                                        Icon(Icons.star, color: Colors.orange, size: 12),
                                      ],
                                    ),
                                    Text('${recipe.calories} سعرة', style: const TextStyle(color: kPrimaryColor, fontSize: 11, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                SizedBox(
                                  width: double.infinity,
                                  height: 32,
                                  child: ElevatedButton(
                                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => RecipeDetailsScreen(recipe: recipe))),
                                    style: ElevatedButton.styleFrom(backgroundColor: kPrimaryColor.withOpacity(0.1), foregroundColor: kPrimaryColor, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), padding: EdgeInsets.zero),
                                    child: const Text('عرض الوصفة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, fontFamily: 'Tajawal')),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  void _showSettingsSheet(BuildContext context, AppLocalizations l10n) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.settings, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
            const SizedBox(height: 20),
            Consumer<ThemeProvider>(
              builder: (context, tp, _) => SwitchListTile(
                title: Text(l10n.darkMode),
                value: tp.isDarkMode,
                activeColor: kPrimaryColor,
                onChanged: (v) => tp.toggleTheme(v),
              ),
            ),
            const Divider(),
            _buildDrawerItem(Icons.translate, 'اللغة / Language', () {
              final lp = Provider.of<LocaleProvider>(context, listen: false);
              lp.setLocale(Locale(lp.locale.languageCode == 'ar' ? 'en' : 'ar'));
            }),
            _buildDrawerItem(Icons.alarm_add_rounded, 'إعدادات الإشعارات والتذكير', () {
              Navigator.pop(context); // Close the settings bottom sheet
              NotificationSettingsDialog.show(context);
            }),
          ],
        ),
      ),
    );
  }

  Future<void> _signOut(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('تسجيل الخروج', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
        content: const Text('هل أنت متأكد من رغبتك في تسجيل الخروج؟', style: TextStyle(fontFamily: 'Tajawal')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء', style: TextStyle(fontFamily: 'Tajawal')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text('خروج', style: TextStyle(color: Colors.white, fontFamily: 'Tajawal')),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await FirebaseAuth.instance.signOut();
      if (context.mounted) Navigator.pushReplacementNamed(context, '/login');
    }
  }

  void _showWaterTrackerDialog() {
    final l10n = AppLocalizations.of(context)!;
    final editController = TextEditingController();
    final setWaterCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const SizedBox(),
            Text('إضافة ماء 💧', textAlign: TextAlign.right, style: const TextStyle(fontFamily: 'Tajawal')),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // أزرار سريعة
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildWaterOption(dialogCtx, 100, l10n.smallCup),
                  _buildWaterOption(dialogCtx, 250, l10n.mediumCup),
                  _buildWaterOption(dialogCtx, 500, l10n.bottle),
                ],
              ),
              const SizedBox(height: 16),
              // حقل إدخال مخصص
              TextField(
                controller: editController,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                decoration: InputDecoration(
                  hintText: 'أو أدخل كمية مخصصة (مل)',
                  hintStyle: const TextStyle(fontFamily: 'Tajawal'),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
              // زر تعديل القيمة الحالية
              const Divider(),
              const Text('تعديل القيمة الحالية', style: TextStyle(fontFamily: 'Tajawal', fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 6),
              Consumer<HealthProvider>(
                builder: (ctx, health, _) => Text('الحالي: ${health.waterIntake} مل', style: const TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 8),
              // تعديل مباشر للقيمة
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: setWaterCtrl,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      decoration: InputDecoration(
                        hintText: 'أدخل القيمة الصحيحة (مل)',
                        hintStyle: const TextStyle(fontFamily: 'Tajawal', fontSize: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () {
                      final val = int.tryParse(setWaterCtrl.text);
                      if (val != null && val >= 0) {
                        Provider.of<HealthProvider>(context, listen: false).setWater(val);
                        Navigator.pop(dialogCtx);
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تحديث كمية الماء ✅')));
                      }
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E6F5C), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                    child: const Text('تعديل', style: TextStyle(fontFamily: 'Tajawal')),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // زر تصفير اليوم
              OutlinedButton.icon(
                onPressed: () {
                  Provider.of<HealthProvider>(context, listen: false).resetWater();
                  Navigator.pop(dialogCtx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('تم تصفير الماء لليوم من جديد ↺'), backgroundColor: Colors.blue),
                  );
                },
                icon: const Icon(Icons.restart_alt, size: 16, color: Colors.blue),
                label: const Text('تصفير اليوم', style: TextStyle(fontFamily: 'Tajawal', color: Colors.blue, fontSize: 12)),
                style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.blue), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogCtx), child: Text(l10n.cancel)),
          TextButton(
            onPressed: () {
              final val = int.tryParse(editController.text);
              if (val != null && val > 0) {
                // إضافة
                Provider.of<HealthProvider>(context, listen: false).addWater(val);
                Navigator.pop(dialogCtx);
              } else if (editController.text.isEmpty) {
                 Navigator.pop(dialogCtx);
              }
            },
            child: Text(l10n.add),
          ),
        ],
      ),
    );
  }

  Widget _buildWaterOption(BuildContext dialogContext, int ml, String label) {
    return Column(
      children: [
        IconButton(
          icon: Icon(Icons.water_drop, color: Colors.blue[300], size: 35),
          onPressed: () {
            Provider.of<HealthProvider>(context, listen: false).addWater(ml);
            Navigator.pop(dialogContext);
          },
        ),
        Text(label, style: const TextStyle(fontSize: 10, fontFamily: 'Tajawal')),
      ],
    );
  }

  void _showCaloriesTrackerDialog() {
    final l10n = AppLocalizations.of(context)!;
    final addController = TextEditingController();
    final setController = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('سعرات حرارية 🔥', textAlign: TextAlign.right, style: TextStyle(fontFamily: 'Tajawal')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // إضافة سعرات
              const Text('إضافة سعرات', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 8),
              TextField(
                controller: addController,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                decoration: InputDecoration(
                  hintText: l10n.howManyCalories,
                  hintStyle: const TextStyle(fontFamily: 'Tajawal'),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 16),
              const Divider(),
              // تعديل مباشر
              const Text('تعديل القيمة الحالية', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 4),
              Consumer<HealthProvider>(
                builder: (ctx, health, _) => Text('الحالي: ${health.caloriesIntake} سعرة', style: const TextStyle(fontFamily: 'Tajawal', color: Colors.grey, fontSize: 12)),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: setController,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      decoration: InputDecoration(
                        hintText: 'أدخل القيمة الصحيحة',
                        hintStyle: const TextStyle(fontFamily: 'Tajawal', fontSize: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () {
                      final val = int.tryParse(setController.text);
                      if (val != null && val >= 0) {
                        Provider.of<HealthProvider>(context, listen: false).setCalories(val);
                        Navigator.pop(dialogCtx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('تم تحديث السعرات ✅')),
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E6F5C), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                    child: const Text('تعديل', style: TextStyle(fontFamily: 'Tajawal')),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // تصفير اليوم
              OutlinedButton.icon(
                onPressed: () {
                  Provider.of<HealthProvider>(context, listen: false).resetCalories();
                  Navigator.pop(dialogCtx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('تم تصفير سعرات اليوم ↺'), backgroundColor: Colors.orange),
                  );
                },
                icon: const Icon(Icons.restart_alt, size: 16, color: Colors.orange),
                label: const Text('تصفير سعرات اليوم', style: TextStyle(fontFamily: 'Tajawal', color: Colors.orange, fontSize: 12)),
                style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.orange), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogCtx), child: Text(l10n.cancel)),
          TextButton(
            onPressed: () {
              final val = int.tryParse(addController.text) ?? 0;
              if (val > 0) {
                Provider.of<HealthProvider>(context, listen: false).addCalories(val);
                Navigator.pop(dialogCtx);
              } else {
                Navigator.pop(dialogCtx);
              }
            },
            child: Text(l10n.add),
          ),
        ],
      ),
    );
  }

  Widget _buildHealthStatusCard(BuildContext context) {
    final health = Provider.of<HealthProvider>(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // حساب نسبة الحالة الصحية
    double waterPct = health.targetWater > 0 ? (health.waterIntake / health.targetWater).clamp(0.0, 1.0) : 0.0;
    double calPct = health.targetCalories > 0 ? (health.caloriesIntake / health.targetCalories).clamp(0.0, 1.0) : 0.0;
    double score = ((waterPct + calPct) / 2 * 100).roundToDouble();
    // إذا كان المستخدم لا يتتبع بعد دعه تقييم محايد
    if (health.targetWater == 0 && health.targetCalories == 0) score = 88;

    String statusText;
    String subText;
    if (score >= 80) {
      statusText = 'حالتك مستقرة 😊';
      subText = 'استمر على نمطك الصحي';
    } else if (score >= 50) {
      statusText = 'جيد - تحسن قيد';
      subText = 'اشرب ماء أكثر وحافظ على وجباتك';
    } else {
      statusText = 'تحتاج عناية أكثر';
      subText = 'سجّل طعامك وماءك اليوم';
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              GestureDetector(
                onTap: () => Navigator.pushNamed(context, '/health_setup'),
                child: Text('تفاصيل أكثر >',
                  style: TextStyle(fontSize: 12, color: Colors.grey[500], fontFamily: 'Tajawal')),
              ),
              const SizedBox(width: 8),
              const Text('حالتك اليوم',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isDark
                    ? [const Color(0xFF0D3B2E), const Color(0xFF1A5C47)]
                    : [const Color(0xFFE8F5F0), const Color(0xFFD0EDE3)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: const Color(0xFF1E6F5C).withOpacity(0.2),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF1E6F5C).withOpacity(isDark ? 0.2 : 0.08),
                  blurRadius: 15,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Row(
              children: [
                // أيقونة المعدة
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [Color(0xFF29A073), Color(0xFF1E6F5C)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF1E6F5C).withOpacity(0.35),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Text('🫔', style: TextStyle(fontSize: 38)),
                  ),
                ),
                const SizedBox(width: 16),
                // النص
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(statusText,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          fontFamily: 'Tajawal',
                          color: isDark ? Colors.white : const Color(0xFF0D3B2E),
                        )),
                      const SizedBox(height: 4),
                      Text(subText,
                        style: TextStyle(
                          fontSize: 11,
                          fontFamily: 'Tajawal',
                          color: isDark ? Colors.white60 : const Color(0xFF1E6F5C).withOpacity(0.7),
                        )),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                // الدائرة
                SizedBox(
                  width: 60,
                  height: 60,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // خلفية الدائرة
                      CircularProgressIndicator(
                        value: score / 100,
                        strokeWidth: 5,
                        backgroundColor: Colors.white.withOpacity(0.3),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          score >= 80 ? const Color(0xFF1E6F5C)
                            : score >= 50 ? Colors.orange
                            : Colors.redAccent,
                        ),
                        strokeCap: StrokeCap.round,
                      ),
                      Text(
                        '${score.toInt()}%',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : const Color(0xFF0D3B2E),
                          fontFamily: 'Tajawal',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyCalorieChart(BuildContext context, AppLocalizations l10n) {
    final health = Provider.of<HealthProvider>(context);
    final days = ['ن', 'ث', 'ر', 'خ', 'ج', 'س', 'أ'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const Padding(
          padding: EdgeInsets.only(right: 25, top: 25, bottom: 10),
          child: Text('استهلاك السعرات الأسبوعي', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
        ),
        Container(
          height: 150,
          margin: const EdgeInsets.symmetric(horizontal: 20),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(25),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 5))],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(7, (index) {
              double factor = (health.weeklyCalories[index] / health.targetCalories) * 100;
              if (factor > 100) factor = 100;
              return _buildBar(factor, days[index], health.weeklyCalories[index] >= health.targetCalories);
            }),
          ),
        ),
      ],
    );
  }

  Widget _buildBar(double heightFactor, String day, bool isTargetReached) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Container(
          width: 12,
          height: heightFactor * 0.8,
          decoration: BoxDecoration(
            color: isTargetReached ? kPrimaryColor : kPrimaryColor.withOpacity(0.2),
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        const SizedBox(height: 8),
        Text(day, style: const TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold)),
      ],
    );
  }

}

// ─── Nav Item Model ───────────────────────────────────────────────────────────
class _NavItem {
  final IconData icon;
  final String label;
  final bool isCart;
  const _NavItem({required this.icon, required this.label, this.isCart = false});
}
