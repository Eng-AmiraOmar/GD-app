import 'package:hive/hive.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthSecurityService {
  static const String _boxName = 'auth_security';
  static const String _attemptsKey = 'failed_attempts';
  static const String _lockoutTimeKey = 'lockout_until';
  static const String _lastAttemptKey = 'last_attempt_time';
  // مفاتيح Rate Limiting لاستعادة كلمة المرور
  static const String _resetAttemptsKey = 'reset_attempts';
  static const String _resetWindowStartKey = 'reset_window_start';
  static const int _maxResetAttempts = 3;
  static const int _resetWindowMinutes = 15;
  
  static final AuthSecurityService _instance = AuthSecurityService._internal();
  factory AuthSecurityService() => _instance;
  AuthSecurityService._internal();

  Future<Box> _getBox() async {
    return await Hive.openBox(_boxName);
  }

  // التحقق من حالة القفل الحالية والوقت المتبقي بالدقائق والثواني
  Future<Map<String, dynamic>> checkLockoutStatus() async {
    final box = await _getBox();
    final lockoutUntilMillis = box.get(_lockoutTimeKey, defaultValue: 0) as int;
    final now = DateTime.now().millisecondsSinceEpoch;

    if (lockoutUntilMillis > now) {
      final remainingMillis = lockoutUntilMillis - now;
      final remainingDuration = Duration(milliseconds: remainingMillis);
      return {
        'isLocked': true,
        'remainingMinutes': remainingDuration.inMinutes,
        'remainingSeconds': remainingDuration.inSeconds % 60,
        'failedAttempts': box.get(_attemptsKey, defaultValue: 0) as int,
      };
    }

    // إذا انتهت مدة القفل، لا نقوم بتصفير المحاولات تلقائياً حتى يقوم بمحاولة صحيحة، أو يمكن تصفيرها جزئياً.
    return {
      'isLocked': false,
      'remainingMinutes': 0,
      'remainingSeconds': 0,
      'failedAttempts': box.get(_attemptsKey, defaultValue: 0) as int,
    };
  }

  // التحقق من الـ Rate Limiting (منع كثرة الضغط على زر تسجيل الدخول - كحد أقصى محاولة كل ثانيتين)
  Future<bool> isRateLimited() async {
    final box = await _getBox();
    final lastAttempt = box.get(_lastAttemptKey, defaultValue: 0) as int;
    final now = DateTime.now().millisecondsSinceEpoch;

    if (now - lastAttempt < 2000) {
      return true; // نعم، معدل الطلبات سريع جداً
    }
    
    await box.put(_lastAttemptKey, now);
    return false;
  }

  // تسجيل محاولة دخول فاشلة وتطبيق القفل التصاعدي
  Future<int> registerFailedAttempt(String email) async {
    final box = await _getBox();
    int attempts = (box.get(_attemptsKey, defaultValue: 0) as int) + 1;
    await box.put(_attemptsKey, attempts);

    if (attempts >= 5) {
      // قفل تصاعدي (Progressive Lockout)
      int lockoutDurationMinutes = 15; // القفل الأول 15 دقيقة
      if (attempts == 6) lockoutDurationMinutes = 30; // القفل الثاني 30 دقيقة
      if (attempts == 7) lockoutDurationMinutes = 60; // القفل الثالث ساعة
      if (attempts >= 8) lockoutDurationMinutes = 1440; // القفل الرابع 24 ساعة (يوم كامل)

      final lockoutUntil = DateTime.now()
          .add(Duration(minutes: lockoutDurationMinutes))
          .millisecondsSinceEpoch;
      await box.put(_lockoutTimeKey, lockoutUntil);
    }

    // تسجيل محاولة الاختراق في Firestore لأغراض المراجعة والأمان
    try {
      await FirebaseFirestore.instance.collection('login_audit_logs').add({
        'email': email.trim().toLowerCase(),
        'timestamp': FieldValue.serverTimestamp(),
        'status': 'failed',
        'attemptCount': attempts,
        'platform': 'flutter_client',
      });
    } catch (e) {
      print('Error saving audit log: $e');
    }

    return attempts;
  }

  // تصفير المحاولات الفاشلة عند تسجيل الدخول بنجاح
  Future<void> resetAttempts(String email) async {
    final box = await _getBox();
    await box.put(_attemptsKey, 0);
    await box.put(_lockoutTimeKey, 0);

    // تسجيل الدخول الناجح في Firestore لتوثيق الأمان
    try {
      await FirebaseFirestore.instance.collection('login_audit_logs').add({
        'email': email.trim().toLowerCase(),
        'timestamp': FieldValue.serverTimestamp(),
        'status': 'success',
        'platform': 'flutter_client',
      });
    } catch (e) {
      print('Error saving success audit log: $e');
    }
  }

  // الحصول على عدد المحاولات المتبقية قبل القفل
  Future<int> getRemainingAttempts() async {
    final box = await _getBox();
    final attempts = box.get(_attemptsKey, defaultValue: 0) as int;
    return (5 - attempts).clamp(0, 5);
  }

  // ====================================================================
  //  🔒 Rate Limiting لاستعادة كلمة المرور (3 طلبات كحد أقصى كل 15 دقيقة)
  // ====================================================================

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

    final windowEnd = windowStart + (_resetWindowMinutes * 60 * 1000);

    // إذا انتهت النافذة الزمنية، نبدأ نافذة جديدة
    if (now > windowEnd) {
      return {
        'isLimited': false,
        'remainingAttempts': _maxResetAttempts,
        'remainingMinutes': 0,
        'remainingSeconds': 0,
      };
    }

    // النافذة لا تزال نشطة — تحقق من عدد المحاولات
    if (resetAttempts >= _maxResetAttempts) {
      final remainingMillis = windowEnd - now;
      final remainingDuration = Duration(milliseconds: remainingMillis);
      return {
        'isLimited': true,
        'remainingAttempts': 0,
        'remainingMinutes': remainingDuration.inMinutes,
        'remainingSeconds': remainingDuration.inSeconds % 60,
      };
    }

    return {
      'isLimited': false,
      'remainingAttempts': _maxResetAttempts - resetAttempts,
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

    // إذا انتهت النافذة، نبدأ نافذة جديدة
    if (now > windowEnd) {
      resetAttempts = 1;
      await box.put(_resetWindowStartKey, now);
      await box.put(_resetAttemptsKey, 1);
    } else {
      resetAttempts = (box.get(_resetAttemptsKey, defaultValue: 0) as int) + 1;
      await box.put(_resetAttemptsKey, resetAttempts);
    }

    final remaining = _maxResetAttempts - resetAttempts;
    return remaining >= 0 ? remaining : -1;
  }
}
