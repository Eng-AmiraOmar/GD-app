// ============================================================
// الملف: screens/medications_screen.dart
// الوظيفة: شاشة لإدارة جدول الأدوية مع التنبيهات
// المكانة: Screen Layer — قسم الصحة الشخصية
//
// 🎯 ما الذي يفعله هذا الملف؟
//   1. يعرض قائمة بالأدوية المجدولة المخزنة في HealthProvider.
//   2. يسمح بإضافة دواء جديد (الاسم، الجرعة، وقت التذكير).
//   3. يسمح بتعديل دواء موجود.
//   4. يسمح بحذف دواء.
//
// 🔍 تصميم هذه الشاشة:
//   تعتمد على State Management عبر Provider (HealthProvider) لجلب وتخزين الأدوية.
// ============================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/health_provider.dart';
import '../widgets/custom_back_button.dart';

class MedicationsScreen extends StatefulWidget {
  const MedicationsScreen({super.key});

  @override
  State<MedicationsScreen> createState() => _MedicationsScreenState();
}

class _MedicationsScreenState extends State<MedicationsScreen> {
  // ============================================================
  // BLOCK 1: _showAddMedicationSheet() — ورقة سفلية للإضافة والتعديل
  //
  // 🔍 existingMed:
  //   إذا كانت null، فهذا يعني "إضافة دواء جديد".
  //   إذا كانت تحتوي على بيانات، فهذا يعني "تعديل دواء موجود".
  //
  // 🔍 StatefulBuilder:
  //   يُستخدم لكي نتمكن من استخدام setState داخل الـ BottomSheet.
  //   لأن الـ BottomSheet لها سياق وبناء خاص بها منفصل عن الشاشة الأصلية.
  // ============================================================
  void _showAddMedicationSheet(BuildContext context, {Map<String, dynamic>? existingMed, int? index}) {
    // تجهيز الحقول بالبيانات الحالية إذا كان تعديلاً
    final nameController = TextEditingController(text: existingMed?['name'] ?? '');
    final doseController = TextEditingController(text: existingMed?['dose'] ?? '');
    TimeOfDay selectedTime = TimeOfDay.now();

    // استخراج الوقت الحالي إذا كان تعديلاً
    if (existingMed != null && existingMed['time'] != null) {
      final parts = existingMed['time'].toString().split(':');
      if (parts.length == 2) {
        selectedTime = TimeOfDay(
          hour: int.tryParse(parts[0]) ?? 8,
          minute: int.tryParse(parts[1]) ?? 0,
        );
      }
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true, // للسماح للورقة بأخذ مساحة أكبر عند ظهور لوحة المفاتيح
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder( // للسماح بتحديث الـ UI داخل الورقة السفلية فقط
          builder: (ctx, setStateSheet) {
            final isDark = Theme.of(context).brightness == Brightness.dark;
            const kPrimaryColor = Color(0xFF1E6F5C);
            
            return Container(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom, // رفع المحتوى فوق الكيبورد
              ),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(25),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      existingMed == null ? 'إضافة دواء جديد 💊' : 'تعديل الدواء ✏️',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, fontFamily: 'Tajawal'),
                    ),
                    const SizedBox(height: 20),
                    // حقل اسم الدواء
                    TextField(
                      controller: nameController,
                      decoration: InputDecoration(
                        labelText: 'اسم الدواء',
                        prefixIcon: const Icon(Icons.medication_liquid_rounded),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                      ),
                    ),
                    const SizedBox(height: 15),
                    // حقل الجرعة
                    TextField(
                      controller: doseController,
                      decoration: InputDecoration(
                        labelText: 'الجرعة (مثال: حبة واحدة، 5 مل)',
                        prefixIcon: const Icon(Icons.scale_rounded),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text('وقت التذكير ⏰', style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Tajawal', fontSize: 16)),
                    const SizedBox(height: 10),
                    // زر اختيار الوقت
                    InkWell(
                      onTap: () async {
                        // إظهار منتقي الوقت الافتراضي في فلاتر
                        final TimeOfDay? picked = await showTimePicker(
                          context: context,
                          initialTime: selectedTime,
                        );
                        if (picked != null) {
                          setStateSheet(() => selectedTime = picked); // تحديث الوقت داخل الورقة
                        }
                      },
                      borderRadius: BorderRadius.circular(15),
                      child: Container(
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: kPrimaryColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(color: kPrimaryColor.withOpacity(0.3)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.access_time_filled_rounded, color: kPrimaryColor),
                            const SizedBox(width: 10),
                            Text(
                              selectedTime.format(context), // تنسيق الوقت حسب لغة الجهاز
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: kPrimaryColor),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),
                    // زر الحفظ
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kPrimaryColor,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                        ),
                        onPressed: () {
                          // تحقق من الإدخال
                          if (nameController.text.trim().isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الرجاء إدخال اسم الدواء')));
                            return;
                          }

                          // جلب البيانات من Provider
                          final provider = Provider.of<HealthProvider>(context, listen: false);
                          final List<Map<String, dynamic>> currentSchedules = List.from(provider.medicationSchedules);
                          
                          // تنسيق الوقت كـ HH:mm (مثال: 08:30)
                          final String formattedTime = '${selectedTime.hour.toString().padLeft(2, '0')}:${selectedTime.minute.toString().padLeft(2, '0')}';

                          // إنشاء كائن الدواء الجديد
                          final newMed = {
                            'name': nameController.text.trim(),
                            'dose': doseController.text.trim(),
                            'time': formattedTime,
                            'createdAt': DateTime.now().toIso8601String(),
                          };

                          // إضافة أو تعديل
                          if (index != null) {
                            currentSchedules[index] = newMed;
                          } else {
                            currentSchedules.add(newMed);
                          }

                          // تحديث الـ Provider
                          provider.updateMedicationSchedules(currentSchedules);
                          Navigator.pop(ctx); // إغلاق الورقة السفلية
                        },
                        child: const Text('حفظ الإعدادات والتنبيه', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ============================================================
  // BLOCK 2: _deleteMedication() — حذف دواء
  //
  // 🔍 List.from(provider.medicationSchedules):
  //   نأخذ نسخة من القائمة لتعديلها، ثم نُرسل القائمة الجديدة للـ Provider.
  // ============================================================
  void _deleteMedication(int index) {
    final provider = Provider.of<HealthProvider>(context, listen: false);
    final List<Map<String, dynamic>> currentSchedules = List.from(provider.medicationSchedules);
    currentSchedules.removeAt(index);
    provider.updateMedicationSchedules(currentSchedules);
  }

  // ============================================================
  // BLOCK 3: _formatTime() — تنسيق الوقت بصيغة 12 ساعة
  //
  // 🔍 يحول 14:30 إلى 2:30 م
  // ============================================================
  String _formatTime(String time24) {
    final parts = time24.split(':');
    if (parts.length != 2) return time24;
    int h = int.tryParse(parts[0]) ?? 0;
    int m = int.tryParse(parts[1]) ?? 0;
    final String period = h >= 12 ? 'م' : 'ص';
    int displayH = h % 12;
    if (displayH == 0) displayH = 12; // 0 يمثل 12 منتصف الليل أو الظهر
    return '$displayH:${m.toString().padLeft(2, '0')} $period';
  }

  // ============================================================
  // BLOCK 4: build() — واجهة المستخدم الرئيسية
  //
  // 🔍 Consumer<HealthProvider>:
  //   يستمع للتغييرات في HealthProvider لإعادة رسم قائمة الأدوية
  //   عند إضافة أو تعديل أو حذف دواء.
  // ============================================================
  @override
  Widget build(BuildContext context) {
    const kPrimaryColor = Color(0xFF1E6F5C);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      appBar: AppBar(
        leading: const CustomBackButton(),
        title: const Text('جدول الأدوية والتنبيهات', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: Consumer<HealthProvider>(
        builder: (context, provider, child) {
          final meds = provider.medicationSchedules;
          
          // في حال لم يكن هناك أدوية مجدولة
          if (meds.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.medication_rounded, size: 80, color: Colors.grey.withOpacity(0.3)),
                  const SizedBox(height: 20),
                  const Text('لا توجد أدوية مجدولة حالياً', style: TextStyle(fontSize: 18, color: Colors.grey, fontFamily: 'Tajawal')),
                  const SizedBox(height: 10),
                  const Text('أضف دواء ليقوم الهاتف بتذكيرك في الوقت المحدد 🔔', style: TextStyle(fontSize: 14, color: Colors.grey, fontFamily: 'Tajawal')),
                ],
              ),
            );
          }

          // عرض قائمة الأدوية
          return ListView.builder(
            padding: const EdgeInsets.all(15),
            itemCount: meds.length,
            itemBuilder: (context, index) {
              final med = meds[index];
              return Container(
                margin: const EdgeInsets.only(bottom: 15),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 5)),
                  ],
                  border: Border.all(color: kPrimaryColor.withOpacity(0.1)),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  // أيقونة الدواء
                  leading: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: kPrimaryColor.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.vaccines_rounded, color: kPrimaryColor),
                  ),
                  // اسم الدواء
                  title: Text(med['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, fontFamily: 'Tajawal')),
                  // التفاصيل (الجرعة والوقت)
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 5),
                      if (med['dose'] != null && med['dose'].toString().isNotEmpty)
                        Text('الجرعة: ${med['dose']}', style: TextStyle(color: Colors.grey[600], fontSize: 13, fontFamily: 'Tajawal')),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          const Icon(Icons.access_time_rounded, size: 14, color: Colors.orange),
                          const SizedBox(width: 5),
                          Text(_formatTime(med['time'] ?? '08:00'), style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 13)),
                        ],
                      ),
                    ],
                  ),
                  // أزرار التعديل والحذف
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit_rounded, color: Colors.blueGrey),
                        onPressed: () => _showAddMedicationSheet(context, existingMed: med, index: index),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_rounded, color: Colors.redAccent),
                        onPressed: () => _deleteMedication(index),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      // زر إضافة دواء عائم
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: kPrimaryColor,
        onPressed: () => _showAddMedicationSheet(context),
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text('إضافة دواء', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
      ),
    );
  }
}
