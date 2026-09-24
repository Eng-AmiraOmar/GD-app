// ============================================================
// الملف: services/sync_service.dart
// الوظيفة: مزامنة البيانات المعلقة مع Firebase عند عودة الإنترنت
// المكانة: Service Layer — ضمان اكتمال البيانات
//
// 🎯 لماذا نحتاج SyncService؟
//   المشكلة: المستخدم قد يسجّل عَرَضاً أو وجبة بدون إنترنت.
//   نحفظها محلياً فوراً في Hive.
//   لكن Firebase لم تستقبلها بعد.
//
//   الحل: SyncService
//   - يُراقِب قائمة "المهام المعلقة" في Hive
//   - عند عودة الإنترنت → يُرسِل كل المهام لـ Firebase
//   - بعد النجاح → يحذفها من القائمة
//
// 🔍 متى يُشغَّل SyncService؟
//   1. يدوياً: من بعض الشاشات عند الحاجة
//   2. تلقائياً: من Workmanager (كل 15 دقيقة في الخلفية)
//      - callbackDispatcher في main.dart يستدعيه
//
// 🔍 الـ Singleton هنا مهم جداً:
//   لو أُنشئت نسختان، قد يُرسَل نفس البيانات مرتين لـ Firebase!
// ============================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'local_db_service.dart';

class SyncService {
  // ============================================================
  // BLOCK 1: Singleton Pattern
  // ============================================================
  static final SyncService _instance = SyncService._internal();
  factory SyncService() => _instance;
  SyncService._internal();

  // علم (flag) لمنع تشغيل مزامنتين في نفس الوقت
  bool _isSyncing = false;

  // ============================================================
  // BLOCK 2: syncPendingTasks() — المزامنة الرئيسية
  //
  // 🔍 الحماية من التكرار:
  //   if (_isSyncing) return; → إذا كانت مزامنة جارية، لا تبدأ ثانية.
  //   _isSyncing = true → اقفل قبل البدء
  //   _isSyncing = false → افتح عند الانتهاء
  //   هذا يُسمى Mutex (Mutual Exclusion).
  //
  // 🔍 التحقق من المستخدم:
  //   لا فائدة من المزامنة إذا لم يكن هناك مستخدم مسجَّل.
  //   Firebase تحتاج uid لتعرف أين تحفظ البيانات.
  //
  // 🔍 منطق المزامنة:
  //   1. جلب كل المهام المعلقة من Hive
  //   2. لكل مهمة:
  //      - نُرسِلها لـ Firebase بناءً على نوعها (type)
  //      - إذا نجحت → نضيفها لقائمة الناجحة
  //      - إذا فشلت → نوقف ونحاول لاحقاً (break)
  //   3. نحذف المهام الناجحة من Hive
  //
  // 🔍 لماذا break عند الفشل؟
  //   إذا فشلت مهمة، غالباً لأن الإنترنت منقطع.
  //   لا فائدة من محاولة المهام التالية.
  //   نوقف ونحاول المزامنة كاملاً في المرة القادمة.
  // ============================================================
  Future<void> syncPendingTasks() async {
    if (_isSyncing) return; // منع التكرار
    
    // التحقق من وجود مستخدم مسجَّل
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final localDb = LocalDbService();
    final tasks = localDb.getPendingTasks(); // جلب المهام المعلقة
    
    if (tasks.isEmpty) return; // لا توجد مهام → لا حاجة للمزامنة

    _isSyncing = true;
    print('🔄 بدء مزامنة البيانات المعلقة (${tasks.length} مهام)...');

    final List successfulTasks = []; // قائمة المهام التي نجحت

    for (var task in tasks) {
      try {
        final type = task['type'];   // نوع المهمة: 'health_profile', 'symptom', 'meal'
        final data = task['data'];   // بيانات المهمة

        // ============================================================
        // إرسال المهمة لـ Firebase بناءً على نوعها
        //
        // 🔍 SetOptions(merge: true) للـ health_profile:
        //   لأن health_profile يُحدِّث حقولاً معيَّنة فقط.
        //   لا نريد حذف الملف كله لو أرسلنا تحديثاً جزئياً.
        //
        // 🔍 .add() للـ symptoms و meals:
        //   كل عَرَض أو وجبة هي Document جديد بـ ID تلقائي.
        // ============================================================
        if (type == 'health_profile') {
          await FirebaseFirestore.instance
              .collection('health_profiles')
              .doc(user.uid)
              .set(data, SetOptions(merge: true));
        } else if (type == 'symptom') {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .collection('symptoms')
              .add(data);
        } else if (type == 'meal') {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .collection('meals')
              .add(data);
        }
        
        successfulTasks.add(task); // المهمة نجحت → أضفها للقائمة الناجحة
      } catch (e) {
        print('❌ فشل مزامنة مهمة: $e');
        break; // توقف عند أول فشل (غالباً بسبب انقطاع الإنترنت)
      }
    }

    // ============================================================
    // BLOCK 3: تنظيف المهام الناجحة من Hive
    //
    // 🔍 المنطق:
    //   نجلب قائمة المهام من جديد.
    //   نُفيِّلتر المهام التي لم تنجح (الفاشلة أو التي لم نصل إليها).
    //   نُعيِّد كتابة القائمة بالمهام الفاشلة فقط.
    //
    // 🔍 remainingTasks.where(...).toList():
    //   where() تُرجع عناصر تحقق الشرط.
    //   !successfulTasks.contains(t) → العناصر غير الموجودة في الناجحة.
    // ============================================================
    if (successfulTasks.isNotEmpty) {
      final remainingTasks = tasks.where((t) => !successfulTasks.contains(t)).toList();
      await localDb.clearPendingTasks(); // مسح كل المهام
      
      // إعادة كتابة المهام الفاشلة فقط (للمحاولة لاحقاً)
      for (var t in remainingTasks) {
        await localDb.addPendingTask(t['type'], t['data']);
      }
      print('✅ تمت مزامنة ${successfulTasks.length} مهام بنجاح.');
    }

    _isSyncing = false; // إلغاء القفل
  }
}
