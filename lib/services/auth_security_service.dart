// ============================================================
// الملف: services/auth_security_service.dart
// الوظيفة: حماية عملية تسجيل الدخول من الهجمات
// المكانة: Service Layer — طبقة الأمان
//
// 🎯 ما الذي يفعله هذا الملف؟
//   يُضيف طبقات حماية متعددة لعملية تسجيل الدخول:
//   1. Rate Limiting → منع الضغط المتكرر السريع (محاولة كل ثانيتين)
//   2. Progressive Lockout → قفل تصاعدي بعد 5 محاولات فاشلة
//   3. Rate Limiting لاستعادة كلمة المرور → 3 طلبات كل 15 دقيقة
//   4. Audit Logging → تسجيل كل محاولات الدخول في Firestore
//
// 🔍 لماذا نحتاج هذا رغم أن Firebase له حماية؟
//   Firebase Auth لها حماية backend لكن:
//   - قد يُجهِّد الطلبات الكثيرة الحصة المجانية
//   - الحماية على الـ Client-Side تُوقف الطلبات قبل إرسالها
//   - تُقدِّم تجربة مستخدم أفضل (رسائل خطأ واضحة)
//
// 🔍 ما هي Audit Logs؟
//   سجل أمني في Firestore يحفظ كل محاولات الدخول.
//   يُمكِّن المسؤول من رؤية من يحاول الاختراق.
// ============================================================

import 'package:hive/hive.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthSecurityService {
  // ============================================================
  // BLOCK 1: ثوابت الأمان
  //
  // 🔍 لماذا نضعها كـ static const؟
  //   لتغييرها من مكان واحد في المستقبل.
  //   مثلاً: رفع _maxResetAttempts من 3 إلى 5.
  // ============================================================
  static const String _boxName = 'auth_security'; // اسم Hive Box الأمني
  static const String _attemptsKey = 'failed_attempts';   // مفتاح عدد المحاولات الفاشلة
  static const String _lockoutTimeKey = 'lockout_until';  // مفتاح وقت انتهاء القفل
  static const String _lastAttemptKey = 'last_attempt_time'; // مفتاح آخر محاولة

  // ثوابت Rate Limiting لاستعادة كلمة المرور
  static const String _resetAttemptsKey = 'reset_attempts';       // عدد طلبات الاستعادة
  static const String _resetWindowStartKey = 'reset_window_start'; // بداية النافذة الزمنية
  static const int _maxResetAttempts = 3;      // حد أقصى 3 طلبات
  static const int _resetWindowMinutes = 15;   // كل 15 دقيقة

  // ============================================================
  // BLOCK 2: Singleton Pattern (نفس نمط LocalDbService)
  // ============================================================
  static final AuthSecurityService _instance = AuthSecurityService._internal();
  factory AuthSecurityService() => _instance;
  AuthSecurityService._internal();

  // ============================================================
  // _getBox() — فتح Hive Box الأمني
  //
  // 🔍 لماذا هو async وليس مثل LocalDbService المباشر؟
  //   'auth_security' box لم يُفتح في main.dart.
  //   نفتحه هنا عند الحاجة بـ Hive.openBox().
  //   يُرجع Box موجوداً إذا كان مفتوحاً، أو يفتح جديداً.
  // ============================================================
  Future<Box> _getBox() async {
    return await Hive.openBox(_boxName); // فتح Box الأمني (أو استخدام الموجود)
  }

  // ============================================================
  // BLOCK 3: checkLockoutStatus() — التحقق من حالة القفل
  //
  // 🔍 المنطق:
  //   - نجلب وقت انتهاء القفل من Hive (بالـ milliseconds)
  //   - نقارنه بالوقت الحالي
  //   - إذا وقت انتهاء القفل > الوقت الحالي → المستخدم مقفول
  //   - نحسب الوقت المتبقي بالدقائق والثواني
  //
  // 🔍 millisecondsSinceEpoch:
  //   عدد الميلي ثانية منذ 1 يناير 1970.
  //   طريقة مقارنة التواريخ كأرقام (أسرع من مقارنة DateTime).
  //   lockoutUntilMillis > now → القفل لم ينتهِ بعد.
  //
  // 🔍 Duration(milliseconds: remainingMillis):
  //   يُحوِّل الميلي ثانية لـ Duration للحصول على:
  //   .inMinutes → الدقائق الكاملة
  //   .inSeconds % 60 → الثواني المتبقية بعد الدقائق
  // ============================================================
  Future<Map<String, dynamic>> checkLockoutStatus() async {
    final box = await _getBox();
    final lockoutUntilMillis = box.get(_lockoutTimeKey, defaultValue: 0) as int;
    final now = DateTime.now().millisecondsSinceEpoch;

    if (lockoutUntilMillis > now) {
      // لا يزال مقفولاً — نحسب الوقت المتبقي
      final remainingMillis = lockoutUntilMillis - now;
      final remainingDuration = Duration(milliseconds: remainingMillis);
      return {
        'isLocked': true,
        'remainingMinutes': remainingDuration.inMinutes,
        'remainingSeconds': remainingDuration.inSeconds % 60, // ثواني ضمن الدقيقة الحالية
        'failedAttempts': box.get(_attemptsKey, defaultValue: 0) as int,
      };
    }

    // القفل انتهى أو لم يُطبَّق أصلاً
    return {
      'isLocked': false,
      'remainingMinutes': 0,
      'remainingSeconds': 0,
      'failedAttempts': box.get(_attemptsKey, defaultValue: 0) as int,
    };
  }

  // ============================================================
  // BLOCK 4: isRateLimited() — منع الضغط السريع المتكرر
  //
  // 🔍 المنطق:
  //   نحفظ وقت آخر محاولة.
  //   إذا الفرق بين الآن وآخر محاولة < 2000 ms (ثانيتان)
  //   → المستخدم يضغط بسرعة → rate limited → true
  //   
  //   هذا يمنع Brute Force Attack بالضغط المتكرر المتسارع.
  //   أيضاً يمنع تشغيل البوت (automated scripts).
  // ============================================================
  Future<bool> isRateLimited() async {
    final box = await _getBox();
    final lastAttempt = box.get(_lastAttemptKey, defaultValue: 0) as int;
    final now = DateTime.now().millisecondsSinceEpoch;

    if (now - lastAttempt < 2000) {
      return true; // أقل من ثانيتين بين المحاولات → rate limited
    }
    
    await box.put(_lastAttemptKey, now); // تحديث وقت آخر محاولة
    return false;
  }

  // ============================================================
  // BLOCK 5: registerFailedAttempt() — تسجيل محاولة فاشلة
  //
  // 🔍 Progressive Lockout (قفل تصاعدي):
  //   5 محاولات → قفل 15 دقيقة
  //   6 محاولات → قفل 30 دقيقة
  //   7 محاولات → قفل ساعة كاملة
  //   8+ محاولات → قفل 24 ساعة (يوم كامل!)
  //
  //   هذا يجعل Brute Force غير عملي تماماً.
  //   المهاجم يحتاج أيام لتجربة كلمات مرور كثيرة.
  //
  // 🔍 Audit Log في Firestore:
  //   نُسجِّل كل محاولة فاشلة في 'login_audit_logs'.
  //   البيانات: email، وقت، حالة، عدد المحاولات.
  //   يُمكِّن المسؤول من رصد هجمات معينة.
  // ============================================================
  Future<int> registerFailedAttempt(String email) async {
    final box = await _getBox();
    int attempts = (box.get(_attemptsKey, defaultValue: 0) as int) + 1;
    await box.put(_attemptsKey, attempts); // تحديث عداد المحاولات

    if (attempts >= 5) {
      // تطبيق قفل تصاعدي بناءً على عدد المحاولات
      int lockoutDurationMinutes = 15;       // القفل الأساسي
      if (attempts == 6) lockoutDurationMinutes = 30;  // مضاعفة
      if (attempts == 7) lockoutDurationMinutes = 60;  // مضاعفة ثانية
      if (attempts >= 8) lockoutDurationMinutes = 1440; // يوم كامل!

      // حساب وقت انتهاء القفل وحفظه في Hive
      final lockoutUntil = DateTime.now()
          .add(Duration(minutes: lockoutDurationMinutes))
          .millisecondsSinceEpoch;
      await box.put(_lockoutTimeKey, lockoutUntil);
    }

    // تسجيل المحاولة الفاشلة في Firestore (Audit Log)
    try {
      await FirebaseFirestore.instance.collection('login_audit_logs').add({
        'email': email.trim().toLowerCase(), // البريد بحروف صغيرة للتوحيد
        'timestamp': FieldValue.serverTimestamp(),
        'status': 'failed',
        'attemptCount': attempts,
        'platform': 'flutter_client',
      });
    } catch (e) {
      print('Error saving audit log: $e'); // لا نوقف العملية لو فشل الـ log
    }

    return attempts; // نُرجع عدد المحاولات (لعرضها في LoginScreen)
  }

  // ============================================================
  // BLOCK 6: resetAttempts() — تصفير المحاولات عند الدخول الناجح
  //
  // 🔍 لماذا نُصفِّر عند النجاح؟
  //   حتى لو كانت عنده 4 محاولات فاشلة ثم نجح في الـ5،
  //   نُعيِّد الكاونتر من الصفر.
  //   لأن المستخدم الحقيقي قد يُخطئ كلمة المرور عدة مرات.
  // ============================================================
  Future<void> resetAttempts(String email) async {
    final box = await _getBox();
    await box.put(_attemptsKey, 0);    // تصفير عداد المحاولات
    await box.put(_lockoutTimeKey, 0); // إزالة أي قفل معلَّق

    // تسجيل الدخول الناجح في Audit Log
    try {
      await FirebaseFirestore.instance.collection('login_audit_logs').add({
        'email': email.trim().toLowerCase(),
        'timestamp': FieldValue.serverTimestamp(),
        'status': 'success', // دخول ناجح
        'platform': 'flutter_client',
      });
    } catch (e) {
      print('Error saving success audit log: $e');
    }
  }

  // حساب عدد المحاولات المتبقية قبل القفل
  // clamp(0, 5) → لا يمكن أن تكون سالبة أو أكثر من 5
  Future<int> getRemainingAttempts() async {
    final box = await _getBox();
    final attempts = box.get(_attemptsKey, defaultValue: 0) as int;
    return (5 - attempts).clamp(0, 5);
  }

  // ============================================================
  // BLOCK 7: Rate Limiting لاستعادة كلمة المرور
  //
  // 🎯 لماذا نحتاج Rate Limiting مختلف لاستعادة كلمة المرور؟
  //   لو أرسل شخص 100 طلب استعادة لإيميل شخص آخر:
  //   - سيُزعِج صاحب الإيميل
  //   - قد يُعطِّل حساب الـ Firebase SMTP
  //   - قد يُستغَل في هجمات Email Bombing
  //
  // 🔍 نظام النافذة الزمنية (Time Window):
  //   نُتيح 3 طلبات كل 15 دقيقة.
  //   بعد 15 دقيقة، تُعاد النافذة (Window) من الصفر.
  //
  //   مثال:
  //   9:00 → طلب 1 (متبقي: 2)
  //   9:05 → طلب 2 (متبقي: 1)
  //   9:10 → طلب 3 (متبقي: 0)
  //   9:12 → محاولة 4 → مرفوض! (الانتظار حتى 9:15)
  //   9:15 → نافذة جديدة → طلب 1 من الثلاثة
  // ============================================================

  /// التحقق مما إذا كان المستخدم قد تجاوز الحد المسموح لطلبات استعادة كلمة المرور.
  /// يُرجع Map يحتوي على:
  /// - `isLimited`: هل تجاوز الحد
  /// - `remainingAttempts`: عدد المحاولات المتبقية
  /// - `remainingMinutes`: الدقائق المتبقية حتى إعادة تعيين النافذة
  /// - `remainingSeconds`: الثواني المتبقية
  Future<Map<String, dynamic>> checkResetRateLimit() async {
    final box = await _getBox();
    final now = DateTime.now().millisecondsSinceEpoch;
    final windowStart = box.get(_resetWindowStartKey, defaultValue: 0) as int;
    final resetAttempts = box.get(_resetAttemptsKey, defaultValue: 0) as int;

    // حساب نهاية النافذة الزمنية الحالية
    final windowEnd = windowStart + (_resetWindowMinutes * 60 * 1000); // 15 دقيقة بالـ ms

    // إذا تجاوز الوقت الحالي نهاية النافذة → نافذة جديدة (مسموح)
    if (now > windowEnd) {
      return {
        'isLimited': false,
        'remainingAttempts': _maxResetAttempts,
        'remainingMinutes': 0,
        'remainingSeconds': 0,
      };
    }

    // النافذة نشطة — هل تجاوز الحد الأقصى؟
    if (resetAttempts >= _maxResetAttempts) {
      final remainingMillis = windowEnd - now;
      final remainingDuration = Duration(milliseconds: remainingMillis);
      return {
        'isLimited': true, // نعم، محدود
        'remainingAttempts': 0,
        'remainingMinutes': remainingDuration.inMinutes,
        'remainingSeconds': remainingDuration.inSeconds % 60,
      };
    }

    // النافذة نشطة لكن لم يتجاوز الحد بعد
    return {
      'isLimited': false,
      'remainingAttempts': _maxResetAttempts - resetAttempts, // المتبقي
      'remainingMinutes': 0,
      'remainingSeconds': 0,
    };
  }

  /// تسجيل محاولة استعادة كلمة المرور.
  /// يُرجع عدد المحاولات المتبقية بعد التسجيل، أو -1 إذا تم تجاوز الحد.
  Future<int> registerResetAttempt() async {
    final box = await _getBox();
    final now = DateTime.now().millisecondsSinceEpoch;
    final windowStart = box.get(_resetWindowStartKey, defaultValue: 0) as int;
    final windowEnd = windowStart + (_resetWindowMinutes * 60 * 1000);

    int resetAttempts;

    // إذا انتهت النافذة، نبدأ نافذة جديدة من الصفر
    if (now > windowEnd) {
      resetAttempts = 1;                          // المحاولة الأولى في النافذة الجديدة
      await box.put(_resetWindowStartKey, now);   // تسجيل بداية النافذة الجديدة
      await box.put(_resetAttemptsKey, 1);        // بداية من 1
    } else {
      resetAttempts = (box.get(_resetAttemptsKey, defaultValue: 0) as int) + 1;
      await box.put(_resetAttemptsKey, resetAttempts); // زيادة العداد
    }

    final remaining = _maxResetAttempts - resetAttempts;
    return remaining >= 0 ? remaining : -1; // -1 = تجاوز الحد
  }
}
