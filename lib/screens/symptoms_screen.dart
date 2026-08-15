import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/symptom_provider.dart';
import '../models/symptom.dart';
import 'package:intl/intl.dart';
import '../widgets/custom_back_button.dart';
import '../theme/app_theme.dart';

class SymptomsScreen extends StatefulWidget {
  const SymptomsScreen({super.key});

  @override
  State<SymptomsScreen> createState() => _SymptomsScreenState();
}

class _SymptomsScreenState extends State<SymptomsScreen> {
  final TextEditingController _noteController = TextEditingController();
  String _selectedSeverity = 'بسيطة';
  final List<String> _selectedSymptoms = [];
  
  final List<String> _allSymptoms = [
    'ألم معدة', 'انتفاخ', 'حموضة', 'غثيان', 'إسهال', 'إمساك', 'غازات', 'ضيق تنفس', 'لا يوجد أعراض (بخير)'
  ];

  void _showAddSymptomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 20, right: 20, top: 20
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Center(
                  child: Text("تسجيل عرض جديد 📝", 
                    style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold, fontSize: 18)),
                ),
                const SizedBox(height: 20),
                const Text("بماذا تشعر؟", style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: _allSymptoms.map((s) {
                    final isSelected = _selectedSymptoms.contains(s);
                    return FilterChip(
                      label: Text(s),
                      selected: isSelected,
                      selectedColor: AppColors.primary,
                      labelStyle: TextStyle(color: isSelected ? Colors.white : Colors.black87),
                      onSelected: (val) {
                        setModalState(() {
                          if (val) {
                            if (s == 'لا يوجد أعراض (بخير)') {
                              _selectedSymptoms.clear();
                              _selectedSymptoms.add(s);
                              _selectedSeverity = 'بدون';
                            } else {
                              _selectedSymptoms.remove('لا يوجد أعراض (بخير)');
                              _selectedSymptoms.add(s);
                              if (_selectedSeverity == 'بدون') _selectedSeverity = 'بسيطة';
                            }
                          } else {
                            _selectedSymptoms.remove(s);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),
                const Text("مدى الشدة:", style: TextStyle(fontWeight: FontWeight.bold)),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: ['بدون', 'بسيطة', 'متوسطة', 'شديدة'].map((s) => ChoiceChip(
                    label: Text(s),
                    selected: _selectedSeverity == s,
                    selectedColor: s == 'شديدة' ? Colors.red : (s == 'متوسطة' ? Colors.orange : (s == 'بسيطة' ? Colors.green : Colors.blue)),
                    labelStyle: TextStyle(color: _selectedSeverity == s ? Colors.white : Colors.black87),
                    onSelected: (val) {
                      if (val) setModalState(() => _selectedSeverity = s);
                    },
                  )).toList(),
                ),
                const SizedBox(height: 20),
                const Text("ملاحظات إضافية:", style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                TextField(
                  controller: _noteController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: "مثلاً: بعد أكل وجبة دسمة...",
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                  ),
                ),
                const SizedBox(height: 25),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () async {
                      if (_selectedSymptoms.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("يرجى اختيار عرض واحد على الأقل")));
                        return;
                      }
                      await Provider.of<SymptomProvider>(context, listen: false).addSymptom(
                        selectedSymptoms: _selectedSymptoms,
                        severity: _selectedSeverity,
                        note: _noteController.text,
                      );
                      if (mounted) {
                        Navigator.pop(context);
                        _selectedSymptoms.clear();
                        _noteController.clear();
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("تم تسجيل العرض بنجاح ✅")));
                      }
                    },
                    child: const Text("حفظ العرض 💾", style: TextStyle(color: Colors.white)),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text("سجل الأعراض", style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        leading: const CustomBackButton(),
        centerTitle: true,
      ),
      body: Consumer<SymptomProvider>(
        builder: (context, provider, child) {
          if (provider.symptoms.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.history_edu, size: 80, color: Colors.grey.withOpacity(0.5)),
                  const SizedBox(height: 15),
                  const Text("لا توجد أعراض مسجلة بعد", style: TextStyle(color: Colors.grey, fontSize: 16)),
                  const SizedBox(height: 10),
                  const Text("ابدأ بتسجيل ما تشعر به لمتابعة حالتك", style: TextStyle(color: Colors.grey, fontSize: 12)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(15),
            itemCount: provider.symptoms.length,
            itemBuilder: (context, index) {
              final symptom = provider.symptoms[index];
              return _buildSymptomCard(symptom, isDark);
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddSymptomSheet,
        backgroundColor: AppColors.primary,
        label: const Text("تسجيل عرض", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        icon: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildSymptomCard(Symptom symptom, bool isDark) {
    Color severityColor = Colors.green;
    if (symptom.severity == 'متوسطة') severityColor = Colors.orange;
    if (symptom.severity == 'شديدة') severityColor = Colors.red;

    return Card(
      margin: const EdgeInsets.only(bottom: 15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: severityColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(symptom.severity, 
                    style: TextStyle(color: severityColor, fontWeight: FontWeight.bold, fontSize: 12)),
                ),
                Text(DateFormat('yyyy/MM/dd - hh:mm a').format(symptom.timestamp),
                  style: const TextStyle(color: Colors.grey, fontSize: 11)),
              ],
            ),
            const SizedBox(height: 15),
            Wrap(
              spacing: 5,
              runSpacing: 5,
              children: symptom.symptoms.map((s) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.blueGrey.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(s, style: const TextStyle(fontSize: 12)),
              )).toList(),
            ),
            if (symptom.note.isNotEmpty) ...[
              const SizedBox(height: 15),
              const Divider(height: 1),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.notes, size: 16, color: Colors.grey),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(symptom.note, 
                      style: TextStyle(fontSize: 13, color: isDark ? Colors.white70 : Colors.black87)),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
