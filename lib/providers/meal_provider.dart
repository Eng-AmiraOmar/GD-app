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

  MealProvider() {
    _loadFromCache();
    _listenToMeals();
  }

  void _loadFromCache() {
    final cachedData = LocalDbService().getCachedMeals();
    if (cachedData.isNotEmpty) {
      _meals = cachedData.map((m) => Meal.fromMap(m, '')).toList();
      notifyListeners();
    }
  }

  void _listenToMeals() {
    _firebaseService.getMealsStream().listen((data) {
      _meals = data;
      // تحديث الكاش المحلي
      LocalDbService().cacheMeals(data.map((m) => m.toMap()).toList());
      notifyListeners();
    });
  }

  Future<void> addMeal({
    required String name,
    required String description,
    String? imageUrl,
    required String mood,
  }) async {
    _isLoading = true;
    notifyListeners();

    final newMeal = Meal(
      id: DateTime.now().millisecondsSinceEpoch.toString(), // Temporary ID
      name: name,
      description: description,
      imageUrl: imageUrl,
      mood: mood,
      timestamp: DateTime.now(),
    );

    // 🌟 تحديث فوري محلي لتظهر في الواجهة مباشرة
    _meals.insert(0, newMeal);
    LocalDbService().cacheMeals(_meals.map((m) => m.toMap()).toList());
    notifyListeners();

    try {
      await _firebaseService.logMeal(newMeal);
    } catch (e) {
      // حفظ المهمة للرفع لاحقاً
      await LocalDbService().addPendingTask('meal', newMeal.toMap());
    }
    
    _isLoading = false;
    notifyListeners();
  }
}
