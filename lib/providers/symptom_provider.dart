import 'package:flutter/material.dart';
import '../models/symptom.dart';
import '../services/firebase_service.dart';
import '../services/local_db_service.dart';

class SymptomProvider extends ChangeNotifier {
  final FirebaseService _firebaseService = FirebaseService();
  List<Symptom> _symptoms = [];
  bool _isLoading = false;

  List<Symptom> get symptoms => _symptoms;
  bool get isLoading => _isLoading;

  SymptomProvider() {
    _loadFromCache();
    _listenToSymptoms();
  }

  void _loadFromCache() {
    final cachedData = LocalDbService().getCachedSymptoms();
    if (cachedData.isNotEmpty) {
      _symptoms = cachedData.map((m) => Symptom.fromMap(m, '')).toList();
      notifyListeners();
    }
  }

  void _listenToSymptoms() {
    _firebaseService.getSymptomsStream().listen((data) {
      _symptoms = data;
      // تحديث الكاش المحلي
      LocalDbService().cacheSymptoms(data.map((s) => s.toMap()).toList());
      notifyListeners();
    });
  }

  Future<void> addSymptom({
    required List<String> selectedSymptoms,
    required String severity,
    required String note,
  }) async {
    _isLoading = true;
    notifyListeners();

    final newSymptom = Symptom(
      id: DateTime.now().millisecondsSinceEpoch.toString(), // Temporary ID
      note: note,
      severity: severity,
      symptoms: selectedSymptoms,
      timestamp: DateTime.now(),
    );

    // 🌟 تحديث فوري محلي لتظهر في الواجهة مباشرة
    _symptoms.insert(0, newSymptom);
    LocalDbService().cacheSymptoms(_symptoms.map((s) => s.toMap()).toList());
    notifyListeners();

    try {
      await _firebaseService.logSymptom(newSymptom);
    } catch (e) {
      // حفظ المهمة للرفع لاحقاً إذا فشل الاتصال
      await LocalDbService().addPendingTask('symptom', newSymptom.toMap());
    }
    
    _isLoading = false;
    notifyListeners();
  }
}
