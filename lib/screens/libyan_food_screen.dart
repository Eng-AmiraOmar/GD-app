import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/recipe.dart';
import 'recipe_details_screen.dart';
import '../widgets/custom_back_button.dart';
import '../services/api_service.dart';
import '../app_config.dart';

class LibyanFoodScreen extends StatelessWidget {
  const LibyanFoodScreen({super.key});



  @override
  Widget build(BuildContext context) {
    const kPrimaryColor = Color(0xFF1E6F5C);
    final user = FirebaseAuth.instance.currentUser;
    final isAdmin = user?.email?.trim().toLowerCase() == AppConfig.adminEmail;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text("أكلات ليبية صحية 🥘", style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
        backgroundColor: kPrimaryColor,
        foregroundColor: Colors.white,
        leading: const CustomBackButton(),
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('libyan_recipes').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: kPrimaryColor));
          }
          
          if (snapshot.hasError) {
            return Center(child: Text('حدث خطأ في جلب البيانات: ${snapshot.error}', style: const TextStyle(color: Colors.red)));
          }
          
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            // استخدام الوصفات المحلية المحفوظة في التطبيق إذا كانت قاعدة البيانات فارغة
            final localRecipes = ApiService().getEmergencyLocalRecipesSync();
            
            if (localRecipes.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.restaurant_menu_outlined, size: 80, color: Colors.grey[300]),
                    const SizedBox(height: 15),
                    const Text('لا توجد أكلات مضافة حالياً.', style: TextStyle(color: Colors.grey, fontSize: 18, fontFamily: 'Tajawal')),
                  ],
                ),
              );
            }
            
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: localRecipes.length,
              itemBuilder: (context, index) {
                final recipe = localRecipes[index];
                return _buildRecipeCard(context, recipe, kPrimaryColor);
              },
            );
          }

          final recipes = snapshot.data!.docs.map((doc) => Recipe.fromFirestore(doc.data() as Map<String, dynamic>, doc.id)).toList();

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: recipes.length,
            itemBuilder: (context, index) {
              final recipe = recipes[index];
              return _buildRecipeCard(context, recipe, kPrimaryColor);
            },
          );
        },
      ),
    );
  }

  Widget _buildRecipeCard(BuildContext context, Recipe recipe, Color primaryColor) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 5))],
      ),
      child: InkWell(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => RecipeDetailsScreen(recipe: recipe))),
        borderRadius: BorderRadius.circular(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              child: Image.network(
                recipe.imageUrl,
                height: 180,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(height: 180, color: Colors.grey[200], child: const Icon(Icons.broken_image, size: 50, color: Colors.grey)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(recipe.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E6F5C), fontFamily: 'Tajawal')),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(color: Colors.orange.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                        child: Text('${recipe.calories} سعرة', style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 12)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.timer_outlined, size: 16, color: Colors.grey),
                      const SizedBox(width: 5),
                      Text('${recipe.prepTime} دقيقة', style: const TextStyle(color: Colors.grey, fontSize: 13)),
                      const SizedBox(width: 15),
                      const Icon(Icons.category_outlined, size: 16, color: Colors.grey),
                      const SizedBox(width: 5),
                      Text(recipe.category, style: const TextStyle(color: Colors.grey, fontSize: 13)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}