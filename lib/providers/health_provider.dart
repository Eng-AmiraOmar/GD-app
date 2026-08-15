import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/notification_service.dart';
import '../services/local_db_service.dart';
import '../services/firebase_service.dart';

class HealthProvider extends ChangeNotifier {
  // الحالة الصحية
  int _waterIntake = 0;
  int _caloriesIntake = 0;
  int _targetWater = 2000;
  int _targetCalories = 2000;
  List<int> _weeklyCalories = [0, 0, 0, 0, 0, 0, 0];
  bool _isProfileSetup = false;
  
  // الملف الطبي
  String _condition = '';
  String _otherCondition = '';
  List<String> _symptoms = [];
  String _severity = 'متوسطة';
  List<String> _triggers = [];
  String _medications = '';
  List<Map<String, dynamic>> _medicationSchedules = [];
  String _discoveryDate = '';
  bool _hasFamilyHistory = false;
  
  // ديموغرافية وقياسات
  int _age = 25;
  String _gender = 'ذكر'; 
  double _weight = 0;
  double _height = 0;
  double _targetWeight = 0;
  String _goal = 'الحفاظ على الوزن';

  // نظام النقاط
  int _points = 0;
  int _level = 1;
  int _xp = 0;
  String _lastUpdatedDate = '';
  int _streakDays = 0;       // الأيام المتتالية الحقيقية
  String _lastLoginDate = ''; // آخر يوم دخل فيه التطبيق

  // منع تكرار تحميل البيانات
  bool _isDataLoaded = false;

  void _checkDailyReset() {
    final today = DateTime.now().toIso8601String().split('T').first;
    if (_lastUpdatedDate != today) {
      if (_lastUpdatedDate.isNotEmpty) {
        // Reset progress for the new day
        _waterIntake = 0;
        _caloriesIntake = 0;
      }
      _lastUpdatedDate = today;
      final uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest_user';
      LocalDbService().saveHealthProfile(uid, _toMap());
    }
  }

  // حساب الأيام المتتالية الحقيقية
  void _updateStreak() {
    final today = DateTime.now().toIso8601String().split('T').first;
    if (_lastLoginDate == today) return; // نفس اليوم - لا تغيير

    if (_lastLoginDate.isNotEmpty) {
      try {
        final last = DateTime.parse(_lastLoginDate);
        final now = DateTime.parse(today);
        final diff = now.difference(last).inDays;
        if (diff == 1) {
          _streakDays++; // يوم متتالي
        } else if (diff > 1) {
          _streakDays = 1; // انكسر السلسلة
        }
      } catch (_) {
        _streakDays = 1;
      }
    } else {
      _streakDays = 1; // أول دخول
    }
    _lastLoginDate = today;
  }

  // Getters
  int get waterIntake => _waterIntake;
  int get caloriesIntake => _caloriesIntake;
  int get targetWater => _targetWater;
  int get targetCalories => _targetCalories;
  List<int> get weeklyCalories => _weeklyCalories;
  bool get isProfileSetup => _isProfileSetup;
  
  String get condition => _condition;
  String get otherCondition => _otherCondition;
  List<String> get symptoms => _symptoms;
  String get severity => _severity;
  List<String> get triggers => _triggers;
  String get medications => _medications;
  List<Map<String, dynamic>> get medicationSchedules => _medicationSchedules;
  String get discoveryDate => _discoveryDate;
  bool get hasFamilyHistory => _hasFamilyHistory;

  int get age => _age;
  String get gender => _gender;
  double get weight => _weight;
  double get height => _height;
  double get targetWeight => _targetWeight;
  String get goal => _goal;

  int get points => _points;
  int get level => _level;
  int get xp => _xp;
  int get xpToNextLevel => _level * 100;
  int get streakDays => _streakDays;

  HealthProvider() {
    // نستمع لتغيرات حالة المصادقة فقط — بدون استدعاء مزدوج
    FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user != null) {
        _isDataLoaded = false; // أعد تعيين الـ flag لمستخدم جديد
        _loadData();
      } else {
        clearAllData();
      }
    });
    // تحميل أولي للمستخدم الحالي إذا كان مسجلاً بالفعل عند بدء التطبيق
    if (FirebaseAuth.instance.currentUser != null) {
      _loadData();
    }
  }

  Future<void> _loadData() async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest_user';

    // 1. تحميل الداتا من Hive باستخدام UID الخاص بالمستخدم لضمان الخصوصية
    final localData = LocalDbService().getHealthProfile(uid);
    if (localData != null) {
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
    
    _checkDailyReset();
    _updateStreak(); // حساب الـ streak عند كل تحميل

    // 2. تحميل وتحليل سجل السعرات للأسبوع الأخير (للمسجلين فقط)
    if (uid != 'guest_user') {
      await _fetchWeeklyHistory(uid);
    }
    
    // 🔔 جدولة الإشعارات تلقائياً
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
    
    notifyListeners();

    // 2. محاولة المزامنة مع فايربيس (للمسجلين فقط)
    if (uid != 'guest_user') {
      await loadFromFirestore();
    }
  }

  Future<void> loadFromFirestore() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final doc = await FirebaseFirestore.instance.collection('health_profiles').doc(user.uid).get();
      if (doc.exists) {
        final data = doc.data()!;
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

        // تحديث الكاش المحلي (Hive)
        await LocalDbService().saveHealthProfile(user.uid, _toMap());

        notifyListeners();
      }
    } catch (e) {
      print('Error loading from Firestore: $e');
    }
  }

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
    _condition = condition;
    _otherCondition = otherCondition ?? '';
    _symptoms = symptoms;
    _severity = severity;
    _triggers = triggers;
    _medications = medications;
    _discoveryDate = discoveryDate;
    _hasFamilyHistory = hasFamilyHistory;
    _isProfileSetup = true;

    // حفظ في Hive (محلي)
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest_user';
    await LocalDbService().saveHealthProfile(uid, _toMap());
    
    if (uid != 'guest_user') {
      try {
        await FirebaseFirestore.instance.collection('health_profiles').doc(uid).set(_toMap(), SetOptions(merge: true));
      } catch (e) {
        await LocalDbService().addPendingTask('health_profile', _toMap());
      }
    }

    // 🔔 جدولة الإشعارات الشخصية بعد حفظ الملف الصحي
    await NotificationService().scheduleAll(
      condition: _condition,
      waterMl: _waterIntake,
      calories: _caloriesIntake,
      targetWater: _targetWater,
      targetCalories: _targetCalories,
      medicationSchedules: _medicationSchedules,
    );
    
    // 🏆 مكافأة إكمال الملف الطبي
    addXP(50);
    
    notifyListeners();
  }

  Future<void> setupProfile({
    required double weight, 
    required double height, 
    required String goal,
    required double targetWeight,
    required int age,
    required String gender,
  }) async {
    // 1. حساب السعرات الأساسية باستخدام معادلة Mifflin-St Jeor
    // للرجال: BMR = (10 * weight) + (6.25 * height) - (5 * age) + 5
    // للنساء: BMR = (10 * weight) + (6.25 * height) - (5 * age) - 161
    
    double bmr;
    if (gender == 'ذكر') {
      bmr = (10 * weight) + (6.25 * height) - (5 * age) + 5;
    } else {
      bmr = (10 * weight) + (6.25 * height) - (5 * age) - 161;
    }
    
    int calculatedCalories = bmr.toInt();
    
    // تعديل حسب الهدف
    if (goal == 'إنقاص الوزن') {
      calculatedCalories = (bmr * 0.85).toInt(); // عجز خفيف
    } else if (goal == 'زيادة الوزن') {
      calculatedCalories = (bmr * 1.15).toInt(); // فائض خفيف
    }

    // 2. حساب احتياج الماء (35 مل لكل كجم + تعديل للوزن الزائد)
    int calculatedWater = (weight * 35).toInt();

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
        await FirebaseFirestore.instance.collection('health_profiles').doc(uid).set({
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

    // 🏆 مكافأة إعداد القياسات الحيوية
    addXP(30);

    notifyListeners();
  }

  int _lastWaterAdded = 0;

  void addWater(int amountML) async {
    _checkDailyReset();
    _lastWaterAdded = amountML;
    _waterIntake += amountML;
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await LocalDbService().saveHealthProfile(user.uid, _toMap());
    }
    await FirebaseService().logWaterIntake(amountML);
    
    // 🏆 إشعار إنجاز عند اكتمال هدف الماء
    if (_waterIntake >= _targetWater && _waterIntake - amountML < _targetWater) {
      await NotificationService().showAchievementNotification('الماء 💧');
      addXP(20); // مكافأة إضافية عند تحقيق الهدف
    }
    
    addXP(5); // 5 نقاط لكل مرة شرب

    notifyListeners();
  }

  void undoWater() async {
    _checkDailyReset();
    if (_lastWaterAdded > 0) {
      _waterIntake -= _lastWaterAdded;
      if (_waterIntake < 0) _waterIntake = 0;
      _lastWaterAdded = 0;
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await LocalDbService().saveHealthProfile(user.uid, _toMap());
      }
      notifyListeners();
    }
  }

  void resetWater() async {
    _waterIntake = 0;
    _lastWaterAdded = 0;
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await LocalDbService().saveHealthProfile(user.uid, _toMap());
    }
    notifyListeners();
  }

  void setWater(int value) async {
    _waterIntake = value < 0 ? 0 : value;
    _lastWaterAdded = 0;
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await LocalDbService().saveHealthProfile(user.uid, _toMap());
    }
    notifyListeners();
  }

  void addCalories(int amount) async {
    _checkDailyReset();
    _caloriesIntake += amount;
    _weeklyCalories[6] = _caloriesIntake;
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await LocalDbService().saveHealthProfile(user.uid, _toMap());
    }
    await FirebaseService().logCalorieIntake(amount);

    // 🏆 إشعار إنجاز عند اكتمال هدف السعرات
    if (_caloriesIntake >= _targetCalories && _caloriesIntake - amount < _targetCalories) {
      await NotificationService().showAchievementNotification('السعرات الحرارية 🔥');
      addXP(20); // مكافأة إضافية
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

  // 🏆 دالة إضافة الخبرة والنقاط
  void addXP(int amount) async {
    _xp += amount;
    _points += (amount / 2).floor();

    // فحص الارتقاء في المستوى
    if (_xp >= xpToNextLevel) {
      _xp -= xpToNextLevel;
      _level++;
      // يمكن إضافة إشعار هنا للارتقاء بالمستوى
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await LocalDbService().saveHealthProfile(user.uid, _toMap());
      await FirebaseFirestore.instance.collection('health_profiles').doc(user.uid).update({
        'xp': _xp,
        'points': _points,
        'level': _level,
      });
    }

    notifyListeners();
  }

  // محول البيانات لخريطة (Map) لتسهيل الحفظ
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

  // 🚪 تصفير البيانات عند تسجيل الخروج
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
    notifyListeners();
  }

  // 🔄 إعادة تحميل البيانات لمستخدم جديد
  void refreshData() {
    _loadData();
  }
  
  // 💊 تحديث جدول الأدوية (تنبيهات مخصصة)
  Future<void> updateMedicationSchedules(List<Map<String, dynamic>> schedules) async {
    _medicationSchedules = schedules;
    
    // حفظ في Hive
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest_user';
    await LocalDbService().saveHealthProfile(uid, _toMap());
    
    // حفظ في Firebase
    if (uid != 'guest_user') {
      try {
        await FirebaseFirestore.instance.collection('health_profiles').doc(uid).update({
          'medicationSchedules': _medicationSchedules,
        });
      } catch (e) {
        await LocalDbService().addPendingTask('health_profile', _toMap());
      }
    }
    
    // تحديث الإشعارات
    if (_isProfileSetup) {
      await NotificationService().scheduleMedicationReminders(_medicationSchedules);
    }
    
    notifyListeners();
  }

  Future<void> _fetchWeeklyHistory(String uid) async {
    final now = DateTime.now();
    final sevenDaysAgo = now.subtract(const Duration(days: 6));
    
    final query = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('calorie_logs')
        .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(DateTime(sevenDaysAgo.year, sevenDaysAgo.month, sevenDaysAgo.day)))
        .get();

    List<int> dailyTotals = List.filled(7, 0);
    
    for (var doc in query.docs) {
      final data = doc.data();
      final timestamp = data['timestamp'] as Timestamp?;
      if (timestamp == null) continue;
      
      final date = timestamp.toDate();
      final dayDiff = DateTime(now.year, now.month, now.day).difference(DateTime(date.year, date.month, date.day)).inDays;
      
      if (dayDiff >= 0 && dayDiff < 7) {
        int index = 6 - dayDiff;
        if (index >= 0) {
          dailyTotals[index] += (data['amount'] as num).toInt();
        }
      }
    }
    
    _weeklyCalories = dailyTotals;
    notifyListeners();
  }
}
