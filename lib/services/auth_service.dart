import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'auth_security_service.dart';
import '../utils/input_validators.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final AuthSecurityService _securityService = AuthSecurityService();
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  // الحصول على المستخدم الحالي
  User? get currentUser => _auth.currentUser;

  // البث المباشر لحالة المصادقة
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // تسجيل الدخول بالبريد الإلكتروني مع تطبيق إجراءات الأمان
  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    // 1. تنظيف وتدقيق المدخلات (Sanitization)
    final sanitizedEmail = InputValidators.sanitize(email);
    final sanitizedPassword = password.trim(); // لا ننظف رموز الباسوورد من الحروف الخاصة بل نعمل trim فقط

    // 2. التحقق من الـ Rate Limiting السريع جداً (Anti-Automation)
    if (await _securityService.isRateLimited()) {
      throw FirebaseAuthException(
        code: 'too-many-requests',
        message: 'طلبات سريعة جداً. يرجى الانتظار ثانيتين بين المحاولات.',
      );
    }

    // 3. التحقق من حالة قفل الحساب (Lockout)
    final lockoutStatus = await _securityService.checkLockoutStatus();
    if (lockoutStatus['isLocked'] == true) {
      final remainingMin = lockoutStatus['remainingMinutes'] as int;
      final remainingSec = lockoutStatus['remainingSeconds'] as int;
      throw FirebaseAuthException(
        code: 'account-locked',
        message: 'الحساب مغلق مؤقتاً لكثرة المحاولات الفاشلة. يرجى الانتظار $remainingMin دقيقة و $remainingSec ثانية.',
      );
    }

    try {
      // 4. تنفيذ تسجيل الدخول عبر Firebase
      final userCredential = await _auth.signInWithEmailAndPassword(
        email: sanitizedEmail,
        password: sanitizedPassword,
      );

      // 5. تصفير محاولات تسجيل الدخول عند النجاح
      await _securityService.resetAttempts(sanitizedEmail);

      return userCredential;
    } on FirebaseAuthException catch (e) {
      // 6. تسجيل المحاولة الفاشلة وتطبيق الحظر إذا لزم الأمر
      if (e.code == 'wrong-password' || e.code == 'user-not-found' || e.code == 'invalid-credential') {
        await _securityService.registerFailedAttempt(sanitizedEmail);
      }
      rethrow;
    }
  }

  // إنشاء حساب جديد بالبريد الإلكتروني
  Future<UserCredential> signUpWithEmail({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    final sanitizedName = InputValidators.sanitize(name);
    final sanitizedEmail = InputValidators.sanitize(email);
    final sanitizedPhone = InputValidators.sanitize(phone);

    // إنشاء الحساب في Firebase Authentication
    final userCredential = await _auth.createUserWithEmailAndPassword(
      email: sanitizedEmail,
      password: password,
    );

    // تحديث الاسم المعروض في Firebase Auth
    await userCredential.user?.updateDisplayName(sanitizedName);

    // حفظ بيانات المستخدم الإضافية في Firestore
    await _db.collection('users').doc(userCredential.user!.uid).set({
      'displayName': sanitizedName,
      'email': sanitizedEmail,
      'phone': sanitizedPhone,
      'createdAt': FieldValue.serverTimestamp(),
      'role': 'user',
    });

    return userCredential;
  }

  // تسجيل الدخول الآمن باستخدام Google (Trusted Auth Provider)
  Future<UserCredential?> signInWithGoogle() async {
    try {
      // بدء عملية تسجيل الدخول باستخدام Google
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        return null; // ألغى المستخدم عملية الدخول
      }

      // الحصول على تفاصيل المصادقة من الطلب
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;

      // إنشاء معرف اعتماد جديد لـ Firebase
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // تسجيل الدخول في Firebase باستخدام المعرف
      final UserCredential userCredential = await _auth.signInWithCredential(credential);
      final User? user = userCredential.user;

      if (user != null) {
        // التحقق من وجود مستند للمستخدم في Firestore، إن لم يكن موجوداً نقوم بإنشائه
        final userDoc = await _db.collection('users').doc(user.uid).get();
        if (!userDoc.exists) {
          await _db.collection('users').doc(user.uid).set({
            'displayName': user.displayName ?? 'مستخدم Google',
            'email': user.email ?? '',
            'phone': user.phoneNumber ?? '',
            'createdAt': FieldValue.serverTimestamp(),
            'role': 'user',
          });
        }

        // تسجيل الدخول الناجح في سجلات المراجعة
        await _securityService.resetAttempts(user.email ?? 'google_auth');
      }

      return userCredential;
    } catch (e) {
      print('Error during Google Sign-In: $e');
      rethrow;
    }
  }

  // إرسال بريد إعادة تعيين كلمة المرور مع rate limiting مخصص (3 طلبات كحد أقصى كل 15 دقيقة)
  Future<Map<String, dynamic>> sendPasswordReset(String email) async {
    final sanitizedEmail = InputValidators.sanitize(email);

    // 1. التحقق من الـ Rate Limiting السريع (Anti-Automation)
    if (await _securityService.isRateLimited()) {
      throw FirebaseAuthException(
        code: 'too-many-requests',
        message: 'طلبات سريعة جداً. يرجى الانتظار ثانيتين بين المحاولات.',
      );
    }

    // 2. التحقق من حد استعادة كلمة المرور (3 طلبات كل 15 دقيقة)
    final resetStatus = await _securityService.checkResetRateLimit();
    if (resetStatus['isLimited'] == true) {
      final remainingMin = resetStatus['remainingMinutes'] as int;
      final remainingSec = resetStatus['remainingSeconds'] as int;
      throw FirebaseAuthException(
        code: 'reset-rate-limited',
        message: 'تجاوزت الحد المسموح لطلبات الاستعادة. يرجى الانتظار $remainingMin دقيقة و $remainingSec ثانية.',
      );
    }

    // 3. تسجيل المحاولة وإرسال البريد
    final remainingAttempts = await _securityService.registerResetAttempt();
    await _auth.sendPasswordResetEmail(email: sanitizedEmail);

    return {
      'remainingAttempts': remainingAttempts,
    };
  }

  // تسجيل الخروج
  Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
  }
}