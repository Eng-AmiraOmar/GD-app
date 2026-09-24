// ============================================================
// الملف: services/chat_history_service.dart
// الوظيفة: حفظ واسترجاع وإدارة جلسات المحادثة مع الذكاء الاصطناعي
// المكانة: Service Layer — بوابة Hive لجلسات المحادثة
//
// 🎯 ما الذي يفعله هذا الملف؟
//   - حفظ كل جلسة محادثة في Hive بـ ID كمفتاح
//   - جلب الجلسات مُرتَّبة (المثبتة أولاً ثم الأحدث)
//   - البحث في عناوين ومحتوى الجلسات
//   - تطبيق حد أقصى لعدد الجلسات (_maxSessions = 50)
//     → حذف الأقدم تلقائياً لتوفير مساحة الجهاز
//   - تصدير جلسة كاملة كنص منسَّق
//
// 🔍 لماذا جميع الدوال static؟
//   لا نحتاج لإنشاء instance من ChatHistoryService.
//   نستدعي مباشرة: ChatHistoryService.getAllSessions()
//   هذا مناسب لخدمات الـ Database التي لا تحتاج State خاصة.
//   (مختلف عن Singleton — هنا لا نسخة على الإطلاق)
//
// 🔗 من يستخدم هذا الملف؟
//   - ChatScreen → تحميل وحفظ الجلسات
//   - ChatHistoryScreen → عرض قائمة الجلسات
// ============================================================

import 'package:hive/hive.dart';
import '../models/chat_session.dart';

class ChatHistoryService {
  // اسم Hive Box المخصص للمحادثات
  static const String boxName = 'chat_sessions';

  // الحد الأقصى للمحادثات المحفوظة (بعده يُحذف الأقدم تلقائياً)
  // 🔍 لماذا 50 وليس أكثر؟
  //   لتوفير مساحة التخزين على الجهاز.
  //   كل جلسة قد تحتوي على رسائل طويلة وبيانات كثيرة.
  static const int _maxSessions = 50;

  // ============================================================
  // BLOCK 1: _getBox() — فتح Hive Box للمحادثات
  //
  // 🔍 Hive.isBoxOpen(boxName):
  //   يتحقق: هل الـ Box مفتوح بالفعل في الذاكرة؟
  //   إذا نعم → نُرجعه مباشرة (سريع)
  //   إذا لا  → نفتحه من القرص (أبطأ قليلاً)
  //   هذا يمنع خطأ "Box already open".
  //
  // 🔍 لماذا async؟
  //   Hive.openBox() تقرأ من القرص وتستغرق وقتاً.
  //   نستخدم await لانتظارها.
  // ============================================================
  static Future<Box> _getBox() async {
    if (Hive.isBoxOpen(boxName)) {
      return Hive.box(boxName); // مفتوح بالفعل → استخدامه مباشرة
    }
    return await Hive.openBox(boxName); // فتحه من القرص
  }

  // ============================================================
  // BLOCK 2: Read Operations — عمليات القراءة
  // ============================================================

  // ============================================================
  // getAllSessions() — جلب كل الجلسات مُرتَّبة
  //
  // 🔍 خوارزمية الترتيب:
  //   sessions.sort((a, b) { ... })
  //   sort() تُرتِّب القائمة في المكان (in-place).
  //   القانون: كل زوج (a, b) يُقارَن:
  //   - إذا a مثبتة وb غير مثبتة → a تأتي أولاً (return -1)
  //   - إذا a غير مثبتة وb مثبتة → b تأتي أولاً (return 1)
  //   - كلاهما نفس الحالة → نُقارِن بتاريخ التحديث
  //     b.updatedAt.compareTo(a.updatedAt) → الأحدث أولاً
  //
  // 🔍 لماذا نُجرِّب كل عنصر بـ try/catch؟
  //   قد توجد بيانات تالفة أو قديمة في Hive لا تتوافق مع
  //   الـ Schema الحالي (مثلاً: أضفنا حقلاً جديداً وبيانات قديمة بدونه).
  //   try/catch على كل عنصر يمنع تعطُّل التطبيق بسبب عنصر واحد تالف.
  // ============================================================
  static Future<List<ChatSession>> getAllSessions() async {
    try {
      final box = await _getBox();
      final List<ChatSession> sessions = [];

      // قراءة كل القيم من Hive Box
      for (var key in box.keys) {
        final val = box.get(key);
        if (val != null && val is Map) {
          try {
            sessions.add(ChatSession.fromMap(val)); // تحويل Map → ChatSession
          } catch (_) {
            // تجاوز العناصر التالفة (Backward Compatibility)
          }
        }
      }

      // ترتيب: المثبتة أولاً ← ثم الأحدث تعديلاً
      sessions.sort((a, b) {
        if (a.isPinned && !b.isPinned) return -1; // a المثبتة تأتي أولاً
        if (!a.isPinned && b.isPinned) return 1;  // b المثبتة تأتي أولاً
        return b.updatedAt.compareTo(a.updatedAt); // الأحدث أولاً
      });

      return sessions;
    } catch (_) {
      return []; // في حالة خطأ عام، أرجع قائمة فارغة
    }
  }

  /// جلب المحادثات المثبتة فقط (تُستخدم في ChatHistoryScreen لقسم مستقل)
  static Future<List<ChatSession>> getPinnedSessions() async {
    final all = await getAllSessions();
    // where() → تُصفِّي القائمة بالشرط (s.isPinned)
    return all.where((s) => s.isPinned).toList();
  }

  /// جلب جلسة واحدة بواسطة الـ ID (لاستئناف محادثة سابقة)
  static Future<ChatSession?> getSessionById(String sessionId) async {
    try {
      final box = await _getBox();
      final val = box.get(sessionId); // البحث بالمفتاح مباشراً (O(1) سريع جداً)
      if (val != null && val is Map) {
        return ChatSession.fromMap(val);
      }
      return null; // الجلسة غير موجودة
    } catch (_) {
      return null;
    }
  }

  // ============================================================
  // searchSessions() — البحث في الجلسات
  //
  // 🔍 البحث يشمل ثلاثة حقول:
  //   1. session.title → عنوان الجلسة
  //   2. session.lastMessagePreview → معاينة آخر رسالة
  //   3. session.tags → الوسوم (any() → أي وسم يحتوي الكلمة)
  //
  // 🔍 .toLowerCase():
  //   البحث يتجاهل حالة الأحرف (غير حساس للحجم).
  //   'الماء' يجد 'الماء' و'الماء' في أي تنسيق.
  //   (مفيد أكثر للإنجليزية حيث الفرق بين Capital وSmall)
  // ============================================================
  static Future<List<ChatSession>> searchSessions(String query) async {
    if (query.trim().isEmpty) return getAllSessions(); // بحث فارغ → أرجع الكل

    final all = await getAllSessions();
    final lowerQuery = query.trim().toLowerCase(); // تحويل للأحرف الصغيرة

    return all.where((session) {
      // بحث في العنوان
      if (session.title.toLowerCase().contains(lowerQuery)) return true;
      // بحث في معاينة آخر رسالة
      if (session.lastMessagePreview.toLowerCase().contains(lowerQuery)) return true;
      // بحث في الوسوم — any() تُرجع true إذا أي وسم يحقق الشرط
      if (session.tags.any((t) => t.toLowerCase().contains(lowerQuery))) return true;
      return false;
    }).toList();
  }

  /// الحصول على عدد الجلسات الإجمالي
  static Future<int> getSessionCount() async {
    try {
      final box = await _getBox();
      return box.length; // box.length = عدد الـ keys في الـ Box
    } catch (_) {
      return 0;
    }
  }

  // ============================================================
  // BLOCK 3: Write Operations — عمليات الكتابة
  // ============================================================

  // ============================================================
  // saveSession() — حفظ أو تحديث جلسة
  //
  // 🔍 box.put(session.id, session.toMap()):
  //   إذا session.id موجود كمفتاح → تحديث القيمة
  //   إذا session.id جديد → إضافة مدخل جديد
  //
  // 🔍 _enforceSessionLimit():
  //   بعد كل حفظ، تحقق: هل تجاوزنا 50 جلسة؟
  //   إذا نعم → احذف الأقدم غير المثبتة تلقائياً.
  // ============================================================
  static Future<void> saveSession(ChatSession session) async {
    try {
      final box = await _getBox();
      await box.put(session.id, session.toMap()); // حفظ بـ ID الجلسة كمفتاح

      // تطبيق الحد الأقصى (50 جلسة) — يحذف الأقدم إذا تجاوزنا
      await _enforceSessionLimit(box);
    } catch (_) {
      // تجاهل خطأ الحفظ هادئاً (لا نوقف التطبيق)
    }
  }

  // ============================================================
  // togglePin() — تبديل تثبيت جلسة
  //
  // 🔍 الخطوات:
  //   1. جلب الجلسة بـ ID
  //   2. قلب isPinned (true→false أو false→true)
  //   3. حفظ الجلسة المحدَّثة
  //
  // 🔍 session.togglePin():
  //   الدالة المعرَّفة في ChatSession model.
  //   تُغيِّر isPinned = !isPinned.
  // ============================================================
  static Future<void> togglePin(String sessionId) async {
    try {
      final session = await getSessionById(sessionId);
      if (session != null) {
        session.togglePin(); // قلب حالة التثبيت
        await saveSession(session); // حفظ التحديث
      }
    } catch (_) {}
  }

  // ============================================================
  // BLOCK 4: Delete Operations — عمليات الحذف
  // ============================================================

  /// حذف محادثة واحدة بـ ID
  static Future<void> deleteSession(String sessionId) async {
    try {
      final box = await _getBox();
      await box.delete(sessionId); // حذف المدخل بالمفتاح
    } catch (_) {}
  }

  // ============================================================
  // deleteSessions() — حذف محادثات متعددة دفعة واحدة
  //
  // 🔍 box.deleteAll(sessionIds):
  //   أكفأ من الحذف واحدة واحدة في حلقة.
  //   Hive تُجري عملية حذف واحدة في القاعدة.
  // ============================================================
  static Future<void> deleteSessions(List<String> sessionIds) async {
    try {
      final box = await _getBox();
      await box.deleteAll(sessionIds); // حذف متعدد في عملية واحدة
    } catch (_) {}
  }

  // ============================================================
  // clearAllSessions() — مسح جميع المحادثات
  //
  // 🔍 keepPinned: true → احتفظ بالمثبتة فقط
  //   يُستخدم عند زر "مسح السجل" في الإعدادات.
  //   المستخدم قد يريد الاحتفاظ بمحادثاته المثبتة المهمة.
  //
  // 🔍 box.clear():
  //   مسح كل الـ Box (أسرع من حذف عنصر عنصر).
  //
  // 🔍 box.deleteAll(toDelete):
  //   حذف انتقائي للمحادثات غير المثبتة فقط.
  // ============================================================
  static Future<void> clearAllSessions({bool keepPinned = false}) async {
    try {
      final box = await _getBox();

      if (!keepPinned) {
        await box.clear(); // مسح الكل بدون تمييز
        return;
      }

      // حذف غير المثبتة فقط
      final sessions = await getAllSessions();
      final toDelete = sessions
          .where((s) => !s.isPinned)   // الجلسات غير المثبتة
          .map((s) => s.id)            // استخراج IDs فقط
          .toList();
      await box.deleteAll(toDelete);   // حذفها دفعة واحدة
    } catch (_) {}
  }

  // ============================================================
  // BLOCK 5: Export Operations — تصدير المحادثات
  //
  // exportSessionAsText() — تحويل جلسة لنص منسَّق للمشاركة
  //
  // 🔍 StringBuffer:
  //   أداء أفضل من String += عند بناء نصوص طويلة.
  //   String العادية تُنشئ كائن جديد في كل += (بطيء).
  //   StringBuffer يُضيف للنفس الـ Buffer (سريع).
  //
  // 🔍 buffer.writeln():
  //   يُضيف السطر +줄 فاصل سطر (newline).
  //
  // 🔍 buffer.toString():
  //   يُحوِّل الـ Buffer لـ String عند الانتهاء.
  // ============================================================
  static String exportSessionAsText(ChatSession session) {
    final buffer = StringBuffer(); // بناء النص تدريجياً

    // ترويسة الجلسة
    buffer.writeln('═══════════════════════════════');
    buffer.writeln('📋 محادثة: ${session.title}');
    buffer.writeln('🗓️  التاريخ: ${_formatDate(session.createdAt)}');
    buffer.writeln('💬 عدد الرسائل: ${session.messageCount}');
    if (session.tags.isNotEmpty) {
      // join(' • ') → يجمع القائمة بفاصل (•)
      buffer.writeln('🏷️  الوسوم: ${session.tags.join(' • ')}');
    }
    buffer.writeln('═══════════════════════════════');
    buffer.writeln();

    // محتوى الرسائل
    for (final msg in session.messages) {
      final role = msg['role'] == 'user' ? '👤 أنت' : '🤖 المستشار الطبي';
      final text = msg['text']?.toString() ?? '';
      if (text.isEmpty) continue; // تجاوز الرسائل الفارغة

      buffer.writeln('$role:');
      buffer.writeln(text);
      buffer.writeln(); // سطر فارغ بين الرسائل
    }

    buffer.writeln('═══════════════════════════════');
    buffer.writeln('تم التصدير من تطبيق دوائي');

    return buffer.toString(); // تحويل StringBuffer لـ String
  }

  // ============================================================
  // BLOCK 6: Private Helpers — دوال مساعدة داخلية
  // ============================================================

  // ============================================================
  // _enforceSessionLimit() — تطبيق الحد الأقصى (50 جلسة)
  //
  // 🔍 المنطق:
  //   1. إذا عدد الجلسات ≤ 50 → لا شيء نفعله
  //   2. جلب الجلسات غير المثبتة فقط (المثبتة لا تُحذف)
  //   3. ترتيبها من الأقدم للأحدث
  //   4. حساب العدد الزائد: excess = box.length - 50
  //   5. أخذ أول (excess) عناصر (الأقدم) وحذفها
  //
  // 🔍 .take(excess):
  //   يأخذ أول (excess) عناصر من القائمة.
  //   مثال: take(3) من [a, b, c, d, e] = [a, b, c]
  // ============================================================
  static Future<void> _enforceSessionLimit(Box box) async {
    if (box.length <= _maxSessions) return; // لم نتجاوز الحد → لا شيء

    final sessions = await getAllSessions();
    final unpinned = sessions.where((s) => !s.isPinned).toList(); // غير المثبتة

    // ترتيب من الأقدم للأحدث (لحذف الأقدم أولاً)
    unpinned.sort((a, b) => a.updatedAt.compareTo(b.updatedAt));

    final excess = box.length - _maxSessions; // عدد الجلسات الزائدة
    if (excess <= 0 || unpinned.isEmpty) return;

    // أخذ الجلسات الأقدم وحذفها
    final toDelete = unpinned
        .take(excess)       // الأقدم بعدد الزيادة
        .map((s) => s.id)   // استخراج IDs
        .toList();

    await box.deleteAll(toDelete); // حذفها دفعة واحدة
  }

  // ============================================================
  // _formatDate() — تنسيق التاريخ للتصدير
  //
  // 🔍 padLeft(2, '0'):
  //   يُضيف أصفار في اليسار للوصول للطول المطلوب.
  //   مثال: '5'.padLeft(2, '0') = '05'
  //   يجعل التاريخ: '05/01/2024 09:30' بدلاً من '5/1/2024 9:30'
  // ============================================================
  static String _formatDate(DateTime dt) {
    return '${dt.day.toString().padLeft(2, '0')}/'  // dd
        '${dt.month.toString().padLeft(2, '0')}/'    // MM
        '${dt.year} '                                // yyyy
        '${dt.hour.toString().padLeft(2, '0')}:'     // HH
        '${dt.minute.toString().padLeft(2, '0')}';   // mm
  }
}
