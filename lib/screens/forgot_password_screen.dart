// ============================================================
// الملف: screens/forgot_password_screen.dart
// الوظيفة: شاشة استعادة كلمة المرور مع Rate Limiting وعد تنازلي
// المكانة: Screen Layer — بوابة استعادة كلمة المرور
//
// 🎯 ما الذي يفعله هذا الملف؟
//   1. يُرسِل بريداً لإعادة تعيين كلمة المرور عبر Firebase
//   2. يُطبِّق Rate Limiting: 3 طلبات كل 15 دقيقة
//   3. يعرض عداداً تنازلياً عند تجاوز الحد
//   4. يُعلِم المستخدم بعدد الطلبات المتبقية
//
// 🔍 لماذا هذا الـ Rate Limiting مهم؟
//   بدونه يمكن لأي شخص إرسال مئات الطلبات لبريد شخص آخر.
//   Firebase لها حماية خاصة بها لكن هذا طبقة حماية إضافية
//   على مستوى Client-Side.
// ============================================================

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../theme/app_theme.dart';
import '../services/auth_service.dart';
import '../services/auth_security_service.dart';
import '../utils/input_validators.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> with SingleTickerProviderStateMixin {
  final _emailController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  final _authService = AuthService();
  final _securityService = AuthSecurityService();

  // ============================================================
  // BLOCK 1: متغيرات Rate Limiting
  //
  // 🔍 _isResetLimited:
  //   true → تجاوز 3 طلبات في 15 دقيقة → الزر معطَّل
  //
  // 🔍 _remainingResetAttempts:
  //   عدد الطلبات المتبقية قبل الوصول للحد.
  //   يبدأ بـ 3 (الحد الأقصى).
  //
  // 🔍 _rateLimitMessage:
  //   null → لا قيود → لا رسالة
  //   String → يعرض الرسالة مع العد التنازلي
  // ============================================================
  bool _isResetLimited = false;
  int _remainingResetAttempts = 3;
  String? _rateLimitMessage;

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000));
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );
    _animationController.forward();
    _checkResetRateLimit(); // تحقق من الحالة فور فتح الشاشة
  }

  @override
  void dispose() {
    _animationController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  // ============================================================
  // BLOCK 2: _checkResetRateLimit() — التحقق من Rate Limiting
  //
  // 🔍 نمط العد التنازلي:
  //   إذا مقيَّد → نُعيِّد استدعاء نفس الدالة بعد ثانية.
  //   هذا يُنشئ حلقة تُحدِّث العد كل ثانية.
  //   عند انتهاء الـ 15 دقيقة → _isResetLimited = false
  //   → الحلقة تتوقف لأن if (_isResetLimited) لن ينفذ.
  //
  // 🔍 بيانات الـ Map من _securityService.checkResetRateLimit():
  //   'isLimited': bool
  //   'remainingAttempts': int
  //   'remainingMinutes': int
  //   'remainingSeconds': int
  // ============================================================
  Future<void> _checkResetRateLimit() async {
    final status = await _securityService.checkResetRateLimit();
    if (mounted) {
      setState(() {
        _isResetLimited = status['isLimited'] == true;
        _remainingResetAttempts = status['remainingAttempts'] as int;
        if (_isResetLimited) {
          final min = status['remainingMinutes'] as int;
          final sec = status['remainingSeconds'] as int;
          _rateLimitMessage = 'تجاوزت الحد المسموح. يرجى الانتظار $min د و $sec ث';
        } else {
          _rateLimitMessage = null;
        }
      });
    }

    // إذا لا يزال مقيَّداً → تحديث كل ثانية (عد تنازلي)
    if (_isResetLimited) {
      Future.delayed(const Duration(seconds: 1), _checkResetRateLimit);
    }
  }

  // ============================================================
  // BLOCK 3: _handleReset() — إرسال بريد إعادة التعيين
  //
  // 🔍 result['remainingAttempts']:
  //   كم طلباً تبقى للمستخدم بعد هذا الطلب.
  //   نُعرضها في رسالة النجاح لإعلام المستخدم.
  //
  // 🔍 Navigator.pop(context) بعد النجاح:
  //   الرجوع لشاشة تسجيل الدخول.
  //   المستخدم يذهب لبريده للحصول على الرابط.
  // ============================================================
  Future<void> _handleReset() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      try {
        final result = await _authService.sendPasswordReset(_emailController.text);
        final remaining = result['remainingAttempts'] as int;

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'تم إرسال رابط إعادة تعيين كلمة المرور إلى بريدك الإلكتروني ✅'
                '${remaining > 0 ? '\n(متبقي $remaining طلبات)' : ''}',
                style: const TextStyle(fontFamily: 'Tajawal'),
              ),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context); // العودة لشاشة تسجيل الدخول
        }
      } on FirebaseAuthException catch (e) {
        String message = 'حدث خطأ أثناء إرسال الرابط';
        if (e.code == 'user-not-found') {
          message = 'لا يوجد حساب مسجل بهذا البريد الإلكتروني';
        } else if (e.code == 'too-many-requests') {
          message = e.message ?? 'طلبات سريعة جداً، يرجى الانتظار قليلاً.';
        } else if (e.code == 'reset-rate-limited') {
          message = e.message ?? 'تجاوزت الحد المسموح لطلبات الاستعادة.';
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(message, style: const TextStyle(fontFamily: 'Tajawal')), backgroundColor: Colors.red),
          );
        }
        _checkResetRateLimit(); // تحديث حالة الواجهة بعد الخطأ
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  // _buildTextField — نفس نمط Login/SignUp
  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    String? Function(String?)? validator,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tColor = isDark ? Colors.white : Colors.black87;
    final hintColor = isDark ? Colors.white60 : Colors.black45;
    final borderColor = isDark ? Colors.white24 : Colors.grey[300]!;

    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.emailAddress,
      style: TextStyle(color: tColor, fontFamily: 'Tajawal', fontSize: 16),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: hintColor, fontFamily: 'Tajawal', fontSize: 15),
        prefixIcon: Icon(icon, color: AppColors.primary),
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

  // ============================================================
  // BLOCK 4: _buildRateLimitWarning() — تنبيه Rate Limiting
  //
  // 🔍 SizedBox.shrink():
  //   Widget فارغ بحجم صفر.
  //   يُستخدم عندما لا نريد إظهار شيء لكن نحتاج Widget.
  //   أفضل من return null لأن Widget لا يمكن أن يكون null.
  //
  // 🔍 التصميم التكيفي:
  //   أحمر → مقيَّد (تجاوز الحد)
  //   برتقالي → تحذير (اقتراب من الحد)
  // ============================================================
  Widget _buildRateLimitWarning() {
    // لا نعرض شيئاً إذا لا توجد مشكلة
    if (_rateLimitMessage == null && _remainingResetAttempts >= 3) {
      return const SizedBox.shrink(); // Widget فارغ بحجم صفر
    }

    final bool isLocked = _isResetLimited;
    final Color bgColor = isLocked ? Colors.red.withOpacity(0.1) : Colors.orange.withOpacity(0.1);
    final Color borderClr = isLocked ? Colors.red.withOpacity(0.3) : Colors.orange.withOpacity(0.3);
    final Color textClr = isLocked ? Colors.red : Colors.orange;
    final IconData icon = isLocked ? Icons.timer_off_outlined : Icons.info_outline_rounded;

    final String message = isLocked
        ? _rateLimitMessage!                           // العد التنازلي
        : 'متبقي لديك $_remainingResetAttempts طلبات استعادة'; // تحذير

    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: borderClr),
      ),
      child: Row(
        children: [
          Icon(icon, color: textClr, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(message, style: TextStyle(color: textClr, fontFamily: 'Tajawal', fontSize: 13, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF121212) : Colors.white;
    final textColor = isDark ? Colors.white : AppColors.primary;
    final subtitleColor = isDark ? Colors.white60 : Colors.grey[700];

    return Scaffold(
      backgroundColor: bgColor,
      body: Stack(
        children: [
          // صورة الخلفية مع Gradient
          Container(
            height: size.height * 0.5,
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

          // المحتوى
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
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // زر الرجوع
                        Align(
                          alignment: Alignment.centerRight,
                          child: IconButton(
                            icon: Icon(Icons.arrow_back_ios_new_rounded, color: textColor),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ),

                        // أيقونة القفل
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.primary.withOpacity(0.1),
                            border: Border.all(color: AppColors.primary.withOpacity(0.2), width: 1.5),
                          ),
                          child: const Icon(Icons.lock_reset_rounded, size: 50, color: AppColors.primary),
                        ),
                        const SizedBox(height: 25),

                        Text('نسيت كلمة المرور؟',
                          style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: textColor, fontFamily: 'Tajawal'),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'أدخل بريدك الإلكتروني وسنرسل لك\nرابطاً لتعيين كلمة مرور جديدة.',
                          style: TextStyle(fontSize: 15, color: subtitleColor, fontFamily: 'Tajawal', height: 1.5),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 40),

                        // كارت الإدخال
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
                                hint: 'البريد الإلكتروني',
                                icon: Icons.email_outlined,
                                validator: (value) => InputValidators.validateEmail(value, context),
                              ),

                              const SizedBox(height: 20),

                              // تنبيه Rate Limiting (يظهر عند الاقتراب من الحد)
                              _buildRateLimitWarning(),

                              const SizedBox(height: 10),

                              // زر الإرسال (معطَّل إذا كان محدوداً)
                              SizedBox(
                                width: double.infinity, height: 55,
                                child: ElevatedButton(
                                  onPressed: (_isLoading || _isResetLimited) ? null : _handleReset,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                                    elevation: 0,
                                    disabledBackgroundColor: Colors.grey[400], // لون رمادي عند التعطيل
                                  ),
                                  child: _isLoading
                                      ? const CircularProgressIndicator(color: Colors.white)
                                      : Text(
                                          _isResetLimited ? 'محدود مؤقتاً' : 'إرسال الرابط', // نص الزر يتغير
                                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Tajawal'),
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 30),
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
