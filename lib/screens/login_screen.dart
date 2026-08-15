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

class _LoginScreenState extends State<LoginScreen> with SingleTickerProviderStateMixin {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _isPasswordVisible = false;

  final _authService = AuthService();
  final _securityService = AuthSecurityService();
  String? _securityMessage;
  bool _isLockedOut = false;

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000));
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _animationController, curve: Curves.easeIn));
    _animationController.forward();
    _checkLockout();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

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
            _securityMessage = null;
          }
        });
      }
    }
  }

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
        String message = e.message ?? 'حدث خطأ غير متوقع';
        if (e.code == 'invalid-credential' || e.code == 'wrong-password' || e.code == 'user-not-found') {
          message = 'البريد الإلكتروني أو كلمة المرور غير صحيحة.';
        } else if (e.code == 'account-locked') {
          message = e.message!;
        } else if (e.code == 'too-many-requests') {
          message = e.message!;
        }
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(message, style: const TextStyle(fontFamily: 'Tajawal')),
            backgroundColor: Colors.red,
          ));
        }
        _checkLockout();
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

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
      obscureText: isPassword && !_isPasswordVisible,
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
          // 1. صورة الخلفية الباهتة تتلاشى للون الخلفية
          Container(
            height: size.height * 0.6,
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage('assets/images/healthy_food_faded.jpg'),
                fit: BoxFit.cover,
              ),
            ),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withAlpha(20),
                    bgColor,
                  ],
                ),
              ),
            ),
          ),

          // 2. المحتوى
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
                        // أيقونة التطبيق الجديدة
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
                        
                        Text(
                          l10n.welcomeBack,
                          style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: textColor, fontFamily: 'Tajawal'),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'سجل دخولك لمتابعة رحلتك الصحية',
                          style: TextStyle(fontSize: 16, color: subtitleColor, fontFamily: 'Tajawal'),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 15),

                        // مؤشر الأمان الآمن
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

                        // كارت الحقول
                        Container(
                          padding: const EdgeInsets.all(25),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                            borderRadius: BorderRadius.circular(30),
                            boxShadow: [
                              BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20, offset: const Offset(0, 10))
                            ],
                            border: Border.all(color: isDark ? Colors.white10 : Colors.grey[200]!, width: 1.5),
                          ),
                          child: Column(
                            children: [
                              _buildTextField(
                                controller: _emailController,
                                hint: l10n.email,
                                icon: Icons.email_outlined,
                                validator: (value) => InputValidators.validateEmail(value, context),
                              ),
                              const SizedBox(height: 20),
                              
                              _buildTextField(
                                controller: _passwordController,
                                hint: l10n.password,
                                icon: Icons.lock_outline_rounded,
                                isPassword: true,
                                suffixIcon: IconButton(
                                  icon: Icon(_isPasswordVisible ? Icons.visibility_rounded : Icons.visibility_off_rounded, color: AppColors.primary),
                                  onPressed: () => setState(() => _isPasswordVisible = !_isPasswordVisible),
                                ),
                                validator: (value) => (value == null || value.isEmpty) ? 'الرجاء إدخال كلمة المرور' : null,
                              ),
                              const SizedBox(height: 10),
                              
                              Align(
                                alignment: Alignment.centerLeft,
                                child: TextButton(
                                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const ForgotPasswordScreen())),
                                  child: Text('نسيت كلمة المرور؟', style: TextStyle(color: subtitleColor, fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
                                ),
                              ),

                              // عرض تنبيهات الأمان (قفل الحساب أو المحاولات المتبقية)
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
                              
                              SizedBox(
                                width: double.infinity,
                                height: 55,
                                child: ElevatedButton(
                                  onPressed: _isLoading || _isLockedOut ? null : _handleLogin,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                                    elevation: 0,
                                  ),
                                  child: _isLoading
                                      ? const CircularProgressIndicator(color: Colors.white)
                                      : Text(l10n.login, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
                                ),
                              ),

                              // خط فاصل للدخول الآمن
                              const SizedBox(height: 20),
                              Row(
                                children: [
                                  Expanded(child: Divider(color: isDark ? Colors.white12 : Colors.grey[300])),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 10),
                                    child: Text(
                                      'أو سجل دخولك عبر',
                                      style: TextStyle(color: subtitleColor, fontSize: 13, fontFamily: 'Tajawal'),
                                    ),
                                  ),
                                  Expanded(child: Divider(color: isDark ? Colors.white12 : Colors.grey[300])),
                                ],
                              ),
                              const SizedBox(height: 15),

                              // زر تسجيل الدخول الموثوق بـ Google
                              SizedBox(
                                width: double.infinity,
                                height: 55,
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