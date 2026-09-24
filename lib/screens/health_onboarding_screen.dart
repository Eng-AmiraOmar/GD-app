// ============================================================
// الملف: screens/health_onboarding_screen.dart
// الوظيفة: استبيان لجمع بيانات المستخدم الصحية الأولية
// المكانة: Screen Layer — شاشة إعداد الملف الصحي (Onboarding)
//
// 🎯 ما الذي يفعله هذا الملف؟
//   1. يعرض استبياناً مقسماً على عدة صفحات (PageView).
//   2. يجمع بيانات (الوزن، الطول، الأهداف، الحالة الصحية، الأعراض).
//   3. يرسل هذه البيانات إلى HealthProvider لحفظها وحساب السعرات والماء.
//   4. يُستخدم كخطوة أولى للمستخدم الجديد، ويمكن الرجوع إليه لتعديل البيانات.
//
// 🔍 تصميم هذه الشاشة:
//   تستخدم PageView للتنقل بين الأسئلة بسلاسة.
//   تستخدم TextEditingController للحقول النصية.
// ============================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/health_provider.dart';

class HealthOnboardingScreen extends StatefulWidget {
  const HealthOnboardingScreen({super.key});

  @override
  State<HealthOnboardingScreen> createState() => _HealthOnboardingScreenState();
}

class _HealthOnboardingScreenState extends State<HealthOnboardingScreen> {
  // ============================================================
  // BLOCK 1: المتغيرات وإعداد الصفحات
  //
  // 🔍 PageController: يتحكم في التمرير بين صفحات الاستبيان.
  // 🔍 _currentPage: يتتبع رقم الصفحة الحالية لتحديث شريط التقدم.
  // ============================================================
  final PageController _pageController = PageController();
  int _currentPage = 0;
  final int _totalPages = 5;

  // Controllers للبيانات النصية (الوزن، الطول، العمر، إلخ)
  final TextEditingController _weightController = TextEditingController();
  final TextEditingController _targetWeightController = TextEditingController();
  final TextEditingController _heightController = TextEditingController();
  final TextEditingController _medicationsController = TextEditingController();
  final TextEditingController _otherConditionController = TextEditingController();
  final TextEditingController _ageController = TextEditingController();
  
  // المتغيرات لحفظ الاختيارات من القوائم
  String _selectedGoal = 'الحفاظ على الوزن';
  String _selectedCondition = 'أخرى';
  String _selectedSeverity = 'متوسطة';
  String _selectedGender = 'ذكر';
  bool _hasFamilyHistory = false;
  bool _isLoading = false;

  // خيارات الأهداف
  final List<Map<String, dynamic>> _goals = [
    {'title': 'إنقاص الوزن', 'icon': Icons.trending_down, 'color': Colors.blue},
    {'title': 'الحفاظ على الوزن', 'icon': Icons.monitor_weight, 'color': Colors.green},
    {'title': 'زيادة الوزن', 'icon': Icons.trending_up, 'color': Colors.orange},
  ];

  // خيارات الحالات الصحية
  final List<String> _conditions = [
    'ارتجاع المريء (GERD)',
    'القولون العصبي (IBS)',
    'حساسية الجلوتين',
    'حساسية اللاكتوز',
    'قرحة المعدة',
    'أخرى'
  ];
  
  // خيارات الأعراض والمثيرات (Multi-select)
  final List<String> _allSymptoms = ['ألم معدة', 'انتفاخ', 'حموضة', 'غثيان', 'إسهال', 'إمساك'];
  final List<String> _selectedSymptoms = [];
  
  final List<String> _allTriggers = ['دهون', 'توابل', 'كافيين', 'بقوليات', 'حمضيات', 'حليب'];
  final List<String> _selectedTriggers = [];

  // ============================================================
  // BLOCK 2: initState() — تهيئة الشاشة
  //
  // 🔍 جلب البيانات السابقة:
  //   إذا كان المستخدم قد أعد ملفه مسبقاً (isProfileSetup)،
  //   نقوم بجلب البيانات من Provider وتعبئة الحقول بها ليتسنى له تعديلها.
  // ============================================================
  @override
  void initState() {
    super.initState();
    final health = Provider.of<HealthProvider>(context, listen: false);
    if (health.isProfileSetup) {
      _selectedCondition = _conditions.contains(health.condition) ? health.condition : 'أخرى';
      _otherConditionController.text = health.otherCondition;
      _selectedSymptoms.addAll(health.symptoms);
      _selectedSeverity = health.severity;
      _selectedTriggers.addAll(health.triggers);
      _medicationsController.text = health.medications;
      _hasFamilyHistory = health.hasFamilyHistory;
      
      _weightController.text = health.weight > 0 ? health.weight.toString() : '';
      _heightController.text = health.height > 0 ? health.height.toString() : '';
      _targetWeightController.text = health.targetWeight > 0 ? health.targetWeight.toString() : '';
      _selectedGoal = health.goal;
      _ageController.text = health.age > 0 ? health.age.toString() : '';
      _selectedGender = health.gender;
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _weightController.dispose();
    _targetWeightController.dispose();
    _heightController.dispose();
    _medicationsController.dispose();
    _otherConditionController.dispose();
    _ageController.dispose();
    super.dispose();
  }

  // ============================================================
  // BLOCK 3: وظائف التنقل (Next / Previous)
  //
  // 🔍 التحقق قبل الانتقال (Validation):
  //   لا يسمح بالانتقال للصفحة التالية إذا لم يُدخل الوزن أو الطول (في الصفحة الأولى).
  // ============================================================
  void _nextPage() {
    if (_currentPage < _totalPages - 1) {
      // تحقق أساسي
      if (_currentPage == 0 && (_weightController.text.isEmpty || _heightController.text.isEmpty)) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('يرجى إدخال الوزن والطول للمتابعة')));
        return;
      }
      if (_currentPage == 1 && _ageController.text.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('يرجى إدخال العمر للمتابعة')));
        return;
      }

      // تمرير للصفحة التالية وأنيميشن
      _pageController.nextPage(duration: const Duration(milliseconds: 400), curve: Curves.easeInOut);
    } else {
      // إذا كانت آخر صفحة، قم بحفظ البيانات
      _saveProfile();
    }
  }

  void _previousPage() {
    if (_currentPage > 0) {
      _pageController.previousPage(duration: const Duration(milliseconds: 400), curve: Curves.easeInOut);
    } else {
      Navigator.pop(context); // إذا كان في الصفحة الأولى، ارجع للشاشة السابقة
    }
  }

  // ============================================================
  // BLOCK 4: _saveProfile() — حفظ البيانات
  //
  // 🔍 إرسال البيانات للـ Provider:
  //   يتم استدعاء setupProfile و updateMedicalProfile لحفظ البيانات
  //   وإجراء الحسابات المطلوبة (السعرات والماء).
  // ============================================================
  void _saveProfile() async {
    setState(() => _isLoading = true);

    try {
      final weight = double.parse(_weightController.text);
      final height = double.parse(_heightController.text);
      final targetWeight = double.tryParse(_targetWeightController.text) ?? weight;
      final age = int.tryParse(_ageController.text) ?? 25;

      final healthProvider = Provider.of<HealthProvider>(context, listen: false);
      
      // حفظ بيانات الجسم الأساسية
      await healthProvider.setupProfile(
        weight: weight,
        height: height,
        goal: _selectedGoal,
        targetWeight: targetWeight,
        age: age,
        gender: _selectedGender,
      );

      // حفظ البيانات الطبية
      await healthProvider.updateMedicalProfile(
        condition: _selectedCondition,
        otherCondition: _otherConditionController.text,
        symptoms: _selectedSymptoms,
        severity: _selectedSeverity,
        triggers: _selectedTriggers,
        medications: _medicationsController.text,
        discoveryDate: DateTime.now().toString(),
        hasFamilyHistory: _hasFamilyHistory,
      );

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم تحديث ملفك الصحي بنجاح! ✅', style: TextStyle(fontFamily: 'Tajawal')),
            backgroundColor: Color(0xFF1E6F5C),
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ============================================================
  // BLOCK 5: بناء الواجهة (build)
  //
  // 🔍 يتكون من:
  //   - _buildHeader: الشريط العلوي (شريط التقدم وزر الرجوع)
  //   - PageView: المحتوى (يتنقل بين الـ 5 خطوات)
  //   - _buildBottomControls: الزر السفلي (التالي / حفظ)
  // ============================================================
  @override
  Widget build(BuildContext context) {
    const kPrimaryColor = Color(0xFF1E6F5C);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F0F0F) : const Color(0xFFF8F9FA),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(kPrimaryColor),
            
            // محتوى الاستبيان
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(), // منع التمرير باللمس (يجب الضغط على الزر)
                onPageChanged: (int page) => setState(() => _currentPage = page),
                children: [
                  _buildStep1Biometrics(kPrimaryColor, isDark),
                  _buildStep2Goal(kPrimaryColor, isDark),
                  _buildStep3Condition(kPrimaryColor, isDark),
                  _buildStep4Symptoms(kPrimaryColor, isDark),
                  _buildStep5Medications(kPrimaryColor, isDark),
                ],
              ),
            ),
            
            _buildBottomControls(kPrimaryColor),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // BLOCK 6: بناء أجزاء الشاشة الفرعية
  //
  // 🔍 _buildHeader: يرسم شريط التقدم الخطي (LinearProgressIndicator)
  // 🔍 _buildStepX: كل دالة تبني شاشة من الشاشات الخمس للاستبيان
  // ============================================================
  Widget _buildHeader(Color kPrimaryColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: _previousPage,
                icon: const Icon(Icons.arrow_back_ios_new_rounded),
                color: Colors.grey[600],
              ),
              const Text(
                'الملف الصحي',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, fontFamily: 'Tajawal'),
              ),
              const SizedBox(width: 40), 
            ],
          ),
          const SizedBox(height: 20),
          // شريط التقدم
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: (_currentPage + 1) / _totalPages,
              backgroundColor: Colors.grey.withOpacity(0.2),
              valueColor: AlwaysStoppedAnimation<Color>(kPrimaryColor),
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'خطوة ${_currentPage + 1} من $_totalPages',
            style: TextStyle(color: Colors.grey[600], fontSize: 13, fontFamily: 'Tajawal'),
          ),
        ],
      ),
    );
  }

  // زر (التالي / حفظ) السفلي
  Widget _buildBottomControls(Color kPrimaryColor) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            offset: const Offset(0, -4),
            blurRadius: 10,
          )
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          height: 55,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _nextPage,
            style: ElevatedButton.styleFrom(
              backgroundColor: kPrimaryColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              elevation: 2,
            ),
            child: _isLoading
                ? const CircularProgressIndicator(color: Colors.white)
                : Text(
                    _currentPage == _totalPages - 1 ? 'حفظ والبدء 🚀' : 'التالي',
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Tajawal'),
                  ),
          ),
        ),
      ),
    );
  }

  // الخطوة 1: القياسات
  Widget _buildStep1Biometrics(Color primary, bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStepTitle('ما هي قياساتك الحالية؟', 'نحتاج هذه البيانات لحساب السعرات الحرارية والماء بدقة.'),
          const SizedBox(height: 30),
          _buildModernInput('الوزن الحالي (كجم)', Icons.monitor_weight_outlined, _weightController, isDark),
          const SizedBox(height: 20),
          _buildModernInput('الطول (سم)', Icons.height_rounded, _heightController, isDark),
          const SizedBox(height: 20),
          _buildModernInput('الوزن المستهدف (كجم)', Icons.track_changes_rounded, _targetWeightController, isDark),
        ],
      ),
    );
  }

  // الخطوة 2: الأهداف والعمر والجنس
  Widget _buildStep2Goal(Color primary, bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStepTitle('عن نفسك وأهدافك', 'يساعدنا ذلك في تخصيص خطتك.'),
          const SizedBox(height: 30),
          Row(
            children: [
              Expanded(child: _buildModernInput('العمر', Icons.cake_outlined, _ageController, isDark)),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('الجنس', style: TextStyle(color: Colors.grey[600], fontSize: 13, fontFamily: 'Tajawal')),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: isDark ? Colors.grey[800] : Colors.white,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: Colors.grey.withOpacity(0.2)),
                      ),
                      child: Row(
                        children: [
                          Expanded(child: _buildGenderBtn('ذكر', Icons.male, isDark, primary)),
                          Expanded(child: _buildGenderBtn('أنثى', Icons.female, isDark, primary)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 35),
          const Text('ما هو هدفك الأساسي؟', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
          const SizedBox(height: 15),
          ..._goals.map((g) => _buildGoalCard(g, isDark, primary)), // رسم كروت الأهداف
        ],
      ),
    );
  }

  // الخطوة 3: الحالة الصحية (المرض)
  Widget _buildStep3Condition(Color primary, bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStepTitle('الحالة الصحية', 'هل تعاني من أي حالة طبية في الجهاز الهضمي؟'),
          const SizedBox(height: 25),
          Wrap(
            spacing: 12,
            runSpacing: 15,
            children: _conditions.map((c) => _buildConditionCard(c, isDark, primary)).toList(),
          ),
          if (_selectedCondition == 'أخرى') ...[
            const SizedBox(height: 25),
            _buildModernInput('الرجاء تحديد الحالة', Icons.edit_note_rounded, _otherConditionController, isDark),
          ]
        ],
      ),
    );
  }

  // الخطوة 4: الأعراض والمثيرات (Multi-Select)
  Widget _buildStep4Symptoms(Color primary, bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStepTitle('الأعراض والمثيرات', 'ما الذي يزعجك عادةً؟'),
          const SizedBox(height: 25),
          const Text('الأعراض الشائعة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 12),
          // Wrap لعرض العناصر بجانب بعضها والنزول للسطر التالي إذا لم تكفِ المساحة
          Wrap(
            spacing: 10, runSpacing: 10,
            children: _allSymptoms.map((s) => _buildMultiSelectChip(s, _selectedSymptoms, primary, isDark)).toList(),
          ),
          const SizedBox(height: 30),
          const Text('الأطعمة المسببة للأعراض (المثيرات)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10, runSpacing: 10,
            children: _allTriggers.map((t) => _buildMultiSelectChip(t, _selectedTriggers, Colors.redAccent, isDark)).toList(),
          ),
          const SizedBox(height: 30),
          const Text('مدى شدة الأعراض عادةً', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 12),
          Row(
            children: ['بسيطة', 'متوسطة', 'شديدة'].map((s) => Expanded(
              child: _buildSeverityBtn(s, isDark, Colors.orange),
            )).toList(),
          )
        ],
      ),
    );
  }

  // الخطوة 5: الأدوية والتاريخ العائلي
  Widget _buildStep5Medications(Color primary, bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStepTitle('الأدوية والتاريخ العائلي', 'معلومات إضافية لمساعدتك بشكل أفضل.'),
          const SizedBox(height: 30),
          _buildModernInput('تفاصيل الأدوية والكميات والمواعيد (إن وجدت)', Icons.medication_liquid_rounded, _medicationsController, isDark, maxLines: 4),
          const SizedBox(height: 30),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isDark ? Colors.grey[800] : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.grey.withOpacity(0.2)),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10)],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: primary.withOpacity(0.1), shape: BoxShape.circle),
                  child: Icon(Icons.family_restroom, color: primary),
                ),
                const SizedBox(width: 15),
                const Expanded(
                  child: Text('هل يوجد تاريخ عائلي لأمراض الجهاز الهضمي؟', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                ),
                Switch(
                  value: _hasFamilyHistory,
                  activeColor: primary,
                  onChanged: (val) => setState(() => _hasFamilyHistory = val),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  // ============================================================
  // BLOCK 7: Widgets فرعية (مساعدة في بناء الشاشات)
  // ============================================================

  Widget _buildStepTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
        const SizedBox(height: 8),
        Text(subtitle, style: TextStyle(fontSize: 14, color: Colors.grey[600], fontFamily: 'Tajawal', height: 1.4)),
      ],
    );
  }

  Widget _buildModernInput(String label, IconData icon, TextEditingController controller, bool isDark, {int? maxLines = 1}) {
    // تحديد نوع لوحة المفاتيح بناءً على التسمية
    final isText = label.contains('أدوية') || label.contains('دواء') || label.contains('حالة') || label.contains('الأدوية');
    return TextField(
      controller: controller,
      keyboardType: isText ? TextInputType.multiline : TextInputType.number,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: Colors.grey[500]),
        filled: true,
        fillColor: isDark ? Colors.grey[800] : Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: Color(0xFF1E6F5C))),
        contentPadding: const EdgeInsets.symmetric(vertical: 18),
      ),
    );
  }

  Widget _buildGenderBtn(String title, IconData icon, bool isDark, Color primary) {
    final isSelected = _selectedGender == title;
    return GestureDetector(
      onTap: () => setState(() => _selectedGender = title),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: isSelected ? primary.withOpacity(0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Column(
          children: [
            Icon(icon, color: isSelected ? primary : Colors.grey),
            const SizedBox(height: 4),
            Text(title, style: TextStyle(color: isSelected ? primary : Colors.grey, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildGoalCard(Map<String, dynamic> goal, bool isDark, Color primary) {
    final isSelected = _selectedGoal == goal['title'];
    return GestureDetector(
      onTap: () => setState(() => _selectedGoal = goal['title']),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: isDark ? Colors.grey[800] : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isSelected ? primary : Colors.grey.withOpacity(0.2), width: isSelected ? 2 : 1),
          boxShadow: isSelected ? [BoxShadow(color: primary.withOpacity(0.15), blurRadius: 10, offset: const Offset(0, 4))] : [],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: goal['color'].withOpacity(0.1), shape: BoxShape.circle),
              child: Icon(goal['icon'], color: goal['color']),
            ),
            const SizedBox(width: 15),
            Text(goal['title'], style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: isSelected ? primary : null)),
            const Spacer(),
            if (isSelected) const Icon(Icons.check_circle_rounded, color: Color(0xFF1E6F5C)),
          ],
        ),
      ),
    );
  }

  Widget _buildConditionCard(String condition, bool isDark, Color primary) {
    final isSelected = _selectedCondition == condition;
    return GestureDetector(
      onTap: () => setState(() => _selectedCondition = condition),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? primary : (isDark ? Colors.grey[800] : Colors.white),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isSelected ? primary : Colors.grey.withOpacity(0.3)),
          boxShadow: isSelected ? [BoxShadow(color: primary.withOpacity(0.3), blurRadius: 8)] : [],
        ),
        child: Text(
          condition,
          style: TextStyle(
            color: isSelected ? Colors.white : (isDark ? Colors.white70 : Colors.black87),
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            fontFamily: 'Tajawal'
          ),
        ),
      ),
    );
  }

  // 🔍 FilterChip: زر يسمح بالاختيار المتعدد (يمكن اختيار أكثر من عرض)
  Widget _buildMultiSelectChip(String text, List<String> list, Color color, bool isDark) {
    final isSelected = list.contains(text);
    return FilterChip(
      label: Text(text),
      labelStyle: TextStyle(color: isSelected ? Colors.white : (isDark ? Colors.white70 : Colors.black87), fontFamily: 'Tajawal'),
      selected: isSelected,
      selectedColor: color,
      checkmarkColor: Colors.white,
      backgroundColor: isDark ? Colors.grey[800] : Colors.grey[200],
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: const BorderSide(color: Colors.transparent)),
      onSelected: (bool selected) {
        setState(() {
          if (selected) {
            list.add(text); // إضافة للقائمة إذا تم اختياره
          } else {
            list.remove(text); // إزالة من القائمة إذا تم إلغاء اختياره
          }
        });
      },
    );
  }

  Widget _buildSeverityBtn(String severity, bool isDark, Color color) {
    final isSelected = _selectedSeverity == severity;
    return GestureDetector(
      onTap: () => setState(() => _selectedSeverity = severity),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? color : (isDark ? Colors.grey[800] : Colors.grey[200]),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          severity,
          style: TextStyle(
            color: isSelected ? Colors.white : (isDark ? Colors.white70 : Colors.black87),
            fontWeight: FontWeight.bold,
            fontFamily: 'Tajawal'
          ),
        ),
      ),
    );
  }
}
