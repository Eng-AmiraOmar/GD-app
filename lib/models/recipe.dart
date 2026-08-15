class Recipe {
  final String id;
  final String title;
  final String imageUrl;
  final int calories;
  final int prepTime;
  final List<String> ingredients;
  final List<String> instructions;
  final String category;
  final List<String> suitableFor;
  final String? advice;
  final String? sourceUrl;

  Recipe({
    required this.id,
    required this.title,
    required this.imageUrl,
    required this.calories,
    required this.prepTime,
    required this.ingredients,
    required this.instructions,
    required this.category,
    required this.suitableFor,
    this.advice,
    this.sourceUrl,
  });

  factory Recipe.fromFirestore(Map<String, dynamic> data, String id) {
    try {
      return Recipe(
        id: id,
        title: data['title']?.toString() ?? 'بدون عنوان',
        imageUrl: data['imageUrl']?.toString() ?? '',
        calories: (data['calories'] is int) ? data['calories'] : int.tryParse(data['calories']?.toString() ?? '0') ?? 0,
        prepTime: (data['prepTime'] is int) ? data['prepTime'] : int.tryParse(data['prepTime']?.toString() ?? '0') ?? 0,
        ingredients: (data['ingredients'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
        instructions: (data['instructions'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
        category: data['category']?.toString() ?? 'عام',
        suitableFor: (data['suitableFor'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
        advice: data['advice']?.toString(),
        sourceUrl: data['sourceUrl']?.toString(),
      );
    } catch (e) {
      // Return a fallback recipe in case of severe parsing error
      return Recipe(
        id: id,
        title: 'خطأ في تحميل الوصفة',
        imageUrl: '',
        calories: 0,
        prepTime: 0,
        ingredients: [],
        instructions: [],
        category: 'عام',
        suitableFor: [],
      );
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'imageUrl': imageUrl,
      'calories': calories,
      'prepTime': prepTime,
      'ingredients': ingredients,
      'instructions': instructions,
      'category': category,
      'suitableFor': suitableFor,
      'advice': advice,
      'sourceUrl': sourceUrl,
    };
  }
}