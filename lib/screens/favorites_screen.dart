import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/recipe.dart';
import 'recipe_details_screen.dart';
import '../widgets/custom_back_button.dart';
import 'package:flutter_animate/flutter_animate.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const kPrimaryColor = Color(0xFF1E6F5C);
    final user = FirebaseAuth.instance.currentUser;
    final String? userId = user?.uid; 

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('وصفاتي المفضلة ❤️', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: kPrimaryColor,
        foregroundColor: Colors.white,
        leading: const CustomBackButton(),
        centerTitle: true,
      ),
      body: userId == null 
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.person_off, size: 80, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'يجب عليك تسجيل الدخول أولاً\nلرؤية وصفاتك المفضلة 🤍',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 18, color: Colors.grey, height: 1.5, fontFamily: 'Tajawal'),
                  ),
                ],
              ),
            )
          : StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .collection('favorites')
            .snapshots(),
        builder: (context, snapshot) {
          // حالة الانتظار
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: kPrimaryColor));
          }
          // حالة عدم وجود بيانات (المفضلة فارغة)
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.favorite_border, size: 80, color: Colors.grey)
                      .animate(onPlay: (controller) => controller.repeat(reverse: true))
                      .scaleXY(begin: 1.0, end: 1.15, duration: 800.ms, curve: Curves.easeInOut)
                      .tint(color: Colors.redAccent.withOpacity(0.3), duration: 800.ms),
                  const SizedBox(height: 16),
                  const Text(
                    'لا توجد وصفات في المفضلة حالياً.\nابدئي باكتشاف الوصفات وأضيفي ما يعجبك! 🤍',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 18, color: Colors.grey, height: 1.5),
                  ),
                ],
              ),
            );
          }

          // تحويل البيانات الجاية من فايربيس إلى قائمة
          final favoriteDocs = snapshot.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: favoriteDocs.length,
            itemBuilder: (context, index) {
              final doc = favoriteDocs[index];
              final data = doc.data() as Map<String, dynamic>;
              
              // إعادة بناء كائن Recipe من البيانات المحفوظة
              final recipe = Recipe(
                id: data['id'] ?? '',
                title: data['title'] ?? 'وصفة',
                imageUrl: data['imageUrl'] ?? '',
                calories: data['calories'] ?? 0,
                prepTime: data['prepTime'] ?? 0,
                category: data['category'] ?? '',
                advice: data['advice'],
                ingredients: List<String>.from(data['ingredients'] ?? []),
                instructions: List<String>.from(data['instructions'] ?? []),
                suitableFor: [], 
              );

              return Card(
                elevation: 3,
                margin: const EdgeInsets.only(bottom: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(10),
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(
                      recipe.imageUrl, 
                      width: 80, 
                      height: 80, 
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => 
                        Container(width: 80, height: 80, color: Colors.grey[200], child: const Icon(Icons.restaurant, color: Colors.grey)),
                    ),
                  ),
                  title: Text(recipe.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: kPrimaryColor)),
                  subtitle: Text("${recipe.calories} سعرة", style: const TextStyle(color: Colors.orange)),
                  trailing: const Icon(Icons.favorite, color: Colors.red), // قلب أحمر صغير
                  onTap: () {
                    // لما نضغطوا عليها تفتح شاشة التفاصيل
                    Navigator.push(context, MaterialPageRoute(builder: (context) => RecipeDetailsScreen(recipe: recipe)));
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}