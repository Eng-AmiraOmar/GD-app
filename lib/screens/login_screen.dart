// ============================================================
// الملف: screens/login_screen.dart
// الوظيفة: شاشة تسجيل الدخول مع حماية أمنية متعددة الطبقات
// المكانة: Screen Layer — بوابة الدخول للتطبيق
//
// 🎯 ما الذي يفعله هذا الملف؟
//   1. نموذج تسجيل دخول (بريد + كلمة مرور) مع Validation
//   2. تسجيل الدخول بحساب Google
//   3. عرض رسائل أمنية:
//      - عدد المحاولات المتبقية قبل القفل
//      - العد التنازلي عند قفل الحساب
//   4. أنيميشن Fade In عند فتح الشاشة
//
// 🔍 مزامنة طبقتا الأمان:
//   AuthSecurityService → يتحقق في _checkLockout()
//   AuthService → يُطبِّق الأمان عند _handleLogin()
//   هذان يعملان معاً لحماية تسجيل الدخول.
// ============================================================

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../theme/app_theme.dart';
import 'home_screen.dart';
import 'sign_up_screen.dart';
import 'forgot_password_screen.dart';
import '../l10n/app_localizations.dart';
import '../services/auth_service.dart';
import '../services/auth_security_service.dart';
import '../utils/input_validators.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

// ============================================================
// _LoginScreenState with SingleTickerProviderStateMixin
// لـ AnimationController (أنيميشن الـ Fade In عند فتح الشاشة)
// ============================================================
class _LoginScreenState extends State<LoginScreen> with SingleTickerProviderStateMixin {
  // ============================================================
  // BLOCK 1: متغيرات الشاشة
  //
  // 🔍 TextEditingController:
  //   _emailController → يتحكم في حقل البريد الإلكتروني
  //   _passwordController → يتحكم في حقل كلمة المرور
  //
  // 🔍 GlobalKey<FormState> _formKey:
  //   مفتاح يُعطي هوية للـ Form.
  //   يُستخدم لاستدعاء _formKey.currentState!.validate()
  //   عند ذلك يُشغِّل كل validators في حقول النموذج.
  //
  // 🔍 _isLoading → يُظهر/يُخفي مؤشر التحميل على زر الدخول.
  // 🔍 _isPasswordVisible → هل تُعرض كلمة المرور أم مخفية؟
  // 🔍 _isLockedOut → هل الحساب مقفول؟ (يُعطِّل زر الدخول)
  // 🔍 _securityMessage → رسالة أمنية: عدد المحاولات أو وقت القفل
  // ============================================================
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>(); // هوية النموذج للتحقق
  bool _isLoading = false;
  bool _isPasswordVisible = false;

  final _authService = AuthService();          // خدمة المصادقة
  final _securityService = AuthSecurityService(); // خدمة الأمان
  String? _securityMessage;  // رسالة أمنية (null = لا رسالة)
  bool _isLockedOut = false; // هل الحساب مقفول؟

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  // ============================================================
  // BLOCK 2: initState() — التهيئة
  //
  // 🔍 CurvedAnimation:
  //   يُضيف منحنى حركة (Curve) للأنيميشن.
  //   Curves.easeIn → يبدأ ببطء ثم يتسارع.
  //   هذا أطبيعي من الظهور الخطي الرتيب.
  // ============================================================
  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000));
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn), // منحنى يبدأ بطيء ثم سريع
    );
    _animationController.forward();
    _checkLockout(); // تحقق من حالة القفل فور فتح الشاشة
  }

  @override
  void dispose() {
    _animationController.dispose();
    _emailController.dispose();   // تحرير موارد الـ Controller
    _passwordController.dispose();
    super.dispose();
  }

  // ============================================================
  // BLOCK 3: _checkLockout() — التحقق من القفل وتحديث الواجهة
  //
  // 🔍 منطق العد التنازلي:
  //   إذا الحساب مقفول → تحديث الرسالة كل ثانية تلقائياً.
  //   Future.delayed(Duration(seconds:1), _checkLockout)
  //   = استدعاء نفس الدالة بعد ثانية → loop
  //   هذا يُظهر العد التنازلي "5 د و 43 ث" ... "5 د و 42 ث" ...
  //
  // 🔍 getRemainingAttempts():
  //   إذا لم يكن مقفولاً → كم محاولة متبقية؟
  //   إذا أقل من 5 → نُظهر تحذير (ليس 5 = الكل ولا مخاوف)
  // ============================================================
  Future<void> _checkLockout() async {
    final status = await _securityService.checkLockoutStatus();
    if (status['isLocked'] == true) {
      if (mounted) {
        setState(() {
          _isLockedOut = true;
          _securityMessage = 'الحساب مقفل مؤقتاً. المتبقي: ${status['remainingMinutes']} د و ${status['remainingSeconds']} ث';
        });
      }
      // تحديث العد التنازلي كل ثانية
      Future.delayed(const Duration(seconds: 1), _checkLockout);
    } else {
      final remaining = await _securityService.getRemainingAttempts();
      if (mounted) {
        setState(() {
          _isLockedOut = false;
          if (remaining < 5) {
            _securityMessage = 'متبقي لديك $remaining محاولات قبل قفل الحساب';
          } else {
            _securityMessage = null; // لا حاجة للتحذير
          }
        });
      }
    }
  }

  // ============================================================
  // BLOCK 4: _handleLogin() — تسجيل الدخول بالبريد وكلمة المرور
  //
  // 🔍 _formKey.currentState!.validate():
  //   يُشغِّل كل validator في حقول الـ Form.
  //   إذا أي validator أرجع String (خطأ) → يُوقِف العملية.
  //   إذا كلها أرجعت null (صحيح) → يُكمِل.
  //
  // 🔍 on FirebaseAuthException catch (e):
  //   نُمسِك أخطاء Firebase فقط.
  //   e.code → كود الخطأ المحدد من Firebase
  //   نُترجِمها لرسائل عربية مفهومة للمستخدم.
  //
  // 🔍 finally:
  //   يُنفَّذ دائماً (حتى لو catch وقع).
  //   نُعيِّن _isLoading = false لإخفاء مؤشر التحميل.
  //
  // 🔍 Navigator.pushReplacement:
  //   بعد الدخول الناجح → الانتقال للـ HomeScreen.
  //   replacement = لا يمكن الرجوع للـ LoginScreen بـ Back.
  // ============================================================
  Future<void> _handleLogin() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      try {
        await _authService.signInWithEmail(
          email: _emailController.text,
          password: _passwordController.text,
        );
        if (mounted) {
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const HomeScreen()));
        }
      } on FirebaseAuthException catch (e) {
        // ترجمة أكواد Firebase لرسائل عربية
        String message = e.message ?? 'حدث خطأ غير متوقع';
        if (e.code == 'invalid-credential' || e.code == 'wrong-password' || e.code == 'user-not-found') {
          message = 'البريد الإلكتروني أو كلمة المرور غير صحيحة.';
        } else if (e.code == 'account-locked') {
          message = e.message!; // رسالة القفل من AuthSecurityService
        } else if (e.code == 'too-many-requests') {
          message = e.message!; // رسالة Rate Limiting
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(message, style: const TextStyle(fontFamily: 'Tajawal')),
            backgroundColor: Colors.red,
          ));
        }
        _checkLockout(); // تحديث رسالة الأمان بعد المحاولة الفاشلة
      } finally {
        if (mounted) setState(() => _isLoading = false); // إخفاء التحميل دائماً
      }
    }
  }

  // ============================================================
  // BLOCK 5: _handleGoogleSignIn() — تسجيل الدخول بـ Google
  //
  // 🔍 catch متعدد:
  //   on FirebaseAuthException → خطأ خاص بـ Firebase
  //   catch (e) → أي خطأ آخر (Network، إلغاء المستخدم)
  //   هذا يُغطي كل حالات الفشل الممكنة.
  //
  // 🔍 userCred != null:
  //   إذا ألغى المستخدم اختيار حساب Google → null
  //   نتحقق من ذلك قبل الانتقال.
  // ============================================================
  Future<void> _handleGoogleSignIn() async {
    setState(() => _isLoading = true);
    try {
      final userCred = await _authService.signInWithGoogle();
      if (userCred != null && mounted) {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const HomeScreen()));
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.message ?? 'فشل تسجيل الدخول باستخدام Google', style: const TextStyle(fontFamily: 'Tajawal')),
          backgroundColor: Colors.red,
        ));
      }
    } catch (e) {
      // أي خطأ غير متوقع (network، إلغاء، إلخ)
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('حدث خطأ أثناء الاتصال بحساب Google', style: TextStyle(fontFamily: 'Tajawal')),
          backgroundColor: Colors.red,
        ));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ============================================================
  // BLOCK 6: _buildTextField() — حقل نص موحَّد الشكل
  //
  // 🔍 لماذا دالة مساعدة بدلاً من كتابة TextFormField في كل مرة؟
  //   التطبيق له أكثر من حقل بنفس التصميم.
  //   بدلاً من تكرار 30 سطراً لكل حقل → دالة تأخذ parameters.
  //   هذا يُسمى DRY Principle (Don't Repeat Yourself).
  //
  // 🔍 obscureText: isPassword && !_isPasswordVisible:
  //   isPassword = true → يخفي النص
  //   _isPasswordVisible = true → المستخدم أراد إظهاره
  //   فقط عند (كلاهما) يظهر النص، وإلا يبقى مخفياً.
  //
  // 🔍 String? Function(String?)? validator:
  //   نوع دالة التحقق (nullable)
  //   يأخذ String? ويُرجع String? (null = صحيح، String = خطأ)
  // ============================================================
  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool isPassword = false,
    Widget? suffixIcon,
    String? Function(String?)? validator,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tColor = isDark ? Colors.white : Colors.black87;
    final hintColor = isDark ? Colors.white60 : Colors.black45;
    final borderColor = isDark ? Colors.white24 : Colors.grey[300]!;

    return TextFormField(
      controller: controller,
      obscureText: isPassword && !_isPasswordVisible, // إخفاء النص للباسوورد
      style: TextStyle(color: tColor, fontFamily: 'Tajawal', fontSize: 16),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: hintColor, fontFamily: 'Tajawal', fontSize: 15),
        prefixIcon: Icon(icon, color: AppColors.primary), // أيقونة اليسار
        suffixIcon: suffixIcon, // أيقونة اليمين (اختيارية، لعرض/إخفاء كلمة المرور)
        filled: true,
        fillColor: isDark ? const Color(0xFF1E1E1E) : Colors.grey[50],
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide(color: borderColor, width: 1)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        errorStyle: const TextStyle(color: Colors.redAccent),
      ),
      validator: validator, // دالة التحقق من الصحة
    );
  }

  // ============================================================
  // BLOCK 7: build() — بناء الواجهة
  // ============================================================
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final size = MediaQuery.of(context).size;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF121212) : Colors.white;
    final textColor = isDark ? Colors.white : AppColors.primary;
    final subtitleColor = isDark ? Colors.white60 : Colors.grey[700];

    return Scaffold(
      backgroundColor: bgColor,
      body: Stack(
        children: [
          // ── صورة الخلفية مع Gradient تلاشي ──
          Container(
            height: size.height * 0.6,
            decoration: const BoxDecoration(
              image: DecorationImage(image: AssetImage('assets/images/healthy_food_faded.jpg'), fit: BoxFit.cover),
            ),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.black.withAlpha(20), bgColor],
                ),
              ),
            ),
          ),

          // ── المحتوى الرئيسي ──
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                // SingleChildScrollView: يُمكِّن التمرير عند ظهور لوحة المفاتيح
                padding: const EdgeInsets.symmetric(horizontal: 25.0, vertical: 20),
                child: FadeTransition(
                  opacity: _fadeAnimation, // أنيميشن الظهور التدريجي
                  child: Form(
                    key: _formKey, // ربط النموذج بالـ Key للتحقق
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // شعار التطبيق
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.primary.withOpacity(0.1),
                            border: Border.all(color: AppColors.primary.withOpacity(0.2), width: 1.5),
                          ),
                          child: const Icon(Icons.eco_rounded, size: 50, color: AppColors.primary),
                        ),
                        const SizedBox(height: 25),

                        // عنوان الترحيب
                        Text(l10n.welcomeBack,
                          style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: textColor, fontFamily: 'Tajawal'),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text('سجل دخولك لمتابعة رحلتك الصحية',
                          style: TextStyle(fontSize: 16, color: subtitleColor, fontFamily: 'Tajawal'),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 15),

                        // مؤشر الأمان (شارة الاتصال المشفَّر)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.security, size: 16, color: AppColors.primary),
                            const SizedBox(width: 5),
                            Text(
                              'اتصال آمن ومحمي 256-bit',
                              style: TextStyle(fontSize: 12, color: AppColors.primary.withOpacity(0.8), fontFamily: 'Tajawal', fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        const SizedBox(height: 15),

                        // ── كارت حقول تسجيل الدخول ──
                        Container(
                          padding: const EdgeInsets.all(25),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                            borderRadius: BorderRadius.circular(30),
                            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20, offset: const Offset(0, 10))],
                            border: Border.all(color: isDark ? Colors.white10 : Colors.grey[200]!, width: 1.5),
                          ),
                          child: Column(
                            children: [
                              // حقل البريد الإلكتروني
                              _buildTextField(
                                controller: _emailController,
                                hint: l10n.email,
                                icon: Icons.email_outlined,
                                validator: (value) => InputValidators.validateEmail(value, context),
                              ),
                              const SizedBox(height: 20),

                              // حقل كلمة المرور مع زر إظهار/إخفاء
                              _buildTextField(
                                controller: _passwordController,
                                hint: l10n.password,
                                icon: Icons.lock_outline_rounded,
                                isPassword: true,
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _isPasswordVisible ? Icons.visibility_rounded : Icons.visibility_off_rounded,
                                    color: AppColors.primary,
                                  ),
                                  onPressed: () => setState(() => _isPasswordVisible = !_isPasswordVisible),
                                ),
                                validator: (value) => (value == null || value.isEmpty) ? 'الرجاء إدخال كلمة المرور' : null,
                              ),
                              const SizedBox(height: 10),

                              // رابط "نسيت كلمة المرور؟"
                              Align(
                                alignment: Alignment.centerLeft,
                                child: TextButton(
                                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const ForgotPasswordScreen())),
                                  child: Text('نسيت كلمة المرور؟', style: TextStyle(color: subtitleColor, fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
                                ),
                              ),

                              // ── تنبيه الأمان (قفل أو محاولات متبقية) ──
                              // 🔍 if (_securityMessage != null) → يظهر فقط عند وجود رسالة
                              // اللون أحمر للقفل، برتقالي للتحذير
                              if (_securityMessage != null) ...[
                                const SizedBox(height: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: _isLockedOut ? Colors.red.withOpacity(0.1) : Colors.orange.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(15),
                                    border: Border.all(color: _isLockedOut ? Colors.red.withOpacity(0.3) : Colors.orange.withOpacity(0.3)),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        _isLockedOut ? Icons.lock_outline : Icons.warning_amber_rounded,
                                        color: _isLockedOut ? Colors.red : Colors.orange,
                                        size: 20,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          _securityMessage!,
                                          style: TextStyle(
                                            color: _isLockedOut ? Colors.red : Colors.orange,
                                            fontFamily: 'Tajawal',
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],

                              const SizedBox(height: 20),

                              // زر تسجيل الدخول
                              // onPressed: null عند التحميل أو القفل → الزر معطَّل
                              SizedBox(
                                width: double.infinity, height: 55,
                                child: ElevatedButton(
                                  onPressed: _isLoading || _isLockedOut ? null : _handleLogin,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                                    elevation: 0,
                                  ),
                                  // يُظهر مؤشر تحميل أثناء العملية
                                  child: _isLoading
                                      ? const CircularProgressIndicator(color: Colors.white)
                                      : Text(l10n.login, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
                                ),
                              ),

                              const SizedBox(height: 20),
                              // ── فاصل "أو سجل دخولك عبر" ──
                              Row(children: [
                                Expanded(child: Divider(color: isDark ? Colors.white12 : Colors.grey[300])),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 10),
                                  child: Text('أو سجل دخولك عبر', style: TextStyle(color: subtitleColor, fontSize: 13, fontFamily: 'Tajawal')),
                                ),
                                Expanded(child: Divider(color: isDark ? Colors.white12 : Colors.grey[300])),
                              ]),
                              const SizedBox(height: 15),

                              // ── زر تسجيل الدخول بـ Google ──
                              // FaIcon من font_awesome_flutter → أيقونة Google الرسمية
                              SizedBox(
                                width: double.infinity, height: 55,
                                child: OutlinedButton.icon(
                                  onPressed: _isLoading || _isLockedOut ? null : _handleGoogleSignIn,
                                  icon: const FaIcon(FontAwesomeIcons.google, size: 20, color: AppColors.accent),
                                  label: const Text('حساب Google', style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Tajawal', fontSize: 16)),
                                  style: OutlinedButton.styleFrom(
                                    side: BorderSide(color: isDark ? Colors.white24 : Colors.grey[300]!),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                                    foregroundColor: isDark ? Colors.white : Colors.black87,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 30),

                        // رابط "إنشاء حساب جديد"
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('ليس لديك حساب؟', style: TextStyle(color: subtitleColor, fontFamily: 'Tajawal')),
                            TextButton(
                              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const SignUpScreen())),
                              child: const Text('إنشاء حساب', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontFamily: 'Tajawal', fontSize: 16)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}