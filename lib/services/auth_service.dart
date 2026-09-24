// ============================================================
// الملف: services/auth_service.dart
// الوظيفة: إدارة كل عمليات تسجيل الدخول والتسجيل
// المكانة: Service Layer — بوابة Firebase Authentication
//
// 🎯 ما الذي يفعله هذا الملف؟
//   يُجمِّع كل عمليات المصادقة في مكان واحد:
//   1. تسجيل الدخول بالبريد + كلمة المرور (مع أمان)
//   2. إنشاء حساب جديد
//   3. تسجيل الدخول بـ Google
//   4. إرسال بريد استعادة كلمة المرور (مع Rate Limiting)
//   5. تسجيل الخروج
//
// 🔍 لماذا يعمل مع AuthSecurityService؟
//   AuthService = "الجسر" الذي يصل بين الـ UI وFirebase Auth.
//   AuthSecurityService = "حارس الأمان" الذي يُراقب كل محاولة.
//   كل عملية تسجيل دخول تمر بـ 3 طبقات:
//   1. AuthSecurityService: هل رقم المحاولات وصل للحد؟
//   2. AuthSecurityService: هل المحاولات سريعة جداً؟
//   3. Firebase Auth: هل البيانات صحيحة؟
//
// 🔗 من يستخدم AuthService؟
//   - LoginScreen → تسجيل الدخول
//   - SignUpScreen → إنشاء حساب
//   - ForgotPasswordScreen → استعادة كلمة المرور
// ============================================================

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'auth_security_service.dart';
import '../utils/input_validators.dart';

class AuthService {
  // اتصالات Firebase
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // خدمة الأمان (Rate Limiting + Lockout + Audit Logs)
  final AuthSecurityService _securityService = AuthSecurityService();

  // خدمة Google Sign-In
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  // ============================================================
  // BLOCK 1: Getters — بوابات الوصول للحالة
  //
  // 🔍 User? get currentUser:
  //   يُرجع المستخدم المسجَّل حالياً (أو null).
  //   يُستخدم في كثير من أماكن التطبيق للتحقق من تسجيل الدخول.
  //
  // 🔍 Stream<User?> get authStateChanges:
  //   Stream يُرسل User? في كل تغيير في حالة المصادقة:
  //   - عند تسجيل الدخول: يُرسل User
  //   - عند تسجيل الخروج: يُرسل null
  //   يُستخدم في HealthProvider و main.dart للاستجابة التلقائية.
  // ============================================================
  // الحصول على المستخدم الحالي (null إذا لم يُسجَّل الدخول)
  User? get currentUser => _auth.currentUser;

  // Stream مستمر لتغيرات حالة المصادقة
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // ============================================================
  // BLOCK 2: signInWithEmail() — تسجيل الدخول بالبريد الإلكتروني
  //
  // 🔍 الخطوات:
  //   1. تعقيم المدخلات (إزالة HTML/SQL)
  //   2. فحص Rate Limiting السريع (< 2 ثانية بين المحاولات)
  //   3. فحص حالة القفل (هل تجاوز 5 محاولات فاشلة؟)
  //   4. تنفيذ تسجيل الدخول في Firebase
  //   5. إذا نجح → تصفير عداد المحاولات
  //   6. إذا فشل → تسجيل المحاولة الفاشلة → قد يُقفَل الحساب
  //
  // 🔍 rethrow:
  //   في catch، rethrow يُعيد رمي نفس الخطأ المُمسوك.
  //   بدلاً من إنشاء خطأ جديد، نُمرِّر الخطأ الأصلي من Firebase
  //   إلى LoginScreen التي تعرضه للمستخدم.
  //
  // 🔍 on FirebaseAuthException catch (e):
  //   نُمسِك نوعاً محدداً من الأخطاء (FirebaseAuthException فقط).
  //   إذا كان الخطأ من نوع آخر (مثل NetworkException)، لا نُمسِكه.
  // ============================================================
  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    // 1. تعقيم المدخلات
    final sanitizedEmail = InputValidators.sanitize(email);
    // ⚠️ لا نُعقِّم كلمة المرور بشكل كامل — فقط trim()
    // لأن تعقيم الرموز الخاصة يُغيِّر كلمة المرور الأصلية!
    final sanitizedPassword = password.trim();

    // 2. التحقق من Rate Limiting السريع (anti-automation)
    if (await _securityService.isRateLimited()) {
      throw FirebaseAuthException(
        code: 'too-many-requests',
        message: 'طلبات سريعة جداً. يرجى الانتظار ثانيتين بين المحاولات.',
      );
    }

    // 3. التحقق من قفل الحساب (تجاوز 5 محاولات فاشلة)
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
      // 4. تسجيل الدخول في Firebase Auth
      final userCredential = await _auth.signInWithEmailAndPassword(
        email: sanitizedEmail,
        password: sanitizedPassword,
      );

      // 5. نجح تسجيل الدخول → تصفير عداد المحاولات + تسجيل النجاح في Audit Log
      await _securityService.resetAttempts(sanitizedEmail);

      return userCredential;
    } on FirebaseAuthException catch (e) {
      // 6. فشل تسجيل الدخول → تسجيل محاولة فاشلة
      // نُسجِّل فقط عند الأكواد التي تعني "بيانات خاطئة"
      if (e.code == 'wrong-password' || e.code == 'user-not-found' || e.code == 'invalid-credential') {
        await _securityService.registerFailedAttempt(sanitizedEmail);
      }
      rethrow; // إعادة رمي الخطأ لـ LoginScreen لعرضه للمستخدم
    }
  }

  // ============================================================
  // BLOCK 3: signUpWithEmail() — إنشاء حساب جديد
  //
  // 🔍 مراحل إنشاء الحساب:
  //   1. تعقيم الاسم والبريد والهاتف
  //   2. createUserWithEmailAndPassword → إنشاء المستخدم في Firebase Auth
  //   3. updateDisplayName → حفظ الاسم في Firebase Auth Profile
  //   4. حفظ البيانات الإضافية في Firestore (هاتف، تاريخ الإنشاء، دور)
  //
  // 🔍 لماذا نحفظ في Firestore أيضاً بعد Firebase Auth؟
  //   Firebase Auth يحفظ: email, password (مشفَّر), displayName, photoURL فقط.
  //   Firestore يحفظ أي بيانات إضافية: رقم الهاتف، الدور، تاريخ الإنشاء.
  //   هذا نمط شائع في Flutter مع Firebase.
  //
  // 🔍 FieldValue.serverTimestamp():
  //   وقت الخادم (موثوق) بدلاً من وقت الجهاز (قد يكون خاطئاً).
  //
  // 🔍 'role': 'user':
  //   كل مستخدم جديد يحصل على دور 'user'.
  //   المسؤول يتمتع بدور 'admin' يُعيَّن يدوياً من لوحة التحكم.
  // ============================================================
  Future<UserCredential> signUpWithEmail({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    // 1. تعقيم المدخلات
    final sanitizedName = InputValidators.sanitize(name);
    final sanitizedEmail = InputValidators.sanitize(email);
    final sanitizedPhone = InputValidators.sanitize(phone);

    // 2. إنشاء الحساب في Firebase Authentication
    final userCredential = await _auth.createUserWithEmailAndPassword(
      email: sanitizedEmail,
      password: password, // كلمة المرور تُرسَل كما هي (Firebase يُشفِّرها)
    );

    // 3. تحديث الاسم المعروض في Firebase Auth
    await userCredential.user?.updateDisplayName(sanitizedName);

    // 4. حفظ البيانات الإضافية في Firestore
    await _db.collection('users').doc(userCredential.user!.uid).set({
      'displayName': sanitizedName,
      'email': sanitizedEmail,
      'phone': sanitizedPhone,
      'createdAt': FieldValue.serverTimestamp(), // وقت الخادم (موثوق)
      'role': 'user', // الدور الافتراضي
    });

    return userCredential;
  }

  // ============================================================
  // BLOCK 4: signInWithGoogle() — تسجيل الدخول بـ Google
  //
  // 🔍 كيف يعمل Google Sign-In؟
  //   1. _googleSignIn.signIn() → يفتح نافذة اختيار حساب Google
  //      → إذا ألغى المستخدم → null → نُرجع null
  //   2. googleUser.authentication → يجلب Access Token و ID Token
  //   3. GoogleAuthProvider.credential() → يُنشئ Credential لـ Firebase
  //   4. _auth.signInWithCredential() → يُعطي Firebase هذا الـ Credential
  //      → Firebase يتحقق من صحته مع Google
  //      → يُنشئ أو يُحدِّث حساب المستخدم في Firebase Auth
  //   5. التحقق من وجود Document في Firestore
  //      → إذا مستخدم جديد (لا Document) → إنشاء Document جديد
  //      → إذا مستخدم قديم → لا تغيير (لا نمسح بياناته)
  //
  // 🔍 Trusted Auth Provider:
  //   Google هو Trusted Provider (موثوق).
  //   لا نحتاج Rate Limiting هنا لأن Google لها حمايتها الخاصة.
  // ============================================================
  Future<UserCredential?> signInWithGoogle() async {
    try {
      // 1. بدء عملية اختيار حساب Google
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        return null; // ألغى المستخدم → لا نُكمِل
      }

      // 2. جلب بيانات المصادقة (Access Token + ID Token)
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;

      // 3. إنشاء Credential لـ Firebase بناءً على بيانات Google
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // 4. تسجيل الدخول في Firebase باستخدام الـ Credential
      final UserCredential userCredential = await _auth.signInWithCredential(credential);
      final User? user = userCredential.user;

      if (user != null) {
        // 5. التحقق من وجود Document للمستخدم في Firestore
        final userDoc = await _db.collection('users').doc(user.uid).get();
        if (!userDoc.exists) {
          // مستخدم جديد → إنشاء Document بياناته
          await _db.collection('users').doc(user.uid).set({
            'displayName': user.displayName ?? 'مستخدم Google',
            'email': user.email ?? '',
            'phone': user.phoneNumber ?? '',
            'createdAt': FieldValue.serverTimestamp(),
            'role': 'user',
          });
        }

        // تسجيل الدخول الناجح في Audit Log
        await _securityService.resetAttempts(user.email ?? 'google_auth');
      }

      return userCredential;
    } catch (e) {
      print('Error during Google Sign-In: $e');
      rethrow; // إعادة رمي للـ LoginScreen
    }
  }

  // ============================================================
  // BLOCK 5: sendPasswordReset() — إرسال بريد استعادة كلمة المرور
  //
  // 🔍 لماذا يُرجع Map<String, dynamic> وليس void؟
  //   لأننا نُرجع عدد المحاولات المتبقية.
  //   ForgotPasswordScreen تُعرضها للمستخدم:
  //   "لديك 2 محاولات متبقية خلال 15 دقيقة"
  //
  // 🔍 مراحل الأمان:
  //   1. تعقيم البريد الإلكتروني
  //   2. Rate Limiting السريع (< 2 ثانية)
  //   3. Rate Limiting الموسَّع (3 طلبات كل 15 دقيقة)
  //   4. إرسال البريد من Firebase
  //   5. تسجيل المحاولة وإرجاع عدد المحاولات المتبقية
  // ============================================================
  Future<Map<String, dynamic>> sendPasswordReset(String email) async {
    final sanitizedEmail = InputValidators.sanitize(email);

    // 1. التحقق من Rate Limiting السريع
    if (await _securityService.isRateLimited()) {
      throw FirebaseAuthException(
        code: 'too-many-requests',
        message: 'طلبات سريعة جداً. يرجى الانتظار ثانيتين بين المحاولات.',
      );
    }

    // 2. التحقق من حد طلبات استعادة كلمة المرور (3 كل 15 دقيقة)
    final resetStatus = await _securityService.checkResetRateLimit();
    if (resetStatus['isLimited'] == true) {
      final remainingMin = resetStatus['remainingMinutes'] as int;
      final remainingSec = resetStatus['remainingSeconds'] as int;
      throw FirebaseAuthException(
        code: 'reset-rate-limited',
        message: 'تجاوزت الحد المسموح لطلبات الاستعادة. يرجى الانتظار $remainingMin دقيقة و $remainingSec ثانية.',
      );
    }

    // 3. تسجيل المحاولة + إرسال البريد
    final remainingAttempts = await _securityService.registerResetAttempt();
    await _auth.sendPasswordResetEmail(email: sanitizedEmail); // إرسال البريد الفعلي

    // 4. إرجاع عدد المحاولات المتبقية لعرضها في الواجهة
    return {
      'remainingAttempts': remainingAttempts,
    };
  }

  // ============================================================
  // BLOCK 6: signOut() — تسجيل الخروج
  //
  // 🔍 لماذا نُسجِّل خروجاً من Google أيضاً؟
  //   _googleSignIn.signOut() يمسح حساب Google المذكور محلياً.
  //   بدونه، في المرة القادمة يُسجِّل المستخدم دخولاً تلقائياً
  //   بنفس حساب Google بدون أن يختار.
  //   _auth.signOut() يُسجِّل الخروج من Firebase.
  //
  // 🔍 ماذا يحدث بعد signOut()؟
  //   - authStateChanges يُرسل null
  //   - HealthProvider يستقبله ويستدعي clearAllData()
  //   - main.dart يُحوِّل لشاشة تسجيل الدخول
  // ============================================================
  Future<void> signOut() async {
    await _googleSignIn.signOut(); // تسجيل خروج من Google محلياً
    await _auth.signOut();         // تسجيل خروج من Firebase Auth
  }
}