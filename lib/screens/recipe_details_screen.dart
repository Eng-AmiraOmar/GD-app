// ============================================================
// File: screens/recipe_details_screen.dart
// ============================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/recipe.dart';
import '../services/firebase_service.dart'; 
import '../providers/health_provider.dart';
import '../widgets/custom_back_button.dart';

class RecipeDetailsScreen extends StatefulWidget {
  final Recipe recipe;

  const RecipeDetailsScreen({super.key, required this.recipe});

  @override
  State<RecipeDetailsScreen> createState() => _RecipeDetailsScreenState();
}

class _RecipeDetailsScreenState extends State<RecipeDetailsScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  bool _isFavorite = false;

  @override
  void initState() {
    super.initState();
    _checkFavoriteStatus();
  }

  void _checkFavoriteStatus() async {
    bool status = await _firebaseService.isFavorite(widget.recipe.id);
    if (mounted) {
      setState(() {
        _isFavorite = status;
      });
    }
  }

  // الدالة المعدلة السريعة (بدون تكرار)
  void _toggleFavorite() async {
    setState(() {
      _isFavorite = !_isFavorite;
    });

    if (_isFavorite) {
      await _firebaseService.addToFavorites(widget.recipe);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تمت إضاة الوصة للمضلة ', style: TextStyle(fontFamily: 'Tajawal')), 
            backgroundColor: Color(0xFF1E6F5C), 
            duration: Duration(seconds: 2)
          ),
        );
      }
    } else {
      await _firebaseService.removeFromFavorites(widget.recipe.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم إزالة الوصة من المضلة 🗑', style: TextStyle(fontFamily: 'Tajawal')), 
            backgroundColor: Colors.grey, 
            duration: Duration(seconds: 2)
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const kPrimaryColor = Color(0xFF1E6F5C);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      
      floatingActionButton: FloatingActionButton(
        onPressed: _toggleFavorite,
        backgroundColor: Colors.white,
        elevation: 4,
        child: Icon(
          _isFavorite ? Icons.favorite : Icons.favorite_border,
          color: _isFavorite ? Colors.red : Colors.grey,
          size: 30,
        ),
      ),

      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            leading: const CustomBackButton(color: Colors.white),
            backgroundColor: kPrimaryColor,
            iconTheme: const IconThemeData(color: Colors.white),
            actions: [
              IconButton(
                icon: const Icon(Icons.share),
                onPressed: () {
                  Share.share('شاهد هذه الوصة الصحية الرائعة من تطبيق غذائي دوائي: ${widget.recipe.title}\nالسعرات: ${widget.recipe.calories} سعرة\n\nحمل التطبيق الآن!');
                },
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Hero(
                tag: widget.recipe.id,
                child: Image.network(
                  widget.recipe.imageUrl, 
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => 
                    Container(color: Colors.grey[300], child: const Icon(Icons.image_not_supported, size: 50)),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Container(
              padding: const EdgeInsets.all(20.0),
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.recipe.title,
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: kPrimaryColor),
                  ),
                  const SizedBox(height: 16),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildInfoColumn(Icons.local_fire_department, '${widget.recipe.calories}', 'سعرة', Colors.orange),
                      _buildInfoColumn(Icons.timer, '${widget.recipe.prepTime}', 'دقيقة', Colors.blue),
                      _buildInfoColumn(Icons.restaurant, widget.recipe.category, 'تصني', Colors.green),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 10),

                  const Text(
                    'المقادير:',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: kPrimaryColor),
                  ),
                  const SizedBox(height: 10),
                  if (widget.recipe.ingredients.isEmpty)
                    const Text('لا توجد مقادير متورة حالياً.', style: TextStyle(fontSize: 16))
                  else
                    ...widget.recipe.ingredients.map((ingredient) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4.0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.check_circle, color: kPrimaryColor, size: 20),
                          const SizedBox(width: 10),
                          Expanded(child: Text(ingredient, style: const TextStyle(fontSize: 16))),
                        ],
                      ),
                    )),
                  
                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 10),

                  const Text(
                    'خطوات التحضير:',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: kPrimaryColor),
                  ),
                  const SizedBox(height: 10),
                  if (widget.recipe.instructions.isEmpty)
                    const Text('لا توجد خطوات متورة لهذه الوصة.', style: TextStyle(fontSize: 16, color: Colors.grey))
                  else
                    ...widget.recipe.instructions.asMap().entries.map((entry) {
                      int stepNumber = entry.key + 1;
                      String stepText = entry.value;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8.0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 14,
                              backgroundColor: kPrimaryColor,
                              child: Text('$stepNumber', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                            ),
                            const SizedBox(width: 12),
                            Expanded(child: Text(stepText, style: const TextStyle(fontSize: 16, height: 1.5))),
                          ],
                        ),
                      );
                    }),

                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 10),

                  // 🌟 قسم نصيحة غذاؤك دواؤك الاحتراي 🌟
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [const Color(0xFF1E6F5C), const Color(0xFF2E8B57)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 15,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Consumer<HealthProvider>(
                      builder: (context, health, child) {
                        List<String> matchedTriggers = [];
                        for (var trigger in health.triggers) {
                          String searchTrigger = trigger;
                          if (trigger == 'دهون') searchTrigger = 'fat';
                          if (trigger == 'توابل') searchTrigger = 'spice';
                          if (trigger == 'حليب') searchTrigger = 'milk';
                          
                          for (var ingredient in widget.recipe.ingredients) {
                            if (ingredient.toLowerCase().contains(searchTrigger.toLowerCase())) {
                              if (!matchedTriggers.contains(trigger)) matchedTriggers.add(trigger);
                            }
                          }
                        }

                        bool hasWarning = matchedTriggers.isNotEmpty;

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  hasWarning ? Icons.warning_amber_rounded : Icons.verified_user,
                                  color: hasWarning ? Colors.yellow : Colors.white,
                                  size: 28,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  hasWarning ? 'تنبيه صحي هام ⚠' : 'نصيحة الخبير الصحي 🩺',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                    color: hasWarning ? Colors.yellow : Colors.white,
                                    fontFamily: 'Tajawal'
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 15),
                            Text(
                              hasWarning 
                                ? 'حذر! هذه الوصة قد تحتوي على (${matchedTriggers.join("، ")}) والتي حددتها كمثيرات لتعبك. يرجى استبدالها أو الحذر عند تناولها.'
                                : (widget.recipe.advice ?? 'هذه الوجبة مثالية لحالتك الصحية (${health.condition}) ومعدّة لتكون سهلة الهضم ومريحة للمعدة.'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                height: 1.6,
                                fontFamily: 'Tajawal'
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 30),

                  if (widget.recipe.sourceUrl != null) ...[
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final uri = Uri.parse(widget.recipe.sourceUrl!);
                          if (await canLaunchUrl(uri)) {
                            await launchUrl(uri, mode: LaunchMode.externalApplication);
                          }
                        },
                        icon: const Icon(Icons.open_in_new, color: kPrimaryColor),
                        label: const Text('عرض المصدر الأصلي للوصة', style: TextStyle(color: kPrimaryColor, fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: kPrimaryColor),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 15),
                  ],
                  
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Provider.of<HealthProvider>(context, listen: false).addCalories(widget.recipe.calories);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('تمت إضاة ${widget.recipe.calories} سعرة حرارية لعداد اليوم! 💪', style: const TextStyle(fontFamily: 'Tajawal')),
                            backgroundColor: Colors.green,
                          ),
                        );
                      },
                      icon: const Icon(Icons.check_circle_outline, color: Colors.white),
                      label: const Text('تناولت هذه الوجبة ', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white, fontFamily: 'Tajawal')),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      ),
                    ),
                  ),

                  const SizedBox(height: 50), 
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoColumn(IconData icon, String value, String label, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
      ],
    );
  }
}
