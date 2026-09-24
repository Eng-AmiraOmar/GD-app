// ============================================================
// الملف: providers/health_provider.dart
// الوظيفة: إدارة كل البيانات الصحية للمستخدم
// المكانة: State Management Layer — أهم وأكبر Provider في المشروع
//
// 🎯 ما الذي يديره HealthProvider؟
//   1. تتبع الماء اليومي (الكمية المستهلكة والهدف)
//   2. تتبع السعرات الحرارية اليومية
//   3. الملف الطبي الكامل (الحالة الصحية، الأعراض، الأدوية)
//   4. القياسات الحيوية (الوزن، الطول، العمر، الجنس)
//   5. نظام النقاط والمستويات والأيام المتتالية (Gamification)
//   6. تاريخ السعرات الأسبوعية للرسوم البيانية
//
// 🔍 ما هو ChangeNotifier؟
//   ChangeNotifier هو كلاس Flutter يُتيح للـ Provider إخبار
//   الـ Widgets المستمعة (Consumers) بأن البيانات تغيرت.
//   كل مرة نستدعي notifyListeners()، يُعاد بناء كل الـ Widgets
//   التي تستمع لهذا الـ Provider.
//
// 🔗 من يستمع لـ HealthProvider؟
//   - HomeScreen → يعرض شريط الماء والسعرات
//   - HealthDashboardScreen → يعرض الرسوم البيانية والإحصاءات
//   - FoodDiaryScreen → يُضيف سعرات
//   - SymptomsScreen → يعرض الملف الطبي
//   - HealthOnboardingScreen → يُعيِّن الملف الصحي
// ============================================================

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/notification_service.dart';
import '../services/local_db_service.dart';
import '../services/firebase_service.dart';

// ============================================================
// class HealthProvider extends ChangeNotifier
//
// 🔍 ما معنى extends ChangeNotifier؟
//   HealthProvider "يرث" قدرات ChangeNotifier.
//   أهم قدرة: notifyListeners() التي تُخبر التطبيق بأن البيانات تغيرت.
//   في Dart، كلاس يمكنه أن يرث (extends) كلاساً واحداً فقط.
// ============================================================
class HealthProvider extends ChangeNotifier {

  // ============================================================
  // BLOCK 1: متغيرات الحالة (State Variables)
  //
  // 🔍 لماذا كل المتغيرات تبدأ بـ _ (شرطة سفلية)؟
  //   الـ _ في Dart تعني: هذا المتغير private (خاص بهذا الكلاس فقط).
  //   لا يمكن الوصول إليه من خارج الكلاس مباشرة.
  //   للوصول إليه من الخارج، نستخدم Getters (بدون _).
  //
  // 🔍 لماذا نجعلها private؟
  //   لحماية البيانات — لا نريد لأي Widget أن يُغيِّر _waterIntake
  //   مباشرة بدون المرور بـ addWater() التي تُجري التحقق والتسجيل.
  // ============================================================

  // --- بيانات التتبع اليومي ---
  int _waterIntake = 0;        // الماء المشروب اليوم (بالمل)
  int _caloriesIntake = 0;     // السعرات المستهلكة اليوم
  int _targetWater = 2000;     // الهدف اليومي من الماء (مل) — الافتراضي 2 لتر
  int _targetCalories = 2000;  // هدف السعرات اليومية — يُحسَب بمعادلة BMR

  // سعرات آخر 7 أيام للرسم البياني (7 عناصر — كل عنصر يوم)
  List<int> _weeklyCalories = [0, 0, 0, 0, 0, 0, 0];

  // هل أكمل المستخدم إعداد ملفه الصحي؟
  bool _isProfileSetup = false;
  
  // --- بيانات الملف الطبي ---
  String _condition = '';           // الحالة الصحية الرئيسية (مثال: 'حساسية الجلوتين')
  String _otherCondition = '';      // حالة أخرى إذا اختار "أخرى"
  List<String> _symptoms = [];      // قائمة الأعراض المعتادة
  String _severity = 'متوسطة';     // شدة الحالة
  List<String> _triggers = [];      // المحفزات (مثال: القمح، الحليب)
  String _medications = '';         // الأدوية المستخدمة
  List<Map<String, dynamic>> _medicationSchedules = []; // جدول الأدوية للإشعارات
  String _discoveryDate = '';       // تاريخ اكتشاف الحالة
  bool _hasFamilyHistory = false;   // هل يوجد تاريخ عائلي للمرض؟
  
  // --- بيانات ديموغرافية وقياسات ---
  int _age = 25;
  String _gender = 'ذكر'; 
  double _weight = 0;           // الوزن بالكيلوغرام
  double _height = 0;           // الطول بالسنتيمتر
  double _targetWeight = 0;     // الوزن المستهدف
  String _goal = 'الحفاظ على الوزن'; // الهدف: إنقاص / زيادة / الحفاظ

  // --- نظام النقاط والمستويات (Gamification) ---
  // 🔍 ما هو Gamification؟
  //   إضافة عناصر من الألعاب (نقاط، مستويات، إنجازات) لزيادة التفاعل.
  //   يُشجع المستخدم على الاستمرار في استخدام التطبيق يومياً.
  int _points = 0;    // نقاط مُتراكمة (تُحسَب من XP)
  int _level = 1;     // المستوى الحالي
  int _xp = 0;        // نقاط الخبرة (Experience Points) — تتقدم نحو المستوى التالي
  String _lastUpdatedDate = ''; // آخر يوم تم فيه تحديث البيانات (للـ Daily Reset)
  int _streakDays = 0;          // عدد الأيام المتتالية في استخدام التطبيق
  String _lastLoginDate = '';   // تاريخ آخر دخول للتطبيق

  // منع تحميل البيانات مرتين في نفس الوقت
  bool _isDataLoaded = false;

  // ============================================================
  // BLOCK 2: _checkDailyReset() — إعادة تعيين البيانات اليومية
  //
  // 🔍 المنطق:
  //   كل يوم عند الفجر (أول استخدام في اليوم الجديد):
  //   - يُصفَّر _waterIntake و _caloriesIntake
  //   - يُحفظ تاريخ اليوم الجديد
  //
  // 🔍 كيف نعرف أنه يوم جديد؟
  //   DateTime.now().toIso8601String().split('T').first
  //   مثال: '2024-01-15T10:30:00' → split('T').first → '2024-01-15'
  //   نقارن هذا بـ _lastUpdatedDate — إذا اختلفا، يوم جديد.
  // ============================================================
  void _checkDailyReset() {
    // الحصول على تاريخ اليوم بصيغة YYYY-MM-DD فقط (بدون وقت)
    final today = DateTime.now().toIso8601String().split('T').first;

    if (_lastUpdatedDate != today) {
      if (_lastUpdatedDate.isNotEmpty) {
        // يوم جديد وليس أول استخدام → نُصفِّر السعرات والماء
        _waterIntake = 0;
        _caloriesIntake = 0;
      }
      _lastUpdatedDate = today;

      // حفظ التغيير محلياً فوراً
      final uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest_user';
      LocalDbService().saveHealthProfile(uid, _toMap());
    }
  }

  // ============================================================
  // BLOCK 3: _updateStreak() — حساب الأيام المتتالية
  //
  // 🔍 منطق حساب الـ Streak:
  //   - إذا كان الفرق بين اليوم وآخر دخول = 1 يوم → streak++
  //   - إذا كان الفرق > 1 يوم → انكسر الـ streak → نبدأ من 1
  //   - إذا كان نفس اليوم → لا تغيير
  // ============================================================
  void _updateStreak() {
    final today = DateTime.now().toIso8601String().split('T').first;
    if (_lastLoginDate == today) return; // نفس اليوم — لا تغيير

    if (_lastLoginDate.isNotEmpty) {
      try {
        final last = DateTime.parse(_lastLoginDate);
        final now = DateTime.parse(today);
        final diff = now.difference(last).inDays; // الفرق بالأيام

        if (diff == 1) {
          _streakDays++; // يوم متتالي — نزيد العداد
        } else if (diff > 1) {
          _streakDays = 1; // انكسر الـ streak — نبدأ من 1
        }
      } catch (_) {
        _streakDays = 1; // في حالة خطأ في التحليل
      }
    } else {
      _streakDays = 1; // أول دخول للتطبيق
    }
    _lastLoginDate = today;
  }

  // ============================================================
  // BLOCK 4: Getters — البوابة الآمنة للوصول للبيانات
  //
  // 🔍 ما هو Getter؟
  //   getter يُتيح للـ Widgets قراءة البيانات من الـ Provider
  //   دون السماح لها بتعديلها مباشرة.
  //   مثال: healthProvider.waterIntake → يُرجع _waterIntake
  //   لكن: healthProvider._waterIntake = 500 → خطأ! (private)
  //
  // 🔍 ما معنى =>؟
  //   Arrow syntax — اختصار لـ return.
  //   int get waterIntake => _waterIntake;
  //   يعادل:
  //   int get waterIntake { return _waterIntake; }
  //
  // 🔍 xpToNextLevel — getter محسوب:
  //   لا يُخزَّن في متغير — يُحسَب في كل مرة تُقرأ فيه.
  //   المستوى 1 يحتاج 100 XP، المستوى 2 يحتاج 200 XP، إلخ.
  // ============================================================

  // Getters للبيانات اليومية
  int get waterIntake => _waterIntake;
  int get caloriesIntake => _caloriesIntake;
  int get targetWater => _targetWater;
  int get targetCalories => _targetCalories;
  List<int> get weeklyCalories => _weeklyCalories;
  bool get isProfileSetup => _isProfileSetup;
  
  // Getters للملف الطبي
  String get condition => _condition;
  String get otherCondition => _otherCondition;
  List<String> get symptoms => _symptoms;
  String get severity => _severity;
  List<String> get triggers => _triggers;
  String get medications => _medications;
  List<Map<String, dynamic>> get medicationSchedules => _medicationSchedules;
  String get discoveryDate => _discoveryDate;
  bool get hasFamilyHistory => _hasFamilyHistory;

  // Getters للقياسات
  int get age => _age;
  String get gender => _gender;
  double get weight => _weight;
  double get height => _height;
  double get targetWeight => _targetWeight;
  String get goal => _goal;

  // Getters لنظام النقاط
  int get points => _points;
  int get level => _level;
  int get xp => _xp;
  // XP المطلوب للمستوى التالي = المستوى الحالي × 100
  int get xpToNextLevel => _level * 100;
  int get streakDays => _streakDays;

  // ============================================================
  // BLOCK 5: Constructor — منطق التهيئة الأولية
  //
  // 🔍 ما الذي يحدث عند إنشاء HealthProvider؟
  //   1. يستمع لتغيرات حالة المصادقة (authStateChanges)
  //      - إذا سجل المستخدم دخوله → يُحمِّل بياناته
  //      - إذا سجل خروجه → يمسح البيانات
  //   2. إذا كان المستخدم مسجلاً بالفعل → يُحمِّل البيانات فوراً
  //
  // 🔍 ما هو Stream وما هو listen؟
  //   Stream: تدفق مستمر من البيانات (مثل نهر يجري باستمرار)
  //   listen(): نضع "مستمعاً" يتفاعل مع كل تغيير في الـ Stream
  //
  //   authStateChanges() Stream يُرسل:
  //   - User object عند تسجيل الدخول
  //   - null عند تسجيل الخروج
  // ============================================================
  HealthProvider() {
    // الاستماع لتغيرات حالة تسجيل الدخول/الخروج
    FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user != null) {
        _isDataLoaded = false; // إعادة تعيين الـ flag للمستخدم الجديد
        _loadData();           // تحميل بيانات المستخدم الجديد
      } else {
        clearAllData();        // مسح بيانات المستخدم السابق عند الخروج
      }
    });

    // إذا كان المستخدم مسجلاً بالفعل عند بدء التطبيق → حمِّل بياناته فوراً
    if (FirebaseAuth.instance.currentUser != null) {
      _loadData();
    }
  }

  // ============================================================
  // BLOCK 6: _loadData() — تحميل البيانات
  //
  // 🔍 الاستراتيجية المستخدمة (Cache-First):
  //   1. أولاً: تحميل من Hive (محلي وسريع جداً) → يظهر للمستخدم فوراً
  //   2. ثانياً: تحميل من Firestore (سحابي لكن أبطأ) → يحدِّث البيانات
  //
  //   هذه الاستراتيجية تجعل التطبيق يعمل بدون إنترنت (Offline First).
  //
  // 🔍 لماذا Future<void>؟
  //   void = لا ترجع قيمة.
  //   Future<void> = عملية غير متزامنة لا ترجع قيمة.
  //   async = الدالة تحتوي على await.
  // ============================================================
  Future<void> _loadData() async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest_user';

    // 1️⃣ تحميل من Hive (Cache محلي) — سريع جداً، يعمل offline
    final localData = LocalDbService().getHealthProfile(uid);
    if (localData != null) {
      // استرجاع كل المتغيرات من الـ Map المحفوظة في Hive
      _waterIntake = localData['waterIntake'] ?? 0;
      _caloriesIntake = localData['caloriesIntake'] ?? 0;
      _targetWater = localData['targetWater'] ?? 2000;
      _targetCalories = localData['targetCalories'] ?? 2000;
      _isProfileSetup = localData['isProfileSetup'] ?? false;
      _condition = localData['condition'] ?? '';
      _otherCondition = localData['otherCondition'] ?? '';
      _symptoms = List<String>.from(localData['symptoms'] ?? []);
      _severity = localData['severity'] ?? 'متوسطة';
      _triggers = List<String>.from(localData['triggers'] ?? []);
      _medications = localData['medications'] ?? '';
      
      // تحليل جدول الأدوية (قائمة من Maps)
      if (localData['medicationSchedules'] != null) {
        _medicationSchedules = List<Map<String, dynamic>>.from(
            (localData['medicationSchedules'] as List).map((item) => Map<String, dynamic>.from(item)));
      } else {
        _medicationSchedules = [];
      }

      _weight = (localData['weight'] ?? 0).toDouble();
      _height = (localData['height'] ?? 0).toDouble();
      _targetWeight = (localData['targetWeight'] ?? 0).toDouble();
      _goal = localData['goal'] ?? 'الحفاظ على الوزن';
      _points = localData['points'] ?? 0;
      _level = localData['level'] ?? 1;
      _xp = localData['xp'] ?? 0;
      _age = localData['age'] ?? 25;
      _gender = localData['gender'] ?? 'ذكر';
      _lastUpdatedDate = localData['lastUpdatedDate'] ?? '';
      _streakDays = localData['streakDays'] ?? 0;
      _lastLoginDate = localData['lastLoginDate'] ?? '';
    }
    
    // التحقق من إعادة تعيين البيانات اليومية
    _checkDailyReset();
    // حساب الأيام المتتالية
    _updateStreak();

    // 2️⃣ تحميل تاريخ السعرات الأسبوعية من Firestore (للرسم البياني)
    if (uid != 'guest_user') {
      await _fetchWeeklyHistory(uid);
    }
    
    // جدولة الإشعارات بناءً على الملف الصحي
    if (_isProfileSetup) {
      NotificationService().scheduleAll(
        condition: _condition,
        waterMl: _waterIntake,
        calories: _caloriesIntake,
        targetWater: _targetWater,
        targetCalories: _targetCalories,
        medicationSchedules: _medicationSchedules,
      );
    }
    
    // إخبار الـ Widgets بأن البيانات تحدثت (من Hive)
    notifyListeners();

    // 3️⃣ تحميل من Firestore (أبطأ لكن أحدث) — للمستخدمين المسجَّلين فقط
    if (uid != 'guest_user') {
      await loadFromFirestore();
    }
  }

  // ============================================================
  // BLOCK 7: loadFromFirestore() — تحديث البيانات من السحابة
  //
  // 🔍 لماذا دالة منفصلة للـ Firestore؟
  //   يمكن استدعاؤها من خارج الـ Provider (مثلاً: زر "تحديث")
  //   بدون إعادة تحميل بيانات Hive من جديد.
  //
  // 🔍 collection('health_profiles').doc(user.uid).get()
  //   collection('health_profiles') → مجموعة في Firestore
  //   doc(user.uid) → وثيقة المستخدم (ID = uid)
  //   .get() → جلب الوثيقة (مرة واحدة، ليس Stream مستمر)
  //   
  //   إذا doc.exists → الوثيقة موجودة
  //   doc.data()! → بيانات الوثيقة كـ Map<String, dynamic>
  //   علامة ! = نحن متأكدون أن data() ليس null (لأننا تحققنا من exists)
  // ============================================================
  Future<void> loadFromFirestore() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return; // لا يوجد مستخدم مسجَّل → توقف

    try {
      // جلب وثيقة الملف الصحي من Firestore
      final doc = await FirebaseFirestore.instance.collection('health_profiles').doc(user.uid).get();

      if (doc.exists) {
        final data = doc.data()!; // بيانات الوثيقة

        // تحديث كل المتغيرات من Firestore (قد تكون أحدث من Hive)
        _condition = data['condition'] ?? '';
        _otherCondition = data['otherCondition'] ?? '';
        _symptoms = List<String>.from(data['symptoms'] ?? []);
        _severity = data['severity'] ?? 'متوسطة';
        _triggers = List<String>.from(data['triggers'] ?? []);
        _medications = data['medications'] ?? '';
        
        if (data['medicationSchedules'] != null) {
          _medicationSchedules = List<Map<String, dynamic>>.from(
              (data['medicationSchedules'] as List).map((item) => Map<String, dynamic>.from(item)));
        } else {
          _medicationSchedules = [];
        }

        _discoveryDate = data['discoveryDate'] ?? '';
        _hasFamilyHistory = data['hasFamilyHistory'] ?? false;
        _targetCalories = data['targetCalories'] ?? 2000;
        _targetWater = data['targetWater'] ?? 2000;
        _weight = (data['weight'] ?? 0).toDouble();
        _height = (data['height'] ?? 0).toDouble();
        _targetWeight = (data['targetWeight'] ?? 0).toDouble();
        _goal = data['goal'] ?? 'الحفاظ على الوزن';
        _points = data['points'] ?? 0;
        _level = data['level'] ?? 1;
        _xp = data['xp'] ?? 0;
        _age = data['age'] ?? 25;
        _gender = data['gender'] ?? 'ذكر';
        _isProfileSetup = true;

        // تحديث الكاش المحلي بأحدث بيانات من السحابة
        await LocalDbService().saveHealthProfile(user.uid, _toMap());

        // إخبار الـ Widgets بالتحديث الجديد
        notifyListeners();
      }
    } catch (e) {
      print('Error loading from Firestore: $e');
    }
  }

  // ============================================================
  // BLOCK 8: updateMedicalProfile() — تحديث الملف الطبي
  //
  // 🔍 Data Flow:
  //   1. HealthOnboardingScreen تستدعي هذه الدالة
  //   2. نُعيِّن كل متغيرات الملف الطبي
  //   3. نحفظ في Hive (محلي — فوري)
  //   4. نحاول الحفظ في Firebase (سحابي)
  //      - إذا نجح → ممتاز
  //      - إذا فشل → نُضيف للـ Pending Queue في Hive
  //        لترفعها SyncService لاحقاً
  //   5. نُجدوِل الإشعارات الصحية
  //   6. نُضيف XP (مكافأة)
  //   7. notifyListeners() → تُحدِّث الواجهة
  //
  // 🔍 SetOptions(merge: true) في Firebase ماذا يعني؟
  //   merge: true → يُحدِّث الحقول الموجودة فقط، لا يحذف الباقي.
  //   بدون merge → سيحذف كل البيانات القديمة ويضع الجديدة فقط.
  // ============================================================
  Future<void> updateMedicalProfile({
    required String condition,
    String? otherCondition,
    required List<String> symptoms,
    required String severity,
    required List<String> triggers,
    required String medications,
    required String discoveryDate,
    required bool hasFamilyHistory,
  }) async {
    // تعيين المتغيرات الداخلية
    _condition = condition;
    _otherCondition = otherCondition ?? '';
    _symptoms = symptoms;
    _severity = severity;
    _triggers = triggers;
    _medications = medications;
    _discoveryDate = discoveryDate;
    _hasFamilyHistory = hasFamilyHistory;
    _isProfileSetup = true; // الملف مكتمل الآن

    // حفظ في Hive أولاً (سريع، لا يحتاج إنترنت)
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest_user';
    await LocalDbService().saveHealthProfile(uid, _toMap());
    
    if (uid != 'guest_user') {
      try {
        // محاولة الحفظ في Firebase
        await FirebaseFirestore.instance
            .collection('health_profiles')
            .doc(uid)
            .set(_toMap(), SetOptions(merge: true)); // merge: لا نحذف البيانات القديمة
      } catch (e) {
        // إذا فشل الإنترنت → أضف للقائمة المعلقة للمزامنة لاحقاً
        await LocalDbService().addPendingTask('health_profile', _toMap());
      }
    }

    // جدولة الإشعارات الصحية المخصصة بعد حفظ الملف
    await NotificationService().scheduleAll(
      condition: _condition,
      waterMl: _waterIntake,
      calories: _caloriesIntake,
      targetWater: _targetWater,
      targetCalories: _targetCalories,
      medicationSchedules: _medicationSchedules,
    );
    
    // مكافأة إكمال الملف الطبي: +50 XP
    addXP(50);
    
    // إخبار كل الـ Widgets المستمعة بالتحديث
    notifyListeners();
  }

  // ============================================================
  // BLOCK 9: setupProfile() — إعداد القياسات الحيوية وحساب BMR
  //
  // 🔍 ما هي معادلة Mifflin-St Jeor؟
  //   معادلة علمية لحساب معدل الأيض الأساسي (BMR):
  //   كم سعرة يحتاجها جسمك يومياً في الراحة التامة.
  //
  //   للرجال: BMR = (10 × وزن) + (6.25 × طول) - (5 × عمر) + 5
  //   للنساء: BMR = (10 × وزن) + (6.25 × طول) - (5 × عمر) - 161
  //
  // 🔍 كيف نعدل السعرات حسب الهدف؟
  //   إنقاص الوزن: BMR × 0.85 (عجز 15% من السعرات)
  //   زيادة الوزن: BMR × 1.15 (فائض 15% من السعرات)
  //   الحفاظ على الوزن: BMR بدون تعديل
  //
  // 🔍 كيف نحسب احتياج الماء؟
  //   35 مل × الوزن بالكيلوغرام (معيار طبي معتمد)
  //   مثال: شخص 70 كجم → 70 × 35 = 2450 مل/يوم
  // ============================================================
  Future<void> setupProfile({
    required double weight, 
    required double height, 
    required String goal,
    required double targetWeight,
    required int age,
    required String gender,
  }) async {
    // 1. حساب السعرات الأساسية باستخدام معادلة Mifflin-St Jeor
    double bmr;
    if (gender == 'ذكر') {
      bmr = (10 * weight) + (6.25 * height) - (5 * age) + 5;
    } else {
      bmr = (10 * weight) + (6.25 * height) - (5 * age) - 161;
    }
    
    int calculatedCalories = bmr.toInt(); // تحويل لـ int (حذف الكسر)
    
    // تعديل السعرات حسب الهدف
    if (goal == 'إنقاص الوزن') {
      calculatedCalories = (bmr * 0.85).toInt(); // عجز خفيف 15%
    } else if (goal == 'زيادة الوزن') {
      calculatedCalories = (bmr * 1.15).toInt(); // فائض خفيف 15%
    }

    // 2. حساب احتياج الماء: 35 مل لكل كجم
    int calculatedWater = (weight * 35).toInt();

    // تعيين المتغيرات المحسوبة
    _targetCalories = calculatedCalories;
    _targetWater = calculatedWater;
    _weight = weight;
    _height = height;
    _targetWeight = targetWeight;
    _goal = goal;
    _age = age;
    _gender = gender;
    
    // حفظ محلي (Hive)
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest_user';
    await LocalDbService().saveHealthProfile(uid, _toMap());
    
    if (uid != 'guest_user') {
      try {
        // حفظ القياسات في Firestore (merge لا يمسح الملف الطبي)
        await FirebaseFirestore.instance
            .collection('health_profiles')
            .doc(uid)
            .set({
          'targetCalories': _targetCalories,
          'targetWater': _targetWater,
          'weight': weight,
          'height': height,
          'targetWeight': targetWeight,
          'goal': goal,
          'age': _age,
          'gender': _gender,
        }, SetOptions(merge: true));
      } catch (e) {
        // Handle error quietly
      }
    }

    // مكافأة إعداد القياسات: +30 XP
    addXP(30);

    notifyListeners();
  }

  // ============================================================
  // BLOCK 10: إدارة الماء اليومي
  //
  // _lastWaterAdded → يُحفظ آخر كمية أضفتها لتمكين Undo
  // ============================================================

  // آخر كمية ماء تمت إضافتها (لدعم Undo)
  int _lastWaterAdded = 0;

  // إضافة كمية ماء (بالمل)
  void addWater(int amountML) async {
    _checkDailyReset(); // هل يوم جديد؟
    _lastWaterAdded = amountML; // حفظ الكمية للـ Undo
    _waterIntake += amountML;

    // حفظ في Hive
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await LocalDbService().saveHealthProfile(user.uid, _toMap());
    }

    // تسجيل في Firebase لسجل المياه الأسبوعي
    await FirebaseService().logWaterIntake(amountML);
    
    // إشعار إنجاز إذا وصل المستخدم لهدف الماء هذا اليوم
    // الشرط المركب: وصل للهدف الآن، لكن لم يكن قد وصله قبل هذه الإضافة
    if (_waterIntake >= _targetWater && _waterIntake - amountML < _targetWater) {
      await NotificationService().showAchievementNotification('الماء 💧');
      addXP(20); // مكافأة إضافية عند تحقيق الهدف
    }
    
    addXP(5); // 5 نقاط لكل مرة شرب ماء

    notifyListeners();
  }

  // التراجع عن آخر إضافة ماء
  void undoWater() async {
    _checkDailyReset();
    if (_lastWaterAdded > 0) {
      _waterIntake -= _lastWaterAdded;
      if (_waterIntake < 0) _waterIntake = 0; // لا يمكن أن يكون سالباً
      _lastWaterAdded = 0; // إعادة تعيين (لا يمكن undo مرتين)
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await LocalDbService().saveHealthProfile(user.uid, _toMap());
      }
      notifyListeners();
    }
  }

  // إعادة تعيين الماء لـ 0 يدوياً
  void resetWater() async {
    _waterIntake = 0;
    _lastWaterAdded = 0;
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await LocalDbService().saveHealthProfile(user.uid, _toMap());
    }
    notifyListeners();
  }

  // تعيين كمية محددة للماء (استخدام مباشر)
  void setWater(int value) async {
    _waterIntake = value < 0 ? 0 : value; // منع القيم السالبة
    _lastWaterAdded = 0;
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await LocalDbService().saveHealthProfile(user.uid, _toMap());
    }
    notifyListeners();
  }

  // ============================================================
  // BLOCK 11: إدارة السعرات الحرارية اليومية
  // (نفس منطق الماء)
  // ============================================================

  void addCalories(int amount) async {
    _checkDailyReset();
    _caloriesIntake += amount;
    _weeklyCalories[6] = _caloriesIntake; // تحديث يوم اليوم (آخر عنصر)

    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await LocalDbService().saveHealthProfile(user.uid, _toMap());
    }
    // تسجيل في Firebase لسجل السعرات الأسبوعي (يُستخدم في الرسم البياني)
    await FirebaseService().logCalorieIntake(amount);

    // إشعار إنجاز عند اكتمال هدف السعرات
    if (_caloriesIntake >= _targetCalories && _caloriesIntake - amount < _targetCalories) {
      await NotificationService().showAchievementNotification('السعرات الحرارية 🔥');
      addXP(20);
    }

    addXP(5); // 5 نقاط لكل وجبة
    
    notifyListeners();
  }

  void resetCalories() async {
    _caloriesIntake = 0;
    _weeklyCalories[6] = 0;
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await LocalDbService().saveHealthProfile(user.uid, _toMap());
    }
    notifyListeners();
  }

  void setCalories(int value) async {
    _caloriesIntake = value < 0 ? 0 : value;
    _weeklyCalories[6] = _caloriesIntake;
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await LocalDbService().saveHealthProfile(user.uid, _toMap());
    }
    notifyListeners();
  }

  // ============================================================
  // BLOCK 12: addXP() — نظام النقاط والمستويات
  //
  // 🔍 كيف يعمل نظام المستويات؟
  //   _xp += amount
  //   إذا _xp >= xpToNextLevel (= _level × 100):
  //     _xp -= xpToNextLevel  (خصم XP المستهلك للمستوى)
  //     _level++              (ارتقاء للمستوى التالي)
  //
  // مثال:
  //   المستوى 1، xpToNextLevel = 100
  //   المستخدم عنده 95 XP، يُضيف 10:
  //   _xp = 105 >= 100 → _xp = 105 - 100 = 5، _level = 2
  //   الآن xpToNextLevel = 200 (المستوى 2 × 100)
  // ============================================================
  void addXP(int amount) async {
    _xp += amount;
    _points += (amount / 2).floor(); // النقاط = نصف XP (مقرَّباً للأسفل)

    // فحص الارتقاء في المستوى
    if (_xp >= xpToNextLevel) {
      _xp -= xpToNextLevel; // خصم XP المستهلك
      _level++;              // ارتقاء للمستوى التالي
    }

    // حفظ نظام النقاط في Hive وFirebase
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await LocalDbService().saveHealthProfile(user.uid, _toMap());
      // تحديث جزئي في Firestore (فقط الحقول المتعلقة بالنقاط)
      await FirebaseFirestore.instance
          .collection('health_profiles')
          .doc(user.uid)
          .update({
        'xp': _xp,
        'points': _points,
        'level': _level,
      });
    }

    notifyListeners();
  }

  // ============================================================
  // BLOCK 13: _toMap() — تحويل كل الحالة لـ Map للحفظ
  //
  // 🔍 لماذا هذه الدالة private (_toMap)؟
  //   لأنها تُستخدم فقط داخل هذا الكلاس.
  //   الخارج لا يحتاج لرؤية بيانات الـ Provider كـ Map.
  // ============================================================
  Map<String, dynamic> _toMap() {
    return {
      'waterIntake': _waterIntake,
      'caloriesIntake': _caloriesIntake,
      'targetWater': _targetWater,
      'targetCalories': _targetCalories,
      'condition': _condition,
      'otherCondition': _otherCondition,
      'symptoms': _symptoms,
      'severity': _severity,
      'triggers': _triggers,
      'medications': _medications,
      'medicationSchedules': _medicationSchedules,
      'weight': _weight,
      'height': _height,
      'targetWeight': _targetWeight,
      'goal': _goal,
      'points': _points,
      'level': _level,
      'xp': _xp,
      'age': _age,
      'gender': _gender,
      'isProfileSetup': _isProfileSetup,
      'lastUpdatedDate': _lastUpdatedDate,
      'streakDays': _streakDays,
      'lastLoginDate': _lastLoginDate,
    };
  }

  // ============================================================
  // BLOCK 14: clearAllData() — مسح البيانات عند تسجيل الخروج
  //
  // 🔍 لماذا نمسح البيانات عند الخروج؟
  //   لحماية خصوصية المستخدم — لو استخدم شخص آخر الهاتف،
  //   لا يجب أن يرى بيانات المستخدم السابق.
  // ============================================================
  void clearAllData() {
    _waterIntake = 0;
    _caloriesIntake = 0;
    _targetWater = 2000;
    _targetCalories = 2000;
    _condition = '';
    _otherCondition = '';
    _symptoms = [];
    _severity = 'متوسطة';
    _triggers = [];
    _medications = '';
    _medicationSchedules = [];
    _weight = 0;
    _height = 0;
    _targetWeight = 0;
    _goal = 'الحفاظ على الوزن';
    _points = 0;
    _level = 1;
    _xp = 0;
    _isProfileSetup = false;
    _lastUpdatedDate = '';
    notifyListeners(); // أخبر الـ Widgets أن كل البيانات مسحت
  }

  // إعادة تحميل البيانات (يُستدعى من خارج الـ Provider عند الحاجة)
  void refreshData() {
    _loadData();
  }
  
  // ============================================================
  // BLOCK 15: updateMedicationSchedules() — تحديث جدول الأدوية
  //
  // 🔍 ما هو medicationSchedules؟
  //   قائمة من Maps، كل Map يمثل دواءً وجدوله:
  //   { 'name': 'ميتفورمين', 'time': '08:00', 'dose': 'حبة' }
  //   يُستخدم لجدولة إشعارات تذكير الأدوية.
  // ============================================================
  Future<void> updateMedicationSchedules(List<Map<String, dynamic>> schedules) async {
    _medicationSchedules = schedules;
    
    // حفظ في Hive
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest_user';
    await LocalDbService().saveHealthProfile(uid, _toMap());
    
    if (uid != 'guest_user') {
      try {
        // تحديث جدول الأدوية في Firestore فقط (update لا set)
        await FirebaseFirestore.instance
            .collection('health_profiles')
            .doc(uid)
            .update({
          'medicationSchedules': _medicationSchedules,
        });
      } catch (e) {
        // إضافة للقائمة المعلقة إذا فشل الإنترنت
        await LocalDbService().addPendingTask('health_profile', _toMap());
      }
    }
    
    // تحديث إشعارات الأدوية بناءً على الجدول الجديد
    if (_isProfileSetup) {
      await NotificationService().scheduleMedicationReminders(_medicationSchedules);
    }
    
    notifyListeners();
  }

  // ============================================================
  // BLOCK 16: _fetchWeeklyHistory() — جلب تاريخ السعرات الأسبوعي
  //
  // 🔍 كيف يعمل هذا؟
  //   1. نحدد النطاق الزمني: اليوم الحالي - 7 أيام
  //   2. نجلب كل سجلات السعرات من Firestore في هذا النطاق
  //   3. نُوزِّعها على مصفوفة من 7 عناصر (كل عنصر = يوم)
  //      العنصر [6] = اليوم الحالي
  //      العنصر [5] = أمس
  //      ...
  //      العنصر [0] = منذ 6 أيام
  //
  // 🔍 لماذا نحتاج هذا؟
  //   لرسم الرسم البياني في HealthDashboardScreen.
  // ============================================================
  Future<void> _fetchWeeklyHistory(String uid) async {
    final now = DateTime.now();
    // تاريخ منذ 6 أيام (نريد 7 أيام شاملين اليوم)
    final sevenDaysAgo = now.subtract(const Duration(days: 6));
    
    // جلب سجلات السعرات من Firestore
    final query = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('calorie_logs')
        .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(
            DateTime(sevenDaysAgo.year, sevenDaysAgo.month, sevenDaysAgo.day)))
        .get();

    // مصفوفة من 7 عناصر — كل عنصر يمثل مجموع سعرات يوم واحد
    List<int> dailyTotals = List.filled(7, 0);
    
    for (var doc in query.docs) {
      final data = doc.data();
      final timestamp = data['timestamp'] as Timestamp?;
      if (timestamp == null) continue;
      
      final date = timestamp.toDate();
      // حساب كم يوم مضى منذ هذا التاريخ
      final dayDiff = DateTime(now.year, now.month, now.day)
          .difference(DateTime(date.year, date.month, date.day))
          .inDays;
      
      if (dayDiff >= 0 && dayDiff < 7) {
        // تحديد الفهرس: اليوم الحالي = 6، أمس = 5، ...
        int index = 6 - dayDiff;
        if (index >= 0) {
          dailyTotals[index] += (data['amount'] as num).toInt();
        }
      }
    }
    
    _weeklyCalories = dailyTotals;
    notifyListeners(); // تحديث الرسم البياني
  }
}
