// ============================================================
// الملف: providers/symptom_provider.dart
// الوظيفة: إدارة بيانات الأعراض الصحية المسجَّلة
// المكانة: State Management Layer
//
// 🎯 ما الذي يديره SymptomProvider؟
//   - قائمة الأعراض المسجَّلة بالمستخدم
//   - إضافة أعراض جديدة
//   - مزامنة البيانات مع Firebase
//   - كاش محلي في Hive للعمل Offline
//
// 🔍 استراتيجية المزامنة المزدوجة:
//   عند التهيئة:
//   1. _loadFromCache() → يقرأ من Hive فوراً (Offline First)
//   2. _listenToSymptoms() → يستمع لـ Firestore Stream (تحديث مستمر)
//
// 🔗 من يستمع لـ SymptomProvider؟
//   - SymptomsScreen → يعرض قائمة الأعراض
// ============================================================

import 'package:flutter/material.dart';
import '../models/symptom.dart';
import '../services/firebase_service.dart';
import '../services/local_db_service.dart';

class SymptomProvider extends ChangeNotifier {
  final FirebaseService _firebaseService = FirebaseService();

  // قائمة الأعراض — private لحماية البيانات
  List<Symptom> _symptoms = [];

  // حالة التحميل — تُستخدم لعرض Loading Indicator في الـ UI
  bool _isLoading = false;

  // Getters
  List<Symptom> get symptoms => _symptoms;
  bool get isLoading => _isLoading;

  // ============================================================
  // Constructor — تهيئة البيانات من مصدرين
  // ============================================================
  SymptomProvider() {
    _loadFromCache();     // 1. تحميل سريع من Hive (يعمل Offline)
    _listenToSymptoms(); // 2. الاستماع المستمر لـ Firestore
  }

  // ============================================================
  // BLOCK 1: _loadFromCache() — تحميل من Hive
  //
  // 🔍 لماذا نُحوِّل بـ Symptom.fromMap(m, '')?
  //   البيانات في Hive محفوظة كـ List<Map>.
  //   نُحوِّل كل Map إلى Symptom object.
  //   '' → ID فارغ لأن Hive لا يحفظ ID كـ Firestore Document ID.
  // ============================================================
  void _loadFromCache() {
    final cachedData = LocalDbService().getCachedSymptoms();
    if (cachedData.isNotEmpty) {
      _symptoms = cachedData.map((m) => Symptom.fromMap(Map<String, dynamic>.from(m), '')).toList();
      notifyListeners(); // عرض البيانات المحلية فوراً
    }
  }

  // ============================================================
  // BLOCK 2: _listenToSymptoms() — الاستماع المستمر لـ Firestore
  //
  // 🔍 ما هو Stream و listen() هنا؟
  //   getSymptomsStream() تُرجع Stream<List<Symptom>>.
  //   هذا Stream يُرسل List<Symptom> جديدة في كل مرة تتغير
  //   بيانات Firestore (إضافة أو تعديل أو حذف).
  //   listen((data) { ... }) → عند وصول بيانات جديدة، نُنفِّذ هذا الكود.
  //
  // 🔍 مثال عملي:
  //   - مستخدم يُضيف عَرَضاً في الهاتف
  //   - Firestore تُحدَّث
  //   - Stream يُرسل القائمة الجديدة
  //   - listen() يستقبلها → نُحدِّث _symptoms → notifyListeners()
  //   - SymptomsScreen يتحدث بدون Refresh
  // ============================================================
  void _listenToSymptoms() {
    _firebaseService.getSymptomsStream().listen((data) {
      _symptoms = data; // استبدال القائمة بالبيانات الجديدة من Firestore
      // تحديث الكاش المحلي بأحدث البيانات
      LocalDbService().cacheSymptoms(data.map((s) => s.toMap()).toList());
      notifyListeners(); // تحديث الـ UI
    });
  }

  // ============================================================
  // BLOCK 3: addSymptom() — إضافة عَرَض جديد
  //
  // 🔍 Pattern: Optimistic Update (تحديث متفائل)
  //   بدلاً من انتظار Firebase ثم التحديث:
  //   1. نُضيف للقائمة المحلية فوراً (المستخدم يرى التغيير في الحال)
  //   2. نُحاوِل الحفظ في Firebase
  //      - نجح → ممتاز، Firebase يُحدِّث الـ ID الحقيقي
  //      - فشل → نحفظ في Hive كـ Pending Task لاحقاً
  //
  // 🔍 لماذا ID مؤقت (Temporary ID)؟
  //   عند إضافة العَرَض محلياً قبل Firebase، لا نملك ID حقيقياً بعد.
  //   نستخدم millisecondsSinceEpoch كـ ID مؤقت.
  //   عند الإضافة لـ Firestore، تُعطيه ID حقيقياً تلقائياً.
  //   الـ Stream سيُحدِّث القائمة بعد ذلك بالـ ID الصحيح.
  // ============================================================
  Future<void> addSymptom({
    required List<String> selectedSymptoms,
    required String severity,
    required String note,
  }) async {
    // 1. إظهار Loading Indicator
    _isLoading = true;
    notifyListeners();

    // 2. إنشاء كائن Symptom جديد
    final newSymptom = Symptom(
      id: DateTime.now().millisecondsSinceEpoch.toString(), // ID مؤقت
      note: note,
      severity: severity,
      symptoms: selectedSymptoms,
      timestamp: DateTime.now(),
    );

    // 3. 🌟 تحديث فوري محلي — المستخدم يرى العَرَض فوراً بدون انتظار
    _symptoms.insert(0, newSymptom); // إضافة في أول القائمة (الأحدث أولاً)
    LocalDbService().cacheSymptoms(_symptoms.map((s) => s.toMap()).toList());
    notifyListeners(); // عرض العَرَض الجديد في الـ UI

    // 4. محاولة حفظ في Firebase
    try {
      await _firebaseService.logSymptom(newSymptom);
    } catch (e) {
      // إذا فشل الإنترنت → حفظ في قائمة المعلقة لرفعها لاحقاً
      await LocalDbService().addPendingTask('symptom', newSymptom.toMap());
    }
    
    _isLoading = false;
    notifyListeners();
  }
}
