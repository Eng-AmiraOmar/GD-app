// ============================================================
// : screens/profile_screen.dart
// :     
// : Screen Layer     
//
//      
//   1.    (     ).
//   2.     (   ).
//   3.       ImgBB   Firebase.
//   4.       (     ).
//   5.    .
//
//    :
//    CustomScrollView         ( )   HealthProvider.
// ============================================================
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'food_diary_screen.dart';
import 'symptoms_screen.dart';
import 'package:dawaey/screens/symptoms_screen.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../providers/theme_provider.dart';
import '../providers/health_provider.dart';
import '../services/notification_service.dart';
import '../services/pdf_service.dart';
import 'health_onboarding_screen.dart';
import 'health_dashboard_screen.dart';
import 'privacy_policy_screen.dart';
import '../l10n/app_localizations.dart';
import '../app_config.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _notificationsEnabled = true;
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _imageController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _dobController = TextEditingController();
  bool _isUploadingImage = false;

  String _savedPhone = '';
  String _savedDob = '';

  static const kPrimaryColor = Color(0xFF1E6F5C);
  static const kAccentColor = Color(0xFF29A073);

  @override
  void initState() {
    super.initState();
    _loadExtraProfileData();
  }

  static const String imgbbApiKey = AppConfig.imgbbApiKey;

  String? _validateLibyanPhone(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final cleaned = value.trim();
    final regex = RegExp(r'^09[12]\d{7}$');
    if (!regex.hasMatch(cleaned)) {
      return 'رقم غير صحيح. مثال: 0910000000';
    }
    return null;
  }

  Future<void> _pickAndUploadImage(ImageSource source, StateSetter setModalState) async {
    final picker = ImagePicker();
    try {
      final pickedFile = await picker.pickImage(source: source, imageQuality: 70);
      if (pickedFile == null) return;
      setModalState(() => _isUploadingImage = true);

      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final fileBytes = await pickedFile.readAsBytes();
      final base64Image = base64Encode(fileBytes);

      final response = await http.post(
        Uri.parse('https://api.imgbb.com/1/upload'),
        body: {'key': imgbbApiKey, 'image': base64Image},
      ).timeout(const Duration(seconds: 15));

      final jsonResponse = jsonDecode(response.body);
      if (response.statusCode == 200 && jsonResponse['success'] == true) {
        final downloadUrl = jsonResponse['data']['url'];
        await user.updatePhotoURL(downloadUrl);
        await user.reload();
        _imageController.text = downloadUrl;
        if (mounted) {
          setModalState(() => _isUploadingImage = false);
          setState(() {});
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تم تحديث الصورة ✅'), backgroundColor: kPrimaryColor));
        }
      }
    } catch (e) {
      if (mounted) {
        setModalState(() => _isUploadingImage = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('شل رع الصورة، تحقق من اتصالك')));
      }
    }
  }

  void _showImagePickerSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        ),
        padding: const EdgeInsets.only(left: 25, right: 25, top: 15, bottom: 40),
        child: StatefulBuilder(
          builder: (context, setModalState) => _isUploadingImage
            ? const SizedBox(
                height: 150,
                child: Center(child: CircularProgressIndicator(color: kPrimaryColor)),
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(width: 50, height: 5,
                    decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10))),
                  const SizedBox(height: 20),
                  const Text('تغيير الصورة الشخصية',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20, fontFamily: 'Tajawal', color: kPrimaryColor)),
                  const SizedBox(height: 25),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildUploadButton(Icons.camera_alt_rounded, 'الكاميرا',
                        () => _pickAndUploadImage(ImageSource.camera, setModalState)),
                      _buildUploadButton(Icons.photo_library_rounded, 'المعرض',
                        () => _pickAndUploadImage(ImageSource.gallery, setModalState)),
                      _buildUploadButton(Icons.delete_outline_rounded, 'حذ', () async {
                        final user = FirebaseAuth.instance.currentUser;
                        if (user != null) {
                          setModalState(() => _isUploadingImage = true);
                          await user.updatePhotoURL(null);
                          await user.reload();
                          if (mounted) {
                            setState(() {});
                            Navigator.pop(context);
                          }
                        }
                      }, isDanger: true),
                    ],
                  ),
                ],
              ),
        ),
      ),
    );
  }

  void _showEditProfileSheet() {
    final user = FirebaseAuth.instance.currentUser;
    _nameController.text = user?.displayName ?? '';
    _loadExtraProfileData();
    final GlobalKey<FormState> formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        ),
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 25, right: 25, top: 15,
        ),
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(width: 50, height: 5,
                  decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10))),
                const SizedBox(height: 20),
                const Text('تعديل البيانات الشخصية',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20, fontFamily: 'Tajawal', color: kPrimaryColor)),
                const SizedBox(height: 25),

                const SizedBox(height: 25),
                TextFormField(
                  controller: _nameController,
                  validator: (v) => (v == null || v.trim().length < 3) ? 'الاسم يجب 3 أحر على الأقل' : null,
                  decoration: _inputDec('الاسم الكامل', Icons.person_rounded),
                ),
                const SizedBox(height: 15),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  validator: _validateLibyanPhone,
                  decoration: _inputDec('رقم الهات (اختياري)', Icons.phone_android_rounded),
                ),
                const SizedBox(height: 15),
                StatefulBuilder(
                  builder: (ctx, setMS) => TextFormField(
                    controller: _dobController,
                    readOnly: true,
                    onTap: () => _pickDOB(setMS),
                    decoration: _inputDec('تاريخ الميلاد (اختياري)', Icons.cake_outlined),
                  ),
                ),
                const SizedBox(height: 30),
                SizedBox(
                  width: double.infinity, height: 55,
                  child: ElevatedButton(
                    onPressed: () async {
                      if (formKey.currentState!.validate()) {
                        final user = FirebaseAuth.instance.currentUser;
                        await user?.updateDisplayName(_nameController.text.trim());
                        await user?.reload();
                        if (user != null) {
                          final data = <String, dynamic>{
                            'displayName': _nameController.text.trim(),
                            'updatedAt': FieldValue.serverTimestamp(),
                          };
                          if (_phoneController.text.trim().isNotEmpty) data['phone'] = _phoneController.text.trim();
                          if (_dobController.text.isNotEmpty) data['dateOfBirth'] = _dobController.text;
                          try {
                            await FirebaseFirestore.instance.collection('users').doc(user.uid).set(data, SetOptions(merge: true));
                          } catch (_) {}
                        }
                        if (mounted) {
                          setState(() {});
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('تم تحديث البيانات 🎉'), backgroundColor: kPrimaryColor));
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kPrimaryColor,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
                    child: const Text('حظ التغييرات',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16, fontFamily: 'Tajawal')),
                  ),
                ),
                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDec(String label, IconData icon) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: Colors.grey[600], fontSize: 14, fontFamily: 'Tajawal'),
      prefixIcon: Icon(icon, color: kPrimaryColor),
      filled: true,
      fillColor: isDark ? const Color(0xFF2C2C2C) : Colors.grey[50],
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: kPrimaryColor, width: 1.5)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(color: isDark ? Colors.grey[800]! : Colors.grey[300]!, width: 1)),
      contentPadding: const EdgeInsets.symmetric(vertical: 18),
    );
  }

  Widget _buildUploadButton(IconData icon, String label, VoidCallback onTap, {bool isDanger = false}) {
    final color = isDanger ? Colors.redAccent : kPrimaryColor;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Container(
        width: 100, padding: const EdgeInsets.symmetric(vertical: 15),
        decoration: BoxDecoration(
          color: color.withOpacity(0.05),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: color.withOpacity(0.3), width: 1.5),
        ),
        child: Column(children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 8),
          Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, fontFamily: 'Tajawal', color: color)),
        ]),
      ),
    );
  }

  Future<void> _loadExtraProfileData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      if (doc.exists && mounted) {
        final data = doc.data()!;
        setState(() {
          _savedPhone = data['phone'] ?? '';
          _savedDob = data['dateOfBirth'] ?? '';
          _phoneController.text = _savedPhone;
          _dobController.text = _savedDob;
        });
      }
    } catch (_) {}
  }

  Future<void> _pickDOB(StateSetter setMS) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year - 20),
      firstDate: DateTime(1940),
      lastDate: DateTime(now.year - 5),
      helpText: 'اختر تاريخ الميلاد',
      cancelText: 'إلغاء',
      confirmText: 'تأكيد',
    );
    if (picked != null) {
      final f = '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      setMS(() => _dobController.text = f);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final user = FirebaseAuth.instance.currentUser;
    final health = Provider.of<HealthProvider>(context);
    final theme = Provider.of<ThemeProvider>(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // حساب نسبة الالتزام الصحي
    double healthPct = 0;
    if (health.targetWater > 0 || health.targetCalories > 0) {
      double w = health.targetWater > 0 ? (health.waterIntake / health.targetWater).clamp(0, 1) : 0;
      double c = health.targetCalories > 0 ? (health.caloriesIntake / health.targetCalories).clamp(0, 1) : 0;
      healthPct = ((w + c) / 2 * 100).roundToDouble();
    } else {
      healthPct = 85;
    }

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F0F0F) : const Color(0xFFF4F6F8),
      body: CustomScrollView(
        slivers: [
          // ─── Header ───
          SliverToBoxAdapter(child: _buildHeader(user, isDark, healthPct)),

          // ─── Stats Row ───
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _buildStatsRow(health, isDark),
            ),
          ),

          // ─── Account Management ───
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionTitle('إدارة الحساب'),
                  const SizedBox(height: 10),
                  _buildMenuCard([
                    _menuTile(Icons.person_outline_rounded, 'البيانات الشخصية', 'تحديث معلوماتك الشخصية',
                      () => _showEditProfileSheet()),
                    _menuTile(Icons.health_and_safety_outlined, 'الهد الصحي', 'إدارة هدك وخطتك الغذائية',
                      () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HealthOnboardingScreen()))),
                    _menuTile(Icons.favorite_outline_rounded, 'المضلة', 'الوصات المحوظة',
                      () => Navigator.pushNamed(context, '/favorites')),
                    _menuTile(Icons.settings_outlined, 'الإعدادات', 'الإشعارات والخصوصية واللغة',
                      () => Navigator.pushNamed(context, '/settings'), isLast: true),
                  ], isDark),

                  const SizedBox(height: 20),
                  _sectionTitle('المركز الصحي'),
                  const SizedBox(height: 10),
                  _buildMenuCard([
                    _menuTile(Icons.history_edu_outlined, 'سجل الأعراض', 'تتبع أعراضك الصحية',
                      () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SymptomsScreen()))),
                    _menuTile(Icons.restaurant_outlined, 'مكرة الطعام', 'يومية طعامك ومشروباتك',
                      () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FoodDiaryScreen()))),
                    _menuTile(Icons.bar_chart_rounded, 'لوحة البيانات', 'إحصائيات وتقارير صحية',
                      () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HealthDashboardScreen()))),
                    _menuTile(Icons.picture_as_pdf_outlined, 'تقرير طبي PDF', 'تحميل ملك الصحي',
                      () => PdfService().generateDoctorReport(health), isLast: true),
                  ], isDark),


                  const SizedBox(height: 20),
                  // زر تسجيل الخروج
                  SizedBox(
                    width: double.infinity, height: 54,
                    child: TextButton.icon(
                      onPressed: () => _signOut(context),
                      icon: const Icon(Icons.logout_rounded, color: Colors.redAccent),
                      label: const Text('تسجيل الخروج',
                        style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold,
                          fontFamily: 'Tajawal', fontSize: 15)),
                      style: TextButton.styleFrom(
                        backgroundColor: Colors.redAccent.withOpacity(0.07),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                    ),
                  ),
                  const SizedBox(height: 120),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(User? user, bool isDark, double healthPct) {
    return Container(
      padding: const EdgeInsets.only(top: 60, bottom: 28, left: 20, right: 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E6F5C), Color(0xFF29A073)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
        boxShadow: [BoxShadow(color: kPrimaryColor.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 6))],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: () => Navigator.pushNamed(context, '/settings'),
                icon: const Icon(Icons.settings_outlined, color: Colors.white70, size: 22),
              ),
              const Text('المل الشخصي',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold,
                  fontSize: 18, fontFamily: 'Tajawal')),
              IconButton(
                onPressed: () => Navigator.pushNamed(context, '/notifications'),
                icon: const Icon(Icons.notifications_outlined, color: Colors.white70, size: 22),
              ),
            ],
          ),
            const SizedBox(height: 20),
            GestureDetector(
              onTap: () => _showImagePickerSheet(),
              child: Stack(
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white.withOpacity(0.5), width: 3),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 10, spreadRadius: 2)
                      ],
                    ),
                    child: CircleAvatar(
                      radius: 50,
                      backgroundColor: Colors.white.withOpacity(0.2),
                      backgroundImage: (user?.photoURL != null && user!.photoURL!.isNotEmpty)
                        ? NetworkImage(user.photoURL!) : null,
                      child: (user?.photoURL == null || user!.photoURL!.isEmpty)
                        ? const Icon(Icons.person_rounded, size: 50, color: Colors.white) : null,
                    ),
                  ),
                  Positioned(
                    bottom: 0, right: 0,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 5)
                        ],
                      ),
                      child: const Icon(Icons.camera_alt_rounded, color: kPrimaryColor, size: 18),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 15),
            Text(
              user?.displayName ?? 'المستخدم',
              style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold, fontFamily: 'Tajawal', letterSpacing: 1.0),
            ),
            if (_savedPhone.isNotEmpty || _savedDob.isNotEmpty) ...[
              const SizedBox(height: 5),
              Text(
                _savedPhone.isNotEmpty ? _savedPhone : _savedDob,
                style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 14, fontFamily: 'Tajawal'),
              ),
            ],
          ],
        ),
    );
  }

  Widget _buildStatsRow(HealthProvider health, bool isDark) {
    double hPct = 0;
    if (health.targetWater > 0 || health.targetCalories > 0) {
      double w = health.targetWater > 0 ? (health.waterIntake / health.targetWater).clamp(0, 1) : 0;
      double c = health.targetCalories > 0 ? (health.caloriesIntake / health.targetCalories).clamp(0, 1) : 0;
      hPct = ((w + c) / 2 * 100).roundToDouble();
    } else {
      hPct = 85;
    }

    return Container(
      margin: const EdgeInsets.only(top: 20, bottom: 4),
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          Expanded(child: _statItem('', '${health.level}', 'المستوى', Colors.amber)),
          _divider(),
          Expanded(child: _statItem('🔥', '${health.streakDays}', 'يوم متتالي', Colors.deepOrange)),
          _divider(),
          Expanded(child: _statItem('💚', '${hPct.toInt()}%', 'التزامك', kPrimaryColor)),
          _divider(),
          Expanded(child: _statItem('', '${health.points}', 'نقطة', Colors.purple)),
        ],
      ),
    );
  }

  Widget _statItem(String emoji, String value, String label, Color color) {
    return Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 22)),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: color, fontFamily: 'Tajawal')),
        Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey, fontFamily: 'Tajawal')),
      ],
    );
  }

  Widget _divider() => Container(height: 40, width: 1, color: Colors.grey.withOpacity(0.2));

  Widget _sectionTitle(String title) {
    return Text(title,
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.grey,
        letterSpacing: 0.5, fontFamily: 'Tajawal'));
  }

  Widget _buildMenuCard(List<Widget> tiles, bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 3))],
      ),
      child: Column(children: tiles),
    );
  }

  Widget _menuTile(IconData icon, String title, String subtitle, VoidCallback onTap, {bool isLast = false}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      children: [
        ListTile(
          onTap: onTap,
          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
          leading: Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: kPrimaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: kPrimaryColor, size: 20),
          ),
          title: Text(title,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, fontFamily: 'Tajawal')),
          subtitle: Text(subtitle,
            style: TextStyle(fontSize: 11, color: Colors.grey[500], fontFamily: 'Tajawal')),
          trailing: Icon(Icons.chevron_left_rounded, color: Colors.grey[400], size: 20),
        ),
        if (!isLast)
          Divider(height: 1, indent: 70, endIndent: 18,
            color: isDark ? Colors.white10 : Colors.grey[100]),
      ],
    );
  }

  Widget _menuTileSwitch(IconData icon, String title, bool value, ValueChanged<bool> onChanged, {bool isLast = false}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      children: [
        SwitchListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 2),
          secondary: Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: kPrimaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: kPrimaryColor, size: 20),
          ),
          title: Text(title,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, fontFamily: 'Tajawal')),
          value: value,
          onChanged: onChanged,
          activeColor: kPrimaryColor,
          dense: true,
        ),
        if (!isLast)
          Divider(height: 1, indent: 70, endIndent: 18,
            color: isDark ? Colors.white10 : Colors.grey[100]),
      ],
    );
  }

  Future<void> _signOut(BuildContext context) async {
    final bool? confirm = await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('تسجيل الخروج', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
        content: const Text('هل أنت متأكد من رغبتك ي الخروج؟', style: TextStyle(fontFamily: 'Tajawal')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.pop(ctx, true),
            child: const Text('تأكيد', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirm == true) {
      await FirebaseAuth.instance.signOut();
      if (mounted) Navigator.pushReplacementNamed(context, '/login');
    }
  }
}
