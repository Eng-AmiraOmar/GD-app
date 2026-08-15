import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';
import '../models/recipe.dart';
import '../services/api_service.dart';
import '../providers/health_provider.dart';
import 'recipe_details_screen.dart';
import '../widgets/custom_back_button.dart';

class AllRecipesScreen extends StatefulWidget {
  final String? initialDiet;
  final String title;
  final String? category;
  final bool isTab;

  const AllRecipesScreen({
    super.key, 
    this.initialDiet, 
    this.title = 'كل الوصفات الصحية',
    this.category,
    this.isTab = false,
  });

  @override
  State<AllRecipesScreen> createState() => _AllRecipesScreenState();
}

class _AllRecipesScreenState extends State<AllRecipesScreen> {
  final ApiService _apiService = ApiService();
  final ScrollController _scrollController = ScrollController();
  final List<Recipe> _recipes = [];
  bool _isLoading = false;
  bool _hasMore = true;
  int _currentOffset = 0;
  static const int _pageSize = 10;
  static const kPrimaryColor = Color(0xFF1E6F5C);

  @override
  void initState() {
    super.initState();
    _fetchRecipes();
    _scrollController.addListener(() {
      if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200 &&
          !_isLoading &&
          _hasMore) {
        _fetchRecipes();
      }
    });
  }

  Future<void> _fetchRecipes() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final health = Provider.of<HealthProvider>(context, listen: false);

      // ✅ تحديد فلتر الحمية الصحيح
      // الأولوية: category من الصفحة السابقة ← ثم ملف المستخدم الصحي
      String dietFilter = widget.category ?? widget.initialDiet ?? '';

      if (dietFilter.isEmpty) {
        if (health.condition == 'حساسية الجلوتين') dietFilter = 'gluten free';
        if (health.condition == 'القولون العصبي (IBS)') dietFilter = 'low fodmap';
      }

      // ✅ كلمة بحث مخصصة لكل نوع حمية لضمان نتائج مختلفة
      final Map<String, String> categoryQuery = {
        'gluten free': 'gluten free bread rice quinoa',
        'dairy free': 'dairy free almond oat milk vegan',
        'low fodmap': 'low fodmap gut friendly gentle digestion',
        'easy': 'quick easy meal',
        'vegetarian': 'vegetarian',
        'vegan': 'vegan',
      };
      final String searchQuery = categoryQuery[dietFilter] ?? 'healthy';

      final newRecipes = await _apiService.getSafeRecipes(
        query: searchQuery,
        offset: _currentOffset,
        diet: dietFilter,
      );

      if (newRecipes.length < _pageSize) {
        _hasMore = false;
      }

      setState(() {
        _recipes.addAll(newRecipes);
        _currentOffset += newRecipes.length;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', ''), style: const TextStyle(fontFamily: 'Tajawal')),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
      _hasMore = false;
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }


  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Widget _buildShimmerLoading() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = isDark ? const Color(0xFF2C2C2C) : Colors.grey[300]!;
    final highlightColor = isDark ? const Color(0xFF3D3D3D) : Colors.grey[100]!;

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.75,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: 6,
      itemBuilder: (context, index) {
        return Shimmer.fromColors(
          baseColor: baseColor,
          highlightColor: highlightColor,
          child: Container(
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.grey,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(height: 15, width: 100, color: Colors.grey),
                      const SizedBox(height: 8),
                      Container(height: 12, width: 60, color: Colors.grey),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(widget.title, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: kPrimaryColor,
        foregroundColor: Colors.white,
        leading: widget.isTab ? null : const CustomBackButton(),
        centerTitle: true,
        elevation: 0,
      ),
      body: _recipes.isEmpty && _isLoading
          ? _buildShimmerLoading()
          : _recipes.isEmpty
              ? const Center(child: Text('عذراً، لا توجد وصفات حالياً.', style: TextStyle(fontSize: 18)))
              : GridView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.75,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                  ),
                  itemCount: _recipes.length + (_hasMore ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == _recipes.length) {
                      return const Center(child: Padding(
                        padding: EdgeInsets.all(8.0),
                        child: CircularProgressIndicator(color: kPrimaryColor),
                      ));
                    }

                    final recipe = _recipes[index];
                    return InkWell(
                      onTap: () => Navigator.push(
                          context, MaterialPageRoute(builder: (context) => RecipeDetailsScreen(recipe: recipe))),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardColor,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                                color: Colors.black.withOpacity(0.07),
                                blurRadius: 8,
                                offset: const Offset(0, 4))
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                                child: Image.network(
                                  recipe.imageUrl,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) => Container(
                                      color: Colors.grey[200],
                                      child: const Icon(Icons.restaurant, color: Colors.grey)),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(12.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    recipe.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold, fontSize: 14, color: kPrimaryColor),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      const Icon(Icons.local_fire_department, size: 16, color: Colors.orange),
                                      const SizedBox(width: 4),
                                      Text('${recipe.calories} سعرة', style: const TextStyle(fontSize: 12)),
                                    ],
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
    );
  }
}