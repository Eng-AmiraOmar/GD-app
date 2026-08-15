import 'dart:convert';
import 'package:http/http.dart' as http;

class FoodService {
  static const String _baseUrl = "https://world.openfoodfacts.org/api/v2/product/";

  Future<Map<String, dynamic>?> getProductInfo(String barcode) async {
    try {
      final response = await http.get(Uri.parse("$_baseUrl$barcode.json"));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == 1) {
          return data['product'];
        }
      }
      return null;
    } catch (e) {
      print("Error fetching product info: $e");
      return null;
    }
  }

  // دالة لتنظيف وتحليل مسببات الحساسية من النص البرمجي إلى نص مقروء
  List<String> parseAllergens(Map<String, dynamic> product) {
    List<String> allergens = [];
    
    // فحص حقل allergens_tags
    if (product['allergens_tags'] != null) {
      for (var tag in product['allergens_tags']) {
        String allergen = tag.toString().replaceAll('en:', '').replaceAll('ar:', '');
        allergens.add(_translateAllergen(allergen));
      }
    }
    
    return allergens.toSet().toList(); // إزالة التكرار
  }

  String _translateAllergen(String allergen) {
    Map<String, String> translations = {
      'milk': 'حليب',
      'eggs': 'بيض',
      'peanuts': 'فول سوداني',
      'nuts': 'مكسرات',
      'soybeans': 'صويا',
      'gluten': 'جلوتين',
      'wheat': 'قمح',
      'fish': 'سمك',
      'crustaceans': 'قشريات',
      'mustard': 'خردل',
      'sesame-seeds': 'سمسم',
      'sulphites': 'كبريتات',
    };
    return translations[allergen.toLowerCase()] ?? allergen;
  }

  // دالة لمقارنة مسببات الحساسية المكتشفة مع قائمة المثيرات الخاصة بالمستخدم
  List<String> findDangerousAllergens(List<String> detectedAllergens, List<String> userTriggers) {
    List<String> dangerous = [];
    for (var allergen in detectedAllergens) {
      if (userTriggers.contains(allergen)) {
        dangerous.add(allergen);
      }
    }
    return dangerous;
  }

  // دالة للتحقق من تعارض المنتج مع الحالة الصحية
  bool checkConditionConflict(Map<String, dynamic> product, String condition) {
    final String ingredients = (product['ingredients_text'] ?? '').toString().toLowerCase();
    final String productName = (product['product_name'] ?? '').toString().toLowerCase();
    final String categories = (product['categories_tags'] ?? '').toString().toLowerCase();
    final num sugars = (product['nutriments']?['sugars_100g'] ?? 0) as num;
    final num saturatedFat = (product['nutriments']?['saturated-fat_100g'] ?? 0) as num;

    // ── حساسية الجلوتين / القمح ──────────────────────────────
    if (condition == 'حساسية الجلوتين' || condition == 'حساسية القمح') {
      if (ingredients.contains('gluten') || ingredients.contains('wheat') ||
          ingredients.contains('barley') || ingredients.contains('rye') ||
          ingredients.contains('قمح') || ingredients.contains('جلوتين') ||
          ingredients.contains('شعير')) {
        return true;
      }
    }

    // ── حساسية اللاكتوز ──────────────────────────────────────
    if (condition == 'حساسية اللاكتوز') {
      if (ingredients.contains('milk') || ingredients.contains('lactose') ||
          ingredients.contains('cream') || ingredients.contains('butter') ||
          ingredients.contains('cheese') || ingredients.contains('whey') ||
          ingredients.contains('حليب') || ingredients.contains('لاكتوز') ||
          ingredients.contains('زبدة') || ingredients.contains('كريمة')) {
        return true;
      }
    }

    // ── حساسية المعدة / القولون العصبي / التهيج المعدي ────────
    if (condition == 'حساسية المعدة' || condition == 'القولون العصبي (IBS)' ||
        condition == 'التهاب المعدة' || condition == 'ارتجاع المريء') {

      // 🔴 سكريات عالية جداً (أكثر من 20g لكل 100g)
      if (sugars > 20) return true;

      // 🔴 دهون مشبعة عالية (أكثر من 10g لكل 100g)
      if (saturatedFat > 10) return true;

      // 🔴 مكونات مُهيّجة للمعدة الحساسة
      final List<String> stomachTriggers = [
        'cocoa', 'chocolate', 'coffee', 'caffeine',      // كاكاو وقهوة
        'chili', 'pepper', 'spicy', 'hot sauce',         // حار
        'onion', 'garlic',                                // بصل وثوم
        'corn syrup', 'high fructose', 'fructose',       // سكر مكثف
        'sorbitol', 'mannitol', 'xylitol', 'maltitol',  // محليات صناعية
        'carbonated', 'sparkling',                        // غازي
        'alcohol', 'wine', 'beer',                        // كحول
        'msg', 'monosodium glutamate',                    // مُعزز النكهة
        'artificial flavor', 'artificial colour',         // مواد صناعية
        'كاكاو', 'شوكولاتة', 'فلفل حار', 'ثوم', 'بصل', 'سوربيتول',
      ];

      for (final trigger in stomachTriggers) {
        if (ingredients.contains(trigger)) return true;
      }

      // 🔴 فئات المنتجات الخطرة لحساسية المعدة
      final List<String> dangerousCategories = [
        'chocolates', 'candy', 'sweets', 'chips', 'snacks',
        'fast-food', 'sodas', 'energy-drinks', 'alcoholic',
      ];
      for (final cat in dangerousCategories) {
        if (categories.contains(cat)) return true;
      }
    }

    return false;
  }

  // دالة جديدة: تفسير سبب عدم الأمان بالعربية
  String explainConflict(Map<String, dynamic> product, String condition) {
    final String ingredients = (product['ingredients_text'] ?? '').toString().toLowerCase();
    final String categories = (product['categories_tags'] ?? '').toString().toLowerCase();
    final num sugars = (product['nutriments']?['sugars_100g'] ?? 0) as num;
    final num saturatedFat = (product['nutriments']?['saturated-fat_100g'] ?? 0) as num;

    if (condition == 'حساسية المعدة' || condition == 'القولون العصبي (IBS)' ||
        condition == 'التهاب المعدة' || condition == 'ارتجاع المريء') {
      if (sugars > 20) return 'يحتوي على نسبة سكر عالية جداً (${sugars.toStringAsFixed(0)}g) تُهيّج المعدة الحساسة وتسبب غازات للقولون.';
      if (saturatedFat > 10) return 'يحتوي على دهون مشبعة مرتفعة (${saturatedFat.toStringAsFixed(0)}g) تُبطئ الهضم وتزيد التهاب القولون.';
      if (ingredients.contains('cocoa') || ingredients.contains('chocolate') || ingredients.contains('كاكاو')) return 'يحتوي على الكاكاو الذي يُرخي صمام المعدة ويُسبب الارتجاع والحرقة.';
      if (ingredients.contains('sorbitol') || ingredients.contains('maltitol')) return 'يحتوي على محليات صناعية (سوربيتول/مالتيتول) تُسبب انتفاخاً شديداً وآلاماً في القولون.';
      if (ingredients.contains('onion') || ingredients.contains('garlic')) return 'يحتوي على البصل أو الثوم، وهي من أقوى مُهيّجات القولون العصبي.';
      if (ingredients.contains('chili') || ingredients.contains('pepper') || ingredients.contains('spicy')) return 'يحتوي على توابل حارة تُهيج جدار المعدة المُلتهب.';
      if (categories.contains('chocolates') || categories.contains('candy') || categories.contains('fast-food')) return 'هذا النوع من الأطعمة المصنعة ثقيل جداً على المعدة الحساسة.';
      return 'يحتوي على مكونات غير مناسبة لحساسية المعدة أو القولون العصبي.';
    }
    return '';
  }

  // 🌟 دالة جديدة: تحليل شامل للمنتج لجميع الفئات
  Map<String, String> analyzeProductComprehensive(Map<String, dynamic> product) {
    Map<String, String> analysis = {};
    
    // 1. فحص الجلوتين
    if (checkConditionConflict(product, 'حساسية الجلوتين')) {
      analysis['حساسية الجلوتين والقمح'] = '❌ غير آمن: يحتوي على جلوتين/قمح.';
    } else {
      analysis['حساسية الجلوتين والقمح'] = '✅ آمن: لا يبدو أنه يحتوي على جلوتين.';
    }

    // 2. فحص اللاكتوز
    if (checkConditionConflict(product, 'حساسية اللاكتوز')) {
      analysis['حساسية اللاكتوز والألبان'] = '❌ غير آمن: يحتوي على حليب أو مشتقاته.';
    } else {
      analysis['حساسية اللاكتوز والألبان'] = '✅ آمن: خالي من اللاكتوز.';
    }

    // 3. فحص المعدة والقولون
    if (checkConditionConflict(product, 'حساسية المعدة')) {
      analysis['القولون العصبي وحساسية المعدة'] = '❌ غير آمن: ${explainConflict(product, 'حساسية المعدة')}';
    } else {
      analysis['القولون العصبي وحساسية المعدة'] = '✅ آمن: لا يحتوي على مُهيّجات قوية للمعدة والقولون.';
    }

    return analysis;
  }
}

