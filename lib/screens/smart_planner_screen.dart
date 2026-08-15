import 'package:flutter/material.dart';
import '../services/api_service.dart'; 
import '../models/recipe.dart';
import 'recipe_details_screen.dart';
import '../widgets/custom_back_button.dart';

class SmartPlannerScreen extends StatefulWidget {
  const SmartPlannerScreen({super.key});

  @override
  State<SmartPlannerScreen> createState() => _SmartPlannerScreenState();
}

class _SmartPlannerScreenState extends State<SmartPlannerScreen> {
  final TextEditingController _ingredientController = TextEditingController();
  final ApiService _apiService = ApiService(); 
  
  final List<String> _selectedIngredients = [];
  List<Recipe> _realRecipes = []; // 🌟 توا نستخدموا في الـ Model بتاعنا
  bool _isLoading = false; 

  void _addIngredient(String value) {
    String ingredient = value.trim();
    if (ingredient.isNotEmpty && !_selectedIngredients.contains(ingredient)) {
      setState(() {
        _selectedIngredients.add(ingredient);
        _realRecipes.clear(); 
      });
      _ingredientController.clear();
    }
  }

  void _removeIngredient(String ingredient) {
    setState(() {
      _selectedIngredients.remove(ingredient);
      _realRecipes.clear(); 
    });
  }

  Future<void> _searchRealRecipes() async {
    if (_selectedIngredients.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الرجاء إضافة مكون واحد على الأقل!', style: TextStyle(fontFamily: 'Tajawal'))),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    // 🌟 استدعاء الدالة الجديدة اللي ضفناها في ApiService
    final results = await _apiService.getRecipesByIngredientsList(_selectedIngredients);

    if (mounted) {
      setState(() {
        _realRecipes = results;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    const kPrimaryColor = Color(0xFF1E6F5C);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('مخطط الطهي الذكي', style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
        backgroundColor: Theme.of(context).cardColor,
        foregroundColor: Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black,
        leading: const CustomBackButton(),
        elevation: 0,
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('ماذا لديك في الثلاجة؟ 🧐', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: kPrimaryColor, fontFamily: 'Tajawal')),
            const SizedBox(height: 5),
            Text('أضف مكوناتك وسنقترح لك أشهى الوصفات المناسبة!',
              style: TextStyle(fontSize: 14,
                color: Theme.of(context).brightness == Brightness.dark ? Colors.white60 : Colors.grey[600],
                fontFamily: 'Tajawal')),
            const SizedBox(height: 20),

            Container(
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(15),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 10, offset: const Offset(0, 5))],
              ),
              child: TextField(
                controller: _ingredientController,
                onSubmitted: _addIngredient,
                decoration: InputDecoration(
                  hintText: 'اكتب المكون واضغط إدخال...', 
                  hintStyle: TextStyle(color: Colors.grey[400], fontFamily: 'Tajawal', fontSize: 13),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.add_circle_rounded, color: kPrimaryColor),
                    onPressed: () => _addIngredient(_ingredientController.text),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 15),

            Wrap(
              spacing: 8.0,
              runSpacing: 4.0,
              children: _selectedIngredients.map((ingredient) {
                return Chip(
                  label: Text(ingredient, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
                  backgroundColor: Colors.green[600],
                  deleteIcon: const Icon(Icons.close, color: Colors.white, size: 18),
                  onDeleted: () => _removeIngredient(ingredient),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  elevation: 2,
                );
              }).toList(),
            ),
            const SizedBox(height: 15),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _searchRealRecipes,
                icon: _isLoading ? const SizedBox() : const Icon(Icons.search, color: Colors.white),
                label: _isLoading 
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text("ابحث عن الوصفات", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, fontFamily: 'Tajawal', color: Colors.white)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: kPrimaryColor,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            
            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 10),

            Expanded(
              child: _realRecipes.isEmpty && !_isLoading
                ? const Center(child: Text('ابدأ بإضافة المكونات واضغط بحث 🔍', style: TextStyle(fontFamily: 'Tajawal', color: Colors.grey)))
                : GridView.builder(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 15,
                      mainAxisSpacing: 15,
                      childAspectRatio: 0.75, 
                    ),
                    itemCount: _realRecipes.length,
                    itemBuilder: (context, index) {
                      final recipe = _realRecipes[index];
                      // 🌟 استخدمنا InkWell باش نقدروا نضغطوا على الوصفة
                      return InkWell(
                        onTap: () {
                          // الانتقال لشاشة التفاصيل لما نضغطوا على الوصفة
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => RecipeDetailsScreen(recipe: recipe)),
                          );
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: Theme.of(context).cardColor,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 5, offset: const Offset(0, 3))],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                                  child: Image.network(recipe.imageUrl, fit: BoxFit.cover, width: double.infinity),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(10.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      recipe.title,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                        color: Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black87,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      "${recipe.calories} سعرة", 
                                      style: const TextStyle(color: Colors.orange, fontSize: 12, fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
            ),
          ],
        ),
      ),
    );
  }
}