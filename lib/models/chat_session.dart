// ============================================================
// الملف: models/chat_session.dart
// الوظيفة: تعريف هيكل بيانات جلسة محادثة واحدة مع الذكاء الاصطناعي
// المكانة: Model Layer — الأكثر تعقيداً بين جميع Models
//
// 🎯 لماذا هذا الـ Model أكثر تعقيداً؟
//   لأنه يخزن تاريخ محادثة كامل مع:
//   - رسائل العرض في الشاشة (messages)
//   - سجل المحادثة الممرَّر للـ AI (conversationHistory)
//   - metadata: نوع الجلسة، تثبيت، وسوم، معاينة
//   - أدوات مساعدة: computed properties، update helpers
//
// 🔗 من يستخدم هذا الملف؟
//   - ChatHistoryService → يحفظ ويجلب ChatSessions من Hive
//   - ChatScreen → يعرض ويُدير جلسات المحادثة
// ============================================================

// ============================================================
// BLOCK 1: enum SessionType — تعريف أنواع الجلسات
//
// 🔍 ما هو enum؟
//   enum (Enumeration) هو نوع بيانات يحدد مجموعة ثابتة من القيم.
//   مثل: بدلاً من كتابة 'text' أو 'image' كـ String
//   (يمكن الخطأ بكتابة 'texto' بالخطأ)،
//   نستخدم SessionType.text التي يتحقق منها Dart وقت الترجمة.
//
// 🔍 لماذا نحتاج نوع الجلسة؟
//   لعرض أيقونة مختلفة في قائمة المحادثات لكل نوع:
//   📝 text, 📸 image, 📄 pdf, 🔀 mixed
// ============================================================
/// أنواع جلسات المحادثة
enum SessionType {
  text,      // محادثة نصية بحتة
  image,     // تحليل صورة طعام أو وثيقة
  pdf,       // تحليل مستند PDF
  mixed,     // مزيج من النصوص والصور
}

// ============================================================
// BLOCK 2: class ChatSession
// ============================================================

/// كلاس يمثل جلسة محادثة واحدة مع الذكاء الاصطناعي
class ChatSession {
  // معرّف فريد للجلسة — يُولَّد من وقت الإنشاء (millisecondsSinceEpoch)
  final String id;

  // عنوان الجلسة — ليس final لأنه يتغير تلقائياً من أول رسالة للمستخدم
  String title;

  // وقت إنشاء الجلسة — لا يتغير أبداً (final)
  final DateTime createdAt;

  // آخر وقت تحديث للجلسة — يتغير مع كل رسالة
  DateTime updatedAt;

  // ============================================================
  // 🔍 لماذا عندنا قائمتان للرسائل؟
  //
  // messages:
  //   قائمة الرسائل كما تظهر في الشاشة (UI).
  //   كل رسالة Map تحتوي على:
  //   { 'role': 'user' | 'ai', 'text': '...', 'imagePath': '...' }
  //   تحتوي على رسائل الترحيب وكل بيانات العرض.
  //
  // conversationHistory:
  //   السجل الذي يُرسَل لـ AI API لأنه يحتاج لفهم سياق المحادثة.
  //   تنسيق مختلف: { 'role': 'user' | 'model', 'text': '...' }
  //   لا تحتوي على رسائل الترحيب ولا بيانات UI.
  //
  // 🔍 لماذا List<Map<String, dynamic>> وليس List<Message>؟
  //   لأنه لا يوجد كلاس Message منفصل في هذا المشروع.
  //   Map<String, dynamic> تُخزَّن مباشرة في Hive.
  // ============================================================

  /// الرسائل المعروضة في واجهة المستخدم UI
  /// كل رسالة: { 'role': 'user'|'ai', 'text': '...', 'imagePath': '...' }
  List<Map<String, dynamic>> messages;

  /// السجل الممرر لـ API الذكاء الاصطناعي للحفاظ على سياق الحوار
  List<Map<String, String>> conversationHistory;

  /// نوع الجلسة (نصية / صورة / PDF / مختلطة)
  SessionType sessionType;

  /// معاينة آخر رسالة تُعرض في القائمة الجانبية
  String lastMessagePreview;

  /// هل تم تثبيت هذه المحادثة؟
  bool isPinned;

  /// وسوم تصنيفية للمحادثة (مثال: 'طب'، 'تغذية'، 'دواء')
  List<String> tags;

  // ============================================================
  // BLOCK 3: Constructor الرئيسي
  //
  // 🔍 لماذا بعض الخصائص لها قيم افتراضية؟
  //   sessionType = SessionType.text → أغلب المحادثات نصية
  //   lastMessagePreview = '' → تُملأ لاحقاً
  //   isPinned = false → الجلسة غير مثبتة بالافتراضي
  //   tags = const [] → قائمة فارغة ثابتة (const للكفاءة)
  // ============================================================
  ChatSession({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
    required this.messages,
    required this.conversationHistory,
    this.sessionType = SessionType.text,
    this.lastMessagePreview = '',
    this.isPinned = false,
    this.tags = const [],
  });

  // ============================================================
  // BLOCK 4: Computed Properties (خصائص محسوبة)
  //
  // 🔍 ما هو get (getter)؟
  //   getter هو "خاصية مُحسَبة" — تبدو كـ variable لكنها دالة.
  //   نكتب: session.messageCount (بدون أقواس)
  //   وهي تحسب القيمة في كل مرة تُستدعى فيها.
  //
  //   مثال:
  //   int get messageCount → تبدو كـ variable لكنها تحسب القيمة
  //   بدلاً من: getMessageCount() → يبدو كدالة
  // ============================================================

  /// عدد الرسائل الكلي في الجلسة (بدون رسالة الترحيب)
  int get messageCount {
    // نحسب فقط رسائل المستخدم (role == 'user') — لا رسائل AI
    final userMessages = messages.where((m) => m['role'] == 'user').length;
    return userMessages;
  }

  /// هل الجلسة فارغة (لا تحتوي على رسائل مستخدم)؟
  bool get isEmpty => messageCount == 0;

  /// مدة الجلسة الإجمالية (الفرق بين آخر تحديث وتاريخ الإنشاء)
  Duration get sessionDuration => updatedAt.difference(createdAt);

  // ============================================================
  // BLOCK 5: Factory Constructor لإنشاء جلسة جديدة فارغة
  //
  // 🔍 لماذا factory constructor ChatSession.createNew هنا؟
  //   لأن إنشاء جلسة جديدة يتطلب منطقاً معيناً:
  //   - توليد ID فريد (millisecondsSinceEpoch)
  //   - وضع رسالة الترحيب الأولى
  //   - ضبط القيم الافتراضية
  //   بدلاً من تكرار هذا المنطق في كل مكان في ChatScreen.
  //
  // 🔍 ما هو millisecondsSinceEpoch؟
  //   عدد الميلي ثانية منذ 1 يناير 1970.
  //   يُعطي رقماً فريداً في كل لحظة → يُستخدم كـ ID فريد.
  // ============================================================

  /// إنشاء جلسة محادثة جديدة فارغة
  factory ChatSession.createNew({required String welcomeMessage}) {
    final now = DateTime.now();
    return ChatSession(
      id: now.millisecondsSinceEpoch.toString(), // ID فريد بناءً على الوقت
      title: 'محادثة جديدة',
      createdAt: now,
      updatedAt: now,
      // الرسالة الأولى في المحادثة: رسالة الترحيب من AI
      messages: [
        {"role": "ai", "text": welcomeMessage}
      ],
      conversationHistory: [], // سجل API يبدأ فارغاً
      sessionType: SessionType.text,
      // معاينة: أول 60 حرفاً من رسالة الترحيب
      lastMessagePreview: welcomeMessage.length > 60
          ? '${welcomeMessage.substring(0, 60)}...'
          : welcomeMessage,
      isPinned: false,
      tags: [],
    );
  }

  // ============================================================
  // BLOCK 6: Serialization — toMap() و fromMap()
  //
  // 🔍 ما هو Serialization و Deserialization؟
  //   Serialization: تحويل Object (ChatSession) → Map لحفظه في Hive
  //   Deserialization: تحويل Map → Object (ChatSession) عند القراءة من Hive
  //
  // 🔍 sessionType.name → تحويل enum لـ String
  //   SessionType.text.name = 'text'
  //   SessionType.image.name = 'image'
  //   نحفظه كـ String في Hive لأن Hive لا يعرف enum مباشرة.
  // ============================================================

  /// تحويل كلاس ChatSession إلى Map لحفظه في Hive
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'createdAt': createdAt.toIso8601String(), // تحويل DateTime لـ String
      'updatedAt': updatedAt.toIso8601String(),
      'messages': messages,
      'conversationHistory': conversationHistory,
      'sessionType': sessionType.name, // تحويل enum لـ String ('text', 'image', etc.)
      'lastMessagePreview': lastMessagePreview,
      'isPinned': isPinned,
      'tags': tags,
    };
  }

  // ============================================================
  // BLOCK 7: factory ChatSession.fromMap() — من Hive
  //
  // 🔍 لماذا Map<dynamic, dynamic> وليس Map<String, dynamic>؟
  //   لأن Hive يُرجع أحياناً Map<dynamic, dynamic>.
  //   هذا يتطلب معالجة أكثر دقة في التحويل.
  //
  // 🔍 Backward Compatible — ما معناه؟
  //   المشروع أضاف خصائص جديدة (مثل tags, isPinned) بعد أن
  //   حفظت بعض الجلسات القديمة بدونها في Hive.
  //   الكود يتعامل مع الحالتين: جلسات قديمة (بدون tags) وجديدة (بها tags).
  // ============================================================

  /// إنشاء ChatSession من Map مسترجعة من Hive (Backward Compatible)
  factory ChatSession.fromMap(Map<dynamic, dynamic> map) {
    // --- تحليل الرسائل ---
    // نحوّل كل Map داخل القائمة من Map<dynamic, dynamic> إلى Map<String, dynamic>
    List<Map<String, dynamic>> parsedMessages = [];
    if (map['messages'] != null) {
      final rawMsgs = map['messages'] as List;
      parsedMessages = rawMsgs
          .map((m) => Map<String, dynamic>.from(m as Map))
          .toList();
    }

    // --- تحليل سجل المحادثة ---
    // نحوّل كل Map إلى Map<String, String> لأن AI API يتطلب String فقط
    List<Map<String, String>> parsedHistory = [];
    if (map['conversationHistory'] != null) {
      final rawHist = map['conversationHistory'] as List;
      parsedHistory = rawHist
          .map((h) => Map<String, String>.from(
              (h as Map).map((k, v) => MapEntry(k.toString(), v.toString()))))
          .toList();
    }

    // --- تحليل نوع الجلسة ---
    // البحث عن enum بالاسم (Backward Compatible: الجلسات القديمة = text)
    SessionType parsedType = SessionType.text;
    if (map['sessionType'] != null) {
      try {
        parsedType = SessionType.values
            .firstWhere((e) => e.name == map['sessionType'].toString(),
                orElse: () => SessionType.text); // إذا كان اسم غير معروف، افتراضي = text
      } catch (_) {
        parsedType = SessionType.text;
      }
    }

    // --- تحليل الـ Tags ---
    // الجلسات القديمة لم تكن بها tags → نُرجع قائمة فارغة
    List<String> parsedTags = [];
    if (map['tags'] != null) {
      try {
        parsedTags = (map['tags'] as List)
            .map((t) => t.toString())
            .toList();
      } catch (_) {
        parsedTags = [];
      }
    }

    // --- توليد معاينة آخر رسالة إذا لم تكن موجودة (للجلسات القديمة) ---
    String preview = map['lastMessagePreview']?.toString() ?? '';
    if (preview.isEmpty && parsedMessages.isNotEmpty) {
      final lastAi = parsedMessages
          .lastWhere((m) => m['role'] == 'ai', orElse: () => {});
      final lastText = lastAi['text']?.toString() ?? '';
      preview = lastText.length > 70
          ? '${lastText.substring(0, 70)}...'
          : lastText;
    }

    return ChatSession(
      id: map['id']?.toString() ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      title: map['title']?.toString() ?? 'محادثة بدون عنوان',
      // DateTime.tryParse → يحاول تحويل String لـ DateTime، يُرجع null إذا فشل
      createdAt: map['createdAt'] != null
          ? DateTime.tryParse(map['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
      updatedAt: map['updatedAt'] != null
          ? DateTime.tryParse(map['updatedAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
      messages: parsedMessages,
      conversationHistory: parsedHistory,
      sessionType: parsedType,
      lastMessagePreview: preview,
      isPinned: map['isPinned'] == true, // يتعامل مع null كـ false
      tags: parsedTags,
    );
  }

  // ============================================================
  // BLOCK 8: Update Helpers — دوال تساعد في تحديث الجلسة
  // ============================================================

  /// استخراج عنوان مناسب تلقائياً من أول رسالة للمستخدم
  void updateTitleFromFirstUserMessage(String userText) {
    if (userText.trim().isEmpty) return;
    // إزالة أسطر جديدة لعرض العنوان في سطر واحد
    String cleanText = userText.trim().replaceAll('\n', ' ');
    // تقليص العنوان لـ 40 حرفاً كحد أقصى
    if (cleanText.length > 40) {
      title = '${cleanText.substring(0, 40)}...';
    } else {
      title = cleanText;
    }
  }

  /// تحديث معاينة آخر رسالة (تُعرض في القائمة الجانبية)
  void updateLastMessagePreview(String text) {
    final clean = text.trim().replaceAll('\n', ' ');
    lastMessagePreview = clean.length > 70
        ? '${clean.substring(0, 70)}...'
        : clean;
  }

  /// تحديث نوع الجلسة بناءً على نوع المرفق الجديد
  /// منطق: مرة واحدة تصبح mixed، تبقى mixed للأبد
  void updateSessionType({bool hasImage = false, bool hasPdf = false}) {
    if (sessionType == SessionType.mixed) return; // إذا mixed بالفعل، لا تغيير

    if (hasImage && sessionType == SessionType.pdf) {
      sessionType = SessionType.mixed; // pdf + image = mixed
    } else if (hasPdf && sessionType == SessionType.image) {
      sessionType = SessionType.mixed; // image + pdf = mixed
    } else if (hasImage) {
      sessionType = SessionType.image;
    } else if (hasPdf) {
      sessionType = SessionType.pdf;
    }
    // إذا كانت نصية فقط، تبقى كـ text
  }

  /// إضافة وسم للجلسة إذا لم يكن موجوداً (تجنب التكرار)
  void addTag(String tag) {
    if (!tags.contains(tag)) {
      // إنشاء قائمة جديدة بدلاً من تعديل القديمة (Immutable Pattern)
      tags = [...tags, tag];
    }
  }

  /// إزالة وسم من الجلسة
  void removeTag(String tag) {
    // where() تُرجع قائمة من العناصر التي تحقق الشرط
    // هنا: كل العناصر إلا العنصر المحذوف
    tags = tags.where((t) => t != tag).toList();
  }

  /// تبديل حالة التثبيت (تثبيت ↔ إلغاء تثبيت)
  void togglePin() {
    isPinned = !isPinned;
  }

  // toString() → تُستخدم تلقائياً عند طباعة الكائن في print() أو debugging
  @override
  String toString() =>
      'ChatSession(id: $id, title: $title, messages: ${messages.length}, type: ${sessionType.name}, pinned: $isPinned)';
}
