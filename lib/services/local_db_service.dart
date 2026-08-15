import 'package:hive/hive.dart';

class LocalDbService {
  static final LocalDbService _instance = LocalDbService._internal();
  factory LocalDbService() => _instance;
  LocalDbService._internal();

  // صناديق البيانات
  final String _settingsBox = 'settings';
  final String _healthBox = 'health_profile';
  final String _symptomsBox = 'symptoms';
  final String _mealsBox = 'meals';

  // 1. حفظ واسترجاع الملف الصحي
  Future<void> saveHealthProfile(String userId, Map<String, dynamic> profile) async {
    final box = Hive.box(_healthBox);
    await box.put('profile_$userId', profile);
  }

  Map<String, dynamic>? getHealthProfile(String userId) {
    final box = Hive.box(_healthBox);
    final data = box.get('profile_$userId');
    return data != null ? Map<String, dynamic>.from(data) : null;
  }

  // 2. سجل الأعراض (Offline Cache)
  Future<void> cacheSymptoms(List<Map<String, dynamic>> symptoms) async {
    final box = Hive.box(_symptomsBox);
    await box.put('cached_symptoms', symptoms);
  }

  List<Map<String, dynamic>> getCachedSymptoms() {
    final box = Hive.box(_symptomsBox);
    final data = box.get('cached_symptoms');
    if (data == null) return [];
    return (data as List).map((item) => Map<String, dynamic>.from(item as Map)).toList();
  }

  // 3. مفكرة الطعام (Offline Cache)
  Future<void> cacheMeals(List<Map<String, dynamic>> meals) async {
    final box = Hive.box(_mealsBox);
    await box.put('cached_meals', meals);
  }

  List<Map<String, dynamic>> getCachedMeals() {
    final box = Hive.box(_mealsBox);
    final data = box.get('cached_meals');
    if (data == null) return [];
    return (data as List).map((item) => Map<String, dynamic>.from(item as Map)).toList();
  }

  // 4. حفظ المهام المعلقة للرفع لاحقاً (Background Sync)
  Future<void> addPendingTask(String type, Map<String, dynamic> data) async {
    final box = Hive.box(_settingsBox);
    final tasks = List.from(box.get('pending_tasks', defaultValue: []));
    tasks.add({'type': type, 'data': data, 'timestamp': DateTime.now().toIso8601String()});
    await box.put('pending_tasks', tasks);
  }

  List<Map<String, dynamic>> getPendingTasks() {
    final box = Hive.box(_settingsBox);
    final data = box.get('pending_tasks', defaultValue: []);
    if (data == null) return [];
    return (data as List).map((item) => Map<String, dynamic>.from(item as Map)).toList();
  }

  Future<void> clearPendingTasks() async {
    final box = Hive.box(_settingsBox);
    await box.put('pending_tasks', []);
  }
}
