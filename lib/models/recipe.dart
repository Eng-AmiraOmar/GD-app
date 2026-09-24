// ============================================================
// الملف: models/recipe.dart
// الوظيفة: تعريف هيكل بيانات الوصفة الصحية
// المكانة: Model Layer — يمثل وصفة واحدة سواء من API أو Firestore
//
// 🎯 من أين تأتي بيانات الوصفة؟
//   مصدران:
//   1. APIs خارجية: Spoonacular → Edamam → TheMealDB
//      البيانات تأتي كـ JSON ثم تُحوَّل لـ Recipe
//   2. Firebase Firestore: الأكلات الليبية المحلية المرفوعة يدوياً
//      البيانات تأتي كـ Firestore Document ثم تُحوَّل لـ Recipe
//
// 🔗 من يستخدم هذا الملف؟
//   - ApiService → يُحوِّل JSON من APIs إلى Recipe
//   - AllRecipesScreen → يعرض قائمة Recipes
//   - RecipeDetailsScreen → يعرض تفاصيل Recipe
//   - FirebaseService → يُضيف Recipe للمفضلة
// ============================================================

class Recipe {
  // معرّف فريد (من Firestore أو من API)
  final String id;

  // عنوان الوصفة
  final String title;

  // رابط صورة الوصفة
  final String imageUrl;

  // السعرات الحرارية (int لأن السعرات دائماً رقم صحيح)
  final int calories;

  // وقت التحضير بالدقائق
  final int prepTime;

  // قائمة المكونات (كل مكوّن كـ String — مثل: "200 غرام دقيق ذرة")
  final List<String> ingredients;

  // قائمة خطوات التحضير
  final List<String> instructions;

  // تصنيف الوصفة (مثل: فطور، غداء، حلوى)
  final String category;

  // 🔍 لماذا List<String> وليس String فقط؟
  //   لأن الوصفة قد تكون مناسبة لأكثر من حالة صحية:
  //   مثال: ['حساسية الجلوتين', 'حساسية اللاكتوز', 'القولون العصبي']
  //   يُستخدم لفلترة الوصفات حسب الملف الصحي للمستخدم
  final List<String> suitableFor;

  // نصيحة طبية أو غذائية عن الوصفة — اختيارية (قد تكون null)
  final String? advice;

  // رابط المصدر الأصلي للوصفة (موقع Spoonacular مثلاً) — اختياري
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

  // ============================================================
  // BLOCK 1: factory Recipe.fromFirestore() — Firestore → Recipe
  //
  // 🔍 لماذا fromFirestore وليس fromMap؟
  //   تسمية للتوضيح فقط — تدل على أن البيانات تأتي من Firestore.
  //   وظيفتها نفس وظيفة fromMap في باقي الـ Models.
  //
  // 🔍 لماذا يوجد try/catch هنا وليس في باقي Models؟
  //   لأن بيانات الوصفات متنوعة المصادر (APIs مختلفة) ويمكن أن
  //   يكون تنسيقها غير متوقع. الـ try/catch يمنع تعطل التطبيق
  //   بسبب وصفة واحدة ذات بيانات خاطئة.
  //
  // 🔍 ما معنى data['calories'] is int؟
  //   نتحقق من نوع البيانات. Firestore قد تُرسل الرقم كـ int أو String.
  //   إذا كان int نستخدمه مباشرة.
  //   إذا لم يكن int، نُحوّله بـ int.tryParse() ← يُرجع null إذا فشل.
  //   ?? 0 ← القيمة الافتراضية إذا كان null.
  //
  // 🔍 (data['ingredients'] as List<dynamic>?)?.map(...)?.toList() ?? []
  //   - as List<dynamic>? → نُحوِّل القيمة لـ List، وعلامة ? تعني قد تكون null
  //   - ?.map((e) => e.toString()) → إذا لم تكن null، حوّل كل عنصر لـ String
  //   - ?.toList() → حوّل نتيجة map لـ List
  //   - ?? [] → إذا كانت null في أي خطوة، أرجع قائمة فارغة
  // ============================================================
  factory Recipe.fromFirestore(Map<String, dynamic> data, String id) {
    try {
      return Recipe(
        id: id,
        title: data['title']?.toString() ?? 'بدون عنوان',
        imageUrl: data['imageUrl']?.toString() ?? '',
        // تحويل آمن للرقم — يتعامل مع int أو String
        calories: (data['calories'] is int) ? data['calories'] : int.tryParse(data['calories']?.toString() ?? '0') ?? 0,
        prepTime: (data['prepTime'] is int) ? data['prepTime'] : int.tryParse(data['prepTime']?.toString() ?? '0') ?? 0,
        // تحويل List<dynamic> إلى List<String>
        ingredients: (data['ingredients'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
        instructions: (data['instructions'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
        category: data['category']?.toString() ?? 'عام',
        suitableFor: (data['suitableFor'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
        advice: data['advice']?.toString(),       // يمكن أن يكون null
        sourceUrl: data['sourceUrl']?.toString(), // يمكن أن يكون null
      );
    } catch (e) {
      // في حالة حدوث أي خطأ في التحليل، نُرجع وصفة فارغة بدلاً من تعطل التطبيق
      // هذا يُسمى Graceful Error Handling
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

  // ============================================================
  // BLOCK 2: toMap() — تحويل Recipe إلى Map لـ Firestore
  //
  // 🔍 متى نستخدم toMap()؟
  //   - عند إضافة وصفة للمفضلة في Firebase
  //   - عند رفع وصفة جديدة من لوحة المسؤول
  // ============================================================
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