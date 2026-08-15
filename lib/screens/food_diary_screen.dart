import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/meal_provider.dart';
import '../models/meal.dart';
import 'package:intl/intl.dart';
import '../services/ai_calorie_service.dart';
import '../providers/health_provider.dart';
import '../widgets/custom_back_button.dart';

class FoodDiaryScreen extends StatefulWidget {
  const FoodDiaryScreen({super.key});

  @override
  State<FoodDiaryScreen> createState() => _FoodDiaryScreenState();
}

class _FoodDiaryScreenState extends State<FoodDiaryScreen> {
  final TextEditingController _descriptionController = TextEditingController();
  String _selectedMealType = 'غداء';
  String _selectedMood = '😊'; // شعور مريح
  
  final List<String> _mealTypes = ['فطور', 'غداء', 'عشاء', 'وجبة خفيفة'];
  final Map<String, String> _moods = {
    '😊': 'مرتاح',
    '😐': 'عادي',
    '😣': 'تعبان',
    '🤢': 'لوعة',
    '🔥': 'حموضة',
  };

  void _showAddMealSheet() {
    bool _isSaving = false;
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
                  child: Text("تسجيل وجبة جديدة 🍽️", 
                    style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold, fontSize: 18)),
                ),
                const SizedBox(height: 20),
                const Text("نوع الوجبة:", style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                _buildChoiceChips(_mealTypes, _selectedMealType, (val) => setModalState(() => _selectedMealType = val)),
                
                const SizedBox(height: 20),
                const Text("ماذا أكلت؟", style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                TextField(
                  controller: _descriptionController,
                  maxLines: 2,
                  decoration: InputDecoration(
                    hintText: "مثلاً: سلطة خضراء مع صدر دجاج...",
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                  ),
                ),
                
                const SizedBox(height: 20),
                const Text("كيف تشعر بعد الأكل؟", style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: _moods.keys.map((m) => GestureDetector(
                    onTap: () => setModalState(() => _selectedMood = m),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: _selectedMood == m ? const Color(0xFF1E6F5C).withOpacity(0.1) : Colors.transparent,
                        shape: BoxShape.circle,
                        border: Border.all(color: _selectedMood == m ? const Color(0xFF1E6F5C) : Colors.transparent),
                      ),
                      child: Column(
                        children: [
                          Text(m, style: const TextStyle(fontSize: 24)),
                          Text(_moods[m]!, style: const TextStyle(fontSize: 10)),
                        ],
                      ),
                    ),
                  )).toList(),
                ),
                
                const SizedBox(height: 25),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : () async {
                      if (_descriptionController.text.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("يرجى وصف الأكل أولاً")));
                        return;
                      }
                      
                      setModalState(() => _isSaving = true);
                      
                      // 1. حساب السعرات بالذكاء الاصطناعي
                      int estimatedCalories = await AICalorieService.estimateCalories(_descriptionController.text);
                      
                      // 2. تسجيل الوجبة في مفكرة الطعام
                      if (context.mounted) {
                        await Provider.of<MealProvider>(context, listen: false).addMeal(
                          name: _selectedMealType,
                          description: _descriptionController.text,
                          mood: _selectedMood,
                        );
                        
                        // 3. إضافة السعرات في HealthProvider
                        if (estimatedCalories > 0) {
                          Provider.of<HealthProvider>(context, listen: false).addCalories(estimatedCalories);
                        }

                        if (context.mounted) {
                          Navigator.pop(context);
                          _descriptionController.clear();
                          String msg = estimatedCalories > 0 
                              ? "تم حفظ الوجبة +$estimatedCalories سعرة 🔥"
                              : "تم تسجيل الوجبة بنجاح ✅";
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
                        }
                      }
                    },
                    child: _isSaving 
                        ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Text("حفظ الوجبة 💾", style: TextStyle(color: Colors.white)),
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
    const kPrimaryColor = Color(0xFF1E6F5C);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text("مفكرة الطعام", style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
        backgroundColor: kPrimaryColor,
        foregroundColor: Colors.white,
        leading: const CustomBackButton(),
        iconTheme: const IconThemeData(color: Colors.white),
        centerTitle: true,
      ),
      body: Consumer<MealProvider>(
        builder: (context, provider, child) {
          if (provider.meals.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.restaurant, size: 80, color: Colors.grey.withOpacity(0.5)),
                  const SizedBox(height: 15),
                  const Text("مفكرتك فارغة اليوم", style: TextStyle(color: Colors.grey, fontSize: 16)),
                  const SizedBox(height: 10),
                  const Text("سجل وجباتك لتعرف تأثيرها على صحتك", style: TextStyle(color: Colors.grey, fontSize: 12)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(15),
            itemCount: provider.meals.length,
            itemBuilder: (context, index) {
              final meal = provider.meals[index];
              return _buildMealCard(meal, isDark);
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddMealSheet,
        backgroundColor: kPrimaryColor,
        label: const Text("تسجيل وجبة", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        icon: const Icon(Icons.add_shopping_cart, color: Colors.white),
      ),
    );
  }

  Widget _buildMealCard(Meal meal, bool isDark) {
    return Card(
      margin: const EdgeInsets.only(bottom: 15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF1E6F5C).withOpacity(0.1),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Text(meal.mood, style: const TextStyle(fontSize: 28)),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(meal.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      Text(DateFormat('hh:mm a').format(meal.timestamp),
                        style: const TextStyle(color: Colors.grey, fontSize: 11)),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(meal.description, 
                    style: TextStyle(fontSize: 13, color: isDark ? Colors.white70 : Colors.black87)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChoiceChips(List<String> options, String current, Function(String) onSelected) {
    return Wrap(
      spacing: 8,
      children: options.map((option) => ChoiceChip(
        label: Text(option),
        selected: current == option,
        selectedColor: const Color(0xFF1E6F5C),
        labelStyle: TextStyle(color: current == option ? Colors.white : Colors.black87),
        onSelected: (selected) {
          if (selected) onSelected(option);
        },
      )).toList(),
    );
  }
}
