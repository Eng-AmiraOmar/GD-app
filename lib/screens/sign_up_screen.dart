// ============================================================
// الملف: screens/sign_up_screen.dart
// الوظيفة: شاشة إنشاء حساب جديد مع تحقق شامل من المدخلات
// المكانة: Screen Layer — بوابة التسجيل
//
// 🎯 ما الذي يفعله هذا الملف؟
//   1. نموذج تسجيل يحتوي على: الاسم، الهاتف، البريد، كلمة المرور، تأكيد كلمة المرور
//   2. مؤشر قوة كلمة المرور في الوقت الفعلي (LinearProgressIndicator)
//   3. التحقق من صحة كل حقل بـ InputValidators
//   4. حفظ البيانات في Firebase Auth وFirestore
//
// 🔍 خاصية مميزة: مؤشر قوة كلمة المرور
//   _passwordController.addListener(_onPasswordChanged)
//   = كل تغيير في حقل كلمة المرور → يُحدِّث مؤشر القوة فوراً
//   هذا نمط Reactive UI (الواجهة تتفاعل مع المدخلات فوراً)
// ============================================================

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../theme/app_theme.dart';
import 'home_screen.dart';
import '../l10n/app_localizations.dart';
import '../services/auth_service.dart';
import '../utils/input_validators.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> with SingleTickerProviderStateMixin {
  // ============================================================
  // BLOCK 1: Controllers لكل حقل في النموذج
  //
  // 🔍 لماذا كل حقل له Controller منفصل؟
  //   لقراءة قيمته: _nameController.text
  //   لمسحه: _nameController.clear()
  //   لأنك لا تستطيع قراءة قيمة TextFormField بدون Controller.
  // ============================================================
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _formKey = GlobalKey<FormState>(); // هوية النموذج

  bool _isLoading = false;
  bool _isPasswordVisible = false;
  final _authService = AuthService();

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  // ============================================================
  // BLOCK 2: initState() — إضافة Listener لكلمة المرور
  //
  // 🔍 _passwordController.addListener(_onPasswordChanged):
  //   Listener = مستمع → يُنفَّذ عند كل تغيير في قيمة الـ Controller
  //   كل ضغطة على مفتاح في حقل كلمة المرور → _onPasswordChanged
  //   → setState({}) → إعادة بناء الـ Widget → تحديث مؤشر القوة
  //
  // 🔍 لماذا setState({}) بدون تغيير متغير؟
  //   نُخبر Flutter أن يُعيد بناء الـ Widget.
  //   _buildPasswordStrengthMeter() ستقرأ _passwordController.text
  //   الجديد وتُظهر المؤشر المحدَّث.
  // ============================================================
  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000));
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );
    _animationController.forward();

    // إضافة مستمع لتحديث مؤشر قوة كلمة المرور بالوقت الفعلي
    _passwordController.addListener(_onPasswordChanged);
  }

  // يُستدعى عند كل تغيير في حقل كلمة المرور
  void _onPasswordChanged() {
    if (mounted) {
      setState(() {}); // إعادة البناء لتحديث مؤشر القوة
    }
  }

  // ============================================================
  // BLOCK 3: dispose() — تنظيف كل الموارد
  //
  // 🔍 _passwordController.removeListener(_onPasswordChanged):
  //   يجب إزالة الـ Listener قبل dispose().
  //   إذا لم نُزِله → الـ Controller سيستمر في استدعاء
  //   _onPasswordChanged حتى بعد تدمير الـ Widget → خطأ.
  //
  // 🔍 الترتيب مهم في dispose():
  //   أزل الـ Listener أولاً ثم dispose() الـ Controller.
  // ============================================================
  @override
  void dispose() {
    _animationController.dispose();
    _passwordController.removeListener(_onPasswordChanged); // إزالة الـ Listener أولاً
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  // ============================================================
  // BLOCK 4: _handleSignUp() — تنفيذ التسجيل
  //
  // 🔍 Navigator.pushAndRemoveUntil:
  //   ينتقل لـ HomeScreen ويحذف كل الشاشات في الـ Stack.
  //   (Route<dynamic> route) => false → يحذف كل route (false = احذف)
  //   النتيجة: المستخدم لا يمكنه الرجوع لـ Welcome أو Login.
  //   هذا منطقي: بعد التسجيل، هو مسجَّل دخولاً، لا يحتاج شاشات المصادقة.
  //
  // 🔍 أكواد Firebase الشائعة:
  //   'weak-password' → كلمة مرور ضعيفة جداً (< 6 أحرف)
  //   'email-already-in-use' → البريد مستخدم بحساب آخر
  // ============================================================
  Future<void> _handleSignUp() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      try {
        await _authService.signUpWithEmail(
          name: _nameController.text,
          email: _emailController.text,
          phone: _phoneController.text,
          password: _passwordController.text,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(AppLocalizations.of(context)!.accountCreated, style: const TextStyle(fontFamily: 'Tajawal')), backgroundColor: Colors.green),
          );
          // الانتقال للـ Home وحذف كل الـ Stack (لا رجوع لصفحات التسجيل)
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => const HomeScreen()),
            (Route<dynamic> route) => false, // احذف كل الشاشات السابقة
          );
        }
      } on FirebaseAuthException catch (e) {
        String message = 'حدث خطأ أثناء التسجيل';
        if (e.code == 'weak-password') message = AppLocalizations.of(context)!.weakPassword;
        else if (e.code == 'email-already-in-use') message = AppLocalizations.of(context)!.emailAlreadyInUse;

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(message, style: const TextStyle(fontFamily: 'Tajawal')), backgroundColor: Colors.red),
          );
        }
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  // ============================================================
  // BLOCK 5: _buildPasswordStrengthMeter() — مؤشر قوة كلمة المرور
  //
  // 🔍 InputValidators.getPasswordStrength():
  //   تُرجع قيمة 0.0 - 1.0 (الضعف - القوة).
  //
  // 🔍 اللون حسب القوة:
  //   >= 0.8 → أخضر (قوية جداً)
  //   >= 0.5 → برتقالي (متوسطة)
  //   >= 0.3 → كهرماني (ضعيفة)
  //   < 0.3  → أحمر (ضعيفة جداً)
  //
  // 🔍 LinearProgressIndicator:
  //   شريط تقدم أفقي.
  //   value: strength (0.0 - 1.0) = نسبة امتلاء الشريط
  //   valueColor: AlwaysStoppedAnimation<Color>(strengthColor)
  //   = لون ثابت (لا أنيميشن للون، فقط للقيمة)
  //   AlwaysStoppedAnimation ضروري لأن valueColor يتوقع Animation<Color>
  //   لكننا لا نريد أنيميشن للون → AlwaysStoppedAnimation يحل هذا.
  // ============================================================
  Widget _buildPasswordStrengthMeter() {
    final strength = InputValidators.getPasswordStrength(_passwordController.text);
    Color strengthColor = Colors.red;
    String strengthText = 'ضعيفة جداً 🔴';

    if (strength >= 0.8) {
      strengthColor = Colors.green;
      strengthText = 'قوية جداً 🟢';
    } else if (strength >= 0.5) {
      strengthColor = Colors.orange;
      strengthText = 'متوسطة 🟡';
    } else if (strength >= 0.3) {
      strengthColor = Colors.amber;
      strengthText = 'ضعيفة 🟠';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('قوة كلمة المرور:', style: TextStyle(fontFamily: 'Tajawal', fontSize: 12, fontWeight: FontWeight.bold)),
            Text(strengthText, style: TextStyle(fontFamily: 'Tajawal', fontSize: 12, fontWeight: FontWeight.bold, color: strengthColor)),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: strength,                                     // نسبة الامتلاء
            backgroundColor: Colors.grey[200],
            valueColor: AlwaysStoppedAnimation<Color>(strengthColor), // لون ثابت بدون أنيميشن
            minHeight: 6,
          ),
        ),
      ],
    );
  }

  // _buildTextField — نفس نمط LoginScreen (DRY Principle)
  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool isPassword = false,
    TextInputType? keyboardType,
    Widget? suffixIcon,
    String? Function(String?)? validator,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tColor = isDark ? Colors.white : Colors.black87;
    final hintColor = isDark ? Colors.white60 : Colors.black45;
    final borderColor = isDark ? Colors.white24 : Colors.grey[300]!;

    return TextFormField(
      controller: controller,
      obscureText: isPassword && !_isPasswordVisible,
      keyboardType: keyboardType, // نوع لوحة المفاتيح: أرقام للهاتف، بريد للإيميل
      style: TextStyle(color: tColor, fontFamily: 'Tajawal', fontSize: 16),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: hintColor, fontFamily: 'Tajawal', fontSize: 15),
        prefixIcon: Icon(icon, color: AppColors.primary),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: isDark ? const Color(0xFF1E1E1E) : Colors.grey[50],
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide(color: borderColor, width: 1)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        errorStyle: const TextStyle(color: Colors.redAccent),
      ),
      validator: validator,
    );
  }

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
          // ── صورة خلفية مع Gradient (40% من الشاشة فقط - أقل من Login) ──
          Container(
            height: size.height * 0.4,
            decoration: const BoxDecoration(
              image: DecorationImage(image: AssetImage('assets/images/healthy_food_faded.jpg'), fit: BoxFit.cover),
            ),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  colors: [Colors.black.withAlpha(20), bgColor],
                ),
              ),
            ),
          ),

          // ── المحتوى: النموذج الكامل ──
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 25.0, vertical: 20),
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // زر الرجوع
                        Align(
                          alignment: Alignment.centerRight,
                          child: IconButton(
                            icon: Icon(Icons.arrow_back_ios_new_rounded, color: textColor),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ),

                        // شعار التطبيق
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.primary.withOpacity(0.1),
                            border: Border.all(color: AppColors.primary.withOpacity(0.2), width: 1.5),
                          ),
                          child: const Icon(Icons.eco_rounded, size: 40, color: AppColors.primary),
                        ),
                        const SizedBox(height: 15),

                        Text(l10n.createAccountTitle,
                          style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: textColor, fontFamily: 'Tajawal'),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(l10n.joinUsSubtitle,
                          style: TextStyle(fontSize: 15, color: subtitleColor, fontFamily: 'Tajawal'),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 30),

                        // ── كارت الحقول ──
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
                              // حقل الاسم الكامل
                              _buildTextField(
                                controller: _nameController,
                                hint: l10n.fullName,
                                icon: Icons.person_outline_rounded,
                                validator: (value) => InputValidators.validateFullName(value),
                              ),
                              const SizedBox(height: 15),

                              // حقل رقم الهاتف الليبي
                              _buildTextField(
                                controller: _phoneController,
                                hint: l10n.phoneHint,
                                icon: Icons.phone_android_rounded,
                                keyboardType: TextInputType.phone, // لوحة أرقام للهاتف
                                validator: (value) => InputValidators.validateLibyanPhone(value),
                              ),
                              const SizedBox(height: 15),

                              // حقل البريد الإلكتروني
                              _buildTextField(
                                controller: _emailController,
                                hint: l10n.email,
                                icon: Icons.email_outlined,
                                keyboardType: TextInputType.emailAddress, // لوحة مع @ للبريد
                                validator: (value) => InputValidators.validateEmail(value, context),
                              ),
                              const SizedBox(height: 15),

                              // حقل كلمة المرور مع مؤشر القوة
                              _buildTextField(
                                controller: _passwordController,
                                hint: l10n.password,
                                icon: Icons.lock_outline_rounded,
                                isPassword: true,
                                suffixIcon: IconButton(
                                  icon: Icon(_isPasswordVisible ? Icons.visibility_rounded : Icons.visibility_off_rounded, color: AppColors.primary),
                                  onPressed: () => setState(() => _isPasswordVisible = !_isPasswordVisible),
                                ),
                                validator: (value) => InputValidators.validatePassword(value),
                              ),

                              // مؤشر قوة كلمة المرور (يظهر فقط عند البدء بالكتابة)
                              if (_passwordController.text.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                _buildPasswordStrengthMeter(), // LinearProgressIndicator الملون
                              ],

                              const SizedBox(height: 15),

                              // حقل تأكيد كلمة المرور
                              _buildTextField(
                                controller: _confirmPasswordController,
                                hint: l10n.confirmPassword,
                                icon: Icons.lock_reset_rounded,
                                isPassword: true,
                                validator: (value) {
                                  if (value == null || value.isEmpty) return l10n.enterPassword;
                                  // تحقق: هل تطابق كلمة المرور الأصلية؟
                                  if (value != _passwordController.text) return l10n.passwordsNotMatch;
                                  return null;
                                },
                              ),
                              const SizedBox(height: 30),

                              // زر التسجيل
                              SizedBox(
                                width: double.infinity, height: 55,
                                child: ElevatedButton(
                                  onPressed: _isLoading ? null : _handleSignUp,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                                    elevation: 0,
                                  ),
                                  child: _isLoading
                                      ? const CircularProgressIndicator(color: Colors.white)
                                      : Text(l10n.signUp, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 20),
                        // رابط "لدي حساب - تسجيل دخول"
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(l10n.alreadyHaveAccount, style: TextStyle(color: subtitleColor, fontFamily: 'Tajawal')),
                            TextButton(
                              onPressed: () => Navigator.pop(context), // الرجوع لـ LoginScreen
                              child: Text(l10n.loginNow, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontFamily: 'Tajawal', fontSize: 16)),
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