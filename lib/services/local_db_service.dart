// ============================================================
// الملف: services/local_db_service.dart
// الوظيفة: إدارة كل عمليات قاعدة البيانات المحلية (Hive)
// المكانة: Service Layer — بوابة موحّدة للبيانات المحلية
//
// 🎯 ما هو دور هذا الملف؟
//   كما أن FirebaseService هو بوابة Firestore،
//   فإن LocalDbService هو بوابة Hive (قاعدة البيانات المحلية).
//   يُجرِّد كل عمليات القراءة والكتابة المحلية في مكان واحد.
//
// 🔍 ما هو Hive؟
//   قاعدة بيانات NoSQL محلية خفيفة وسريعة جداً.
//   تعمل على الجهاز بدون إنترنت.
//   تُخزِّن البيانات كـ مفاتيح-قيم (Key-Value Pairs).
//   مثال: box.put('name', 'أميرة') → box.get('name') = 'أميرة'
//
// 🔍 Singleton Pattern:
//   نُريد نسخة واحدة فقط من LocalDbService في التطبيق كله.
//   إذا أنشأنا نسختين، قد تتعارض العمليات أو تتكرر.
//
//   كيف نُنفِّذ Singleton في Dart؟
//   static final _instance = LocalDbService._internal();
//   factory LocalDbService() => _instance;  ← دائماً يُرجع نفس النسخة
//   LocalDbService._internal();              ← Constructor خاص
//
//   عند كتابة LocalDbService() في أي مكان،
//   دائماً تُرجع نفس النسخة (_instance) بدلاً من إنشاء جديدة.
// ============================================================

import 'package:hive/hive.dart';

class LocalDbService {
  // ============================================================
  // BLOCK 1: Singleton Implementation
  //
  // 🔍 static final → متغير ثابت على مستوى الكلاس (ليس على مستوى النسخة)
  //   يُحفظ في الذاكرة مرة واحدة طوال عمر التطبيق.
  //
  // 🔍 factory constructor:
  //   عند استدعاء LocalDbService()، يُرجع _instance (الموجودة)
  //   بدلاً من إنشاء نسخة جديدة.
  //   هذا هو جوهر Singleton.
  //
  // 🔍 _internal() constructor:
  //   Constructor خاص (private) — لا يمكن استدعاؤه من الخارج.
  //   يُستدعى فقط مرة واحدة عند إنشاء _instance.
  // ============================================================
  static final LocalDbService _instance = LocalDbService._internal();
  factory LocalDbService() => _instance;
  LocalDbService._internal();

  // ============================================================
  // BLOCK 2: الملف الصحي (Health Profile)
  //
  // 🔍 Hive.box('health_profile'):
  //   نُفتِح هذا الـ Box في main.dart مرة واحدة.
  //   هنا نستخدمه مباشرة بـ Hive.box() (بدون await لأنه مفتوح بالفعل).
  //
  // 🔍 box.put(key, value) → يحفظ قيمة بمفتاح
  // 🔍 box.get(key) → يجلب قيمة بمفتاح (null إذا لم تكن موجودة)
  // 🔍 box.containsKey(key) → تحقق من وجود مفتاح
  // ============================================================

  // حفظ الملف الصحي محلياً (uid كمفتاح)
  Future<void> saveHealthProfile(String uid, Map<String, dynamic> data) async {
    final box = Hive.box('health_profile');
    await box.put(uid, data); // uid كمفتاح → كل مستخدم له ملف منفصل
  }

  // قراءة الملف الصحي المحفوظ
  Map<String, dynamic>? getHealthProfile(String uid) {
    final box = Hive.box('health_profile');
    final data = box.get(uid); // يُرجع null إذا لم يُحفظ بعد
    if (data != null) {
      // تحويل من Map<dynamic, dynamic> (نوع Hive) إلى Map<String, dynamic>
      return Map<String, dynamic>.from(data as Map);
    }
    return null;
  }

  // ============================================================
  // BLOCK 3: كاش الأعراض (Symptoms Cache)
  //
  // 🔍 'symptoms_cache' → مفتاح ثابت في الـ Box
  //   كل أعراض المستخدم محفوظة تحت هذا المفتاح كـ List<Map>
  // ============================================================

  // حفظ قائمة الأعراض في الكاش المحلي
  Future<void> cacheSymptoms(List<Map<String, dynamic>> symptoms) async {
    final box = Hive.box('symptoms');
    await box.put('symptoms_cache', symptoms);
  }

  // قراءة الأعراض من الكاش
  List<Map<dynamic, dynamic>> getCachedSymptoms() {
    final box = Hive.box('symptoms');
    final data = box.get('symptoms_cache');
    if (data != null) {
      // تحويل آمن من List<dynamic> إلى List<Map<dynamic, dynamic>>
      return List<Map<dynamic, dynamic>>.from(
          (data as List).map((item) => item as Map<dynamic, dynamic>));
    }
    return []; // لا يوجد كاش → قائمة فارغة
  }

  // ============================================================
  // BLOCK 4: كاش الوجبات (Meals Cache)
  // نفس نمط الأعراض تماماً
  // ============================================================

  Future<void> cacheMeals(List<Map<String, dynamic>> meals) async {
    final box = Hive.box('meals');
    await box.put('meals_cache', meals);
  }

  List<Map<dynamic, dynamic>> getCachedMeals() {
    final box = Hive.box('meals');
    final data = box.get('meals_cache');
    if (data != null) {
      return List<Map<dynamic, dynamic>>.from(
          (data as List).map((item) => item as Map<dynamic, dynamic>));
    }
    return [];
  }

  // ============================================================
  // BLOCK 5: جلسات المحادثة (Chat Sessions)
  //
  // 🔍 chat_sessions box:
  //   كل جلسة محادثة تُحفظ بـ ID الجلسة كمفتاح.
  //   هذا يُتيح:
  //   - تحديث جلسة واحدة بدون مسح الأخريات
  //   - حذف جلسة واحدة مباشرة بمعرفة ID
  //   - جلب جلسة واحدة سريعاً بدون تحميل الكل
  // ============================================================

  // حفظ جلسة محادثة
  Future<void> saveChatSession(String sessionId, Map<String, dynamic> data) async {
    final box = Hive.box('chat_sessions');
    await box.put(sessionId, data); // sessionId كمفتاح
  }

  // جلب كل جلسات المحادثة
  List<Map<dynamic, dynamic>> getAllChatSessions() {
    final box = Hive.box('chat_sessions');
    // box.values → قائمة بكل القيم (بدون المفاتيح)
    return box.values.map((item) => item as Map<dynamic, dynamic>).toList();
  }

  // حذف جلسة محادثة واحدة
  Future<void> deleteChatSession(String sessionId) async {
    final box = Hive.box('chat_sessions');
    await box.delete(sessionId); // حذف بالمفتاح
  }

  // حذف جميع جلسات المحادثة (مسح السجل)
  Future<void> clearAllChatSessions() async {
    final box = Hive.box('chat_sessions');
    await box.clear(); // مسح كل محتوى الـ Box
  }

  // ============================================================
  // BLOCK 6: قائمة المهام المعلقة (Pending Tasks Queue)
  //
  // 🎯 ما هو نظام المهام المعلقة؟
  //   إذا حاول المستخدم حفظ بيانات (عَرَض، وجبة) بدون إنترنت:
  //   1. نحفظ محلياً في Hive (فوراً)
  //   2. نُضيف المهمة في قائمة "pending" في Hive
  //   3. عند عودة الإنترنت، SyncService يُرسل المهام المعلقة لـ Firebase
  //
  //   هذا يُسمى Offline-First Architecture.
  //
  // 🔍 هيكل كل مهمة:
  //   { 'type': 'symptom' | 'meal' | 'health_profile', 'data': { ... } }
  //
  // 🔍 'pending_tasks' → مفتاح ثابت لقائمة المهام في settings box
  // ============================================================

  // جلب قائمة المهام المعلقة
  List<dynamic> getPendingTasks() {
    final box = Hive.box('settings');
    return box.get('pending_tasks', defaultValue: []) as List; // [] إذا لا توجد مهام
  }

  // إضافة مهمة جديدة للقائمة المعلقة
  Future<void> addPendingTask(String type, Map<String, dynamic> data) async {
    final box = Hive.box('settings');
    final tasks = getPendingTasks(); // جلب القائمة الحالية
    tasks.add({'type': type, 'data': data}); // إضافة المهمة الجديدة
    await box.put('pending_tasks', tasks); // حفظ القائمة المحدَّثة
  }

  // مسح كل المهام المعلقة (بعد مزامنتها بنجاح)
  Future<void> clearPendingTasks() async {
    final box = Hive.box('settings');
    await box.put('pending_tasks', []); // إعادة ضبط القائمة لفارغة
  }
}
