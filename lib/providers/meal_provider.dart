// ============================================================
// الملف: providers/meal_provider.dart
// الوظيفة: إدارة مفكرة الطعام اليومية للمستخدم
// المكانة: State Management Layer
//
// 🎯 ما الذي يديره MealProvider؟
//   - قائمة الوجبات المسجَّلة للمستخدم اليوم
//   - إضافة وجبات جديدة مع صورة ومزاج
//   - مزامنة مع Firebase وكاش محلي Hive
//
// 🔍 لاحظي التشابه الكبير مع SymptomProvider:
//   كلاهما يستخدم نفس النمط تماماً:
//   - _loadFromCache → _listenToStream → Optimistic Update
//   هذا تصميم متسق ومتوقع يُسهِّل الفهم والصيانة.
//
// 🔗 من يستمع لـ MealProvider؟
//   - FoodDiaryScreen → يعرض قائمة الوجبات
// ============================================================

import 'package:flutter/material.dart';
import '../models/meal.dart';
import '../services/firebase_service.dart';
import '../services/local_db_service.dart';

class MealProvider extends ChangeNotifier {
  final FirebaseService _firebaseService = FirebaseService();
  List<Meal> _meals = [];
  bool _isLoading = false;

  List<Meal> get meals => _meals;
  bool get isLoading => _isLoading;

  // ============================================================
  // Constructor — نفس استراتيجية SymptomProvider
  // ============================================================
  MealProvider() {
    _loadFromCache();  // 1. تحميل سريع من Hive
    _listenToMeals(); // 2. استماع مستمر لـ Firestore
  }

  // ============================================================
  // _loadFromCache() — قراءة الوجبات من Hive المحلي
  //
  // 🔍 getCachedMeals() → تُرجع List<Map<dynamic, dynamic>>
  //   نُحوِّل كل Map إلى Meal object بـ Meal.fromMap(m, '')
  //   '' → ID فارغ (الـ ID الحقيقي يأتي من Firestore)
  // ============================================================
  void _loadFromCache() {
    final cachedData = LocalDbService().getCachedMeals();
    if (cachedData.isNotEmpty) {
      _meals = cachedData.map((m) => Meal.fromMap(Map<String, dynamic>.from(m), '')).toList();
      notifyListeners();
    }
  }

  // ============================================================
  // _listenToMeals() — الاستماع المستمر لتغييرات Firestore
  //
  // 🔍 getMealsStream() → Stream<List<Meal>>
  //   كل مرة يُضاف أو يُحذف أو يُعدَّل في Firestore
  //   يُرسل Stream قائمة جديدة تلقائياً.
  //
  // 🔍 data.map((m) => m.toMap()).toList()
  //   نُحوِّل كل Meal إلى Map ثم نُحدِّث الكاش.
  //   Arrow function: (m) => m.toMap() تعادل:
  //   (Meal m) { return m.toMap(); }
  // ============================================================
  void _listenToMeals() {
    _firebaseService.getMealsStream().listen((data) {
      _meals = data;
      // تحديث الكاش المحلي بأحدث البيانات من Firestore
      LocalDbService().cacheMeals(data.map((m) => m.toMap()).toList());
      notifyListeners();
    });
  }

  // ============================================================
  // addMeal() — إضافة وجبة جديدة
  //
  // 🔍 نفس Pattern الـ Optimistic Update من SymptomProvider:
  //   1. أظهر Loading
  //   2. أنشئ Meal object
  //   3. أضفه فوراً للقائمة المحلية + Hive
  //   4. حاول رفعه لـ Firebase
  //      - نجح → انتهى الأمر، Firebase يُحدِّث الـ ID الحقيقي
  //      - فشل → أضفه للـ Pending Queue
  //   5. أخفِ Loading
  //
  // 🔍 imageUrl اختيارية (String?):
  //   بعض الوجبات تُسجَّل بدون صورة، لذلك هي nullable.
  // ============================================================
  Future<void> addMeal({
    required String name,
    required String description,
    String? imageUrl,    // الصورة اختيارية
    required String mood,
  }) async {
    _isLoading = true;
    notifyListeners();

    final newMeal = Meal(
      id: DateTime.now().millisecondsSinceEpoch.toString(), // ID مؤقت
      name: name,
      description: description,
      imageUrl: imageUrl,
      mood: mood,
      timestamp: DateTime.now(),
    );

    // 🌟 تحديث فوري محلي — المستخدم يرى الوجبة فوراً
    _meals.insert(0, newMeal); // إضافة في أول القائمة (الأحدث أولاً)
    LocalDbService().cacheMeals(_meals.map((m) => m.toMap()).toList());
    notifyListeners();

    // محاولة حفظ في Firebase
    try {
      await _firebaseService.logMeal(newMeal);
    } catch (e) {
      // إذا فشل → حفظ في قائمة المعلقة
      await LocalDbService().addPendingTask('meal', newMeal.toMap());
    }
    
    _isLoading = false;
    notifyListeners();
  }
}
