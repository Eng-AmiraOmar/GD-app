import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../app_config.dart';
import '../models/recipe.dart';

class ApiService {
  static const String _apiKey = AppConfig.spoonacularApiKey; 
  static const String _baseUrl = AppConfig.spoonacularBaseUrl;

  Future<List<Recipe>> getSafeRecipes(
      {String query = '', String mealType = '', int offset = 0, String diet = ''}) async {
    // بناء الرابط وطلب المعلومات الإضافية (المقادير + السعرات + الخطوات)
    // 🌟 إضافة fillIngredients=true لضمان جلب المكونات كاملة
    String url =
        '$_baseUrl?apiKey=$_apiKey&addRecipeInformation=true&fillIngredients=true&addRecipeNutrition=true&number=10&offset=$offset';

    if (query.isNotEmpty) {
      url += '&query=$query';
    } else {
      url += '&query=healthy';
    }

    if (mealType.isNotEmpty) {
      url += '&type=$mealType';
    }

    // فلتر الحساسية (ديناميكي بناءً على الملف الصحي)
    if (diet.isNotEmpty) {
      url += '&diet=$diet';
    }

    print('-----------------------------------------');
    print('🌐 جاري الاتصال بسيرفر Spoonacular...');

    try {
      final response = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 7));
      List<Recipe> finalRecipes = [];

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        final List<dynamic> results = data['results'];
        
        if (results.isEmpty) {
          print('⚠️ Spoonacular returned empty results. Falling back to Edamam...');
          finalRecipes = await _getEdamamRecipes(query: query, diet: diet);
        } else {
          // Cache only the first page
          if (offset == 0) {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString('cached_recipes', response.body);
          }
          finalRecipes = results.map((json) => _convertSpoonacularToRecipe(json)).toList();
        }
      } else if (response.statusCode == 402) {
        print('⚠️ انتهى حد الاستخدام اليومي لـ Spoonacular. جاري التحويل لـ Edamam...');
        finalRecipes = await _getEdamamRecipes(query: query, diet: diet);
      } else {
        print('⚠️ فشل الاتصال بالسيرفر (${response.statusCode}). جاري التحويل لـ Edamam...');
        finalRecipes = await _getEdamamRecipes(query: query, diet: diet);
      }

      return finalRecipes;
    } catch (e) {
      print('🚨 خطأ في الاتصال: $e');
      return await _loadCachedRecipes();
    }
  }

  // 🌟 Edamam API - Fallback ممتاز (10 آلاف طلب/شهر مجاناً)
  Future<List<Recipe>> _getEdamamRecipes({String query = '', String diet = ''}) async {
    final appId = AppConfig.edamamAppId;
    final appKey = AppConfig.edamamAppKey;
    
    String searchWord = query.isEmpty ? 'healthy' : query;
    String url = 'https://api.edamam.com/api/recipes/v2?type=public&q=$searchWord&app_id=$appId&app_key=$appKey';
    
    // فلتر الحمية لـ Edamam
    if (diet == 'gluten free') {
      url += '&health=gluten-free';
    } else if (diet == 'dairy free') {
      url += '&health=dairy-free';
    } else if (diet == 'vegan') {
      url += '&health=vegan';
    } else if (diet == 'vegetarian') {
      url += '&health=vegetarian';
    } else if (diet == 'low fodmap') {
      url += '&health=fodmap-free'; 
    }

    print('🌍 Edamam: جاري البحث عن: $searchWord');
    try {
      final response = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 7));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final hits = data['hits'] as List<dynamic>?;
        if (hits == null || hits.isEmpty) return await _getTheMealDBRecipes(query: query);
        
        print('✅ Edamam: تم جلب ${hits.length} وصفة');
        return hits.map((hit) {
          final r = hit['recipe'];
          final servings = (r['yield'] ?? 1.0) <= 0 ? 1.0 : (r['yield'] as num).toDouble();
          final totalCal = (r['calories'] ?? 0) as num;
          final calPerServing = (totalCal / servings).round();
          
          return Recipe(
            id: (r['uri'] as String).split('_').last,
            title: r['label'] ?? '',
            imageUrl: r['image'] ?? '',
            calories: calPerServing,
            prepTime: (r['totalTime'] ?? 0) == 0 ? 30 : (r['totalTime'] as num).toInt(),
            category: (r['dishType'] != null && (r['dishType'] as List).isNotEmpty) ? r['dishType'][0].toString() : 'عام',
            ingredients: List<String>.from(r['ingredientLines'] ?? []),
            instructions: ['للاطلاع على الخطوات التفصيلية لهذه الوصفة، يرجى زيارة المصدر الأصلي للوصفة بالضغط على الزر في الأسفل.'],
            suitableFor: List<String>.from(r['healthLabels'] ?? []).take(4).toList(),
            sourceUrl: r['url'],
            advice: 'وجبة صحية وموثوقة من قاعدة بيانات Edamam.',
          );
        }).toList();
      }
    } catch (e) {
      print('🚨 Edamam فشل: $e');
    }
    return await _getTheMealDBRecipes(query: query);
  }

  Future<List<Recipe>> _getTheMealDBRecipes({String query = 'chicken'}) async {
    // TheMealDB يقبل كلمة بحث بسيطة بالإنجليزية مثل chicken, beef, fish
    String searchWord = query.split(' ').first.toLowerCase();
    // إذا كانت الكلمة عامة أو صحية، استخدم كلمات بحث تضمن نتائج من TheMealDB
    if (['healthy', 'gluten', 'dairy', 'low', 'vegan', 'vegetarian', 'easy', ''].contains(searchWord)) {
      final defaultQueries = ['chicken', 'beef', 'fish', 'salad', 'soup'];
      searchWord = defaultQueries[DateTime.now().second % defaultQueries.length];
    }
    final url = 'https://www.themealdb.com/api/json/v1/1/search.php?s=$searchWord';
    print('🌍 TheMealDB: جاري البحث عن: $searchWord');
    try {
      final response = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 7));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final meals = data['meals'] as List<dynamic>?;
        if (meals == null || meals.isEmpty) return await _loadCachedRecipes();
        print('✅ TheMealDB: تم جلب ${meals.length} وصفة');
        return meals.map((m) => Recipe(
          id: m['idMeal'] ?? '',
          title: m['strMeal'] ?? '',
          imageUrl: m['strMealThumb'] ?? '',
          calories: 350, // TheMealDB لا يوفر سعرات، نضع قيمة افتراضية
          prepTime: 30,
          category: m['strCategory'] ?? 'عام',
          ingredients: _extractTheMealDBIngredients(m),
          instructions: (m['strInstructions'] as String? ?? '')
              .split('\n')
              .where((s) => s.trim().isNotEmpty)
              .take(10)
              .toList(),
          suitableFor: [],
          sourceUrl: m['strSource'],
          advice: 'وجبة صحية ومفيدة ومناسبة.',
        )).toList();
      }
    } catch (e) {
      print('🚨 TheMealDB فشل أيضاً: $e');
    }
    return await _loadCachedRecipes();
  }

  List<String> _extractTheMealDBIngredients(Map<String, dynamic> meal) {
    final ingredients = <String>[];
    for (int i = 1; i <= 20; i++) {
      final ingredient = meal['strIngredient$i'];
      final measure = meal['strMeasure$i'];
      if (ingredient != null && ingredient.toString().trim().isNotEmpty) {
        ingredients.add('${measure?.toString().trim() ?? ''} $ingredient'.trim());
      }
    }
    return ingredients;
  }

  // دالة لجلب الوصفات من الكاش في حال انقطاع الإنترنت أو انتهاء ليميت الـ API
  Future<List<Recipe>> _loadCachedRecipes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedData = prefs.getString('cached_recipes');
      if (cachedData != null) {
        final Map<String, dynamic> data = json.decode(cachedData);
        final List<dynamic> results = data['results'];
        print('✅ تم تحميل الوصفات من الذاكرة المحلية بنجاح!');
        return results.map((json) => _convertSpoonacularToRecipe(json)).toList();
      }
    } catch (e) {
      print('❌ لا يوجد داتا في الكاش');
    }
    
    print('📦 تحميل وصفات الطوارئ المحلية...');
    return getEmergencyLocalRecipesSync();
  }

  // 🌟 وصفات طوارئ محلية تظهر عند انتهاء ليميت الـ API 🌟
  List<Recipe> getEmergencyLocalRecipesSync() {
    return [
      Recipe(
        id: 'libyan_1',
        title: 'شربة ليبية صحية (بالدجاج والخضار)',
        imageUrl: 'https://images.unsplash.com/photo-1604152135912-04a022e23696?auto=format&fit=crop&w=800&q=85',
        calories: 250,
        prepTime: 35,
        ingredients: ['صدر دجاج مقطع', 'بصل مبشور', 'طماطم معجون', 'شربة لسان العصفور سمراء', 'نعناع مجفف', 'زيت زيتون'],
        instructions: ['شوح البصل والدجاج في قليل من زيت الزيتون.', 'أضف الطماطم والبهارات والماء واتركها تغلي.', 'أضف الشربة السمراء والنعناع واتركها حتى تنضج.'],
        category: 'شوربات',
        suitableFor: ['صديق للقولون', 'عالي البروتين'],
        advice: 'نسخة صحية من الشربة الليبية، قليلة الدسم وممتازة للهضم.',
        sourceUrl: 'https://spoonacular.com'
      ),
      Recipe(
        id: 'libyan_2',
        title: 'مبطن صحي في الفرن',
        imageUrl: 'https://images.unsplash.com/photo-1585032226651-759b368d7246?auto=format&fit=crop&w=800&q=85',
        calories: 320,
        prepTime: 45,
        ingredients: ['بطاطا مقطعة شرائح', 'لحم عجل مفروم قليل الدسم', 'بقدونس وشبت', 'بصل مبشور', 'بيضة', 'بقسماط أسمر'],
        instructions: ['اخلط اللحم مع البصل والأعشاب والبهارات.', 'احشِ شرائح البطاطا بالخليط.', 'اغمسها في البيض ثم البقسماط، واشويها في الفرن بدلاً من القلي.'],
        category: 'غداء',
        suitableFor: ['خالي من الجلوتين'],
        advice: 'مبطن ليبي أصيل ولكن مطبوخ بالفرن لتقليل الدهون بنسبة 70%.',
        sourceUrl: 'https://spoonacular.com'
      ),
      Recipe(
        id: 'libyan_3',
        title: 'كسكسي ليبي بالخضار',
        imageUrl: 'https://images.unsplash.com/photo-1585937421612-70a008356fbe?auto=format&fit=crop&w=800&q=85',
        calories: 380,
        prepTime: 40,
        ingredients: ['كسكسي قمح كامل', 'قرع أحمر', 'جزر', 'كوسا', 'حمص مسلوق', 'بصل'],
        instructions: ['اطبخ الكسكسي على البخار.', 'جهز مرق الخضار مع البصل والحمص والبهارات الليبية.', 'اسقِ الكسكسي بالمرق وقدمه مع الخضار المطبوخة.'],
        category: 'غداء',
        suitableFor: ['نباتي', 'عالي الألياف'],
        advice: 'مليء بالألياف والفيتامينات، ومثالي كوجبة متكاملة.',
        sourceUrl: 'https://spoonacular.com'
      ),
      Recipe(
        id: 'libyan_4',
        title: 'طاجين جبن ليبي صحي',
        imageUrl: 'https://images.unsplash.com/photo-1628292211915-4ba3d523678d?auto=format&fit=crop&w=800&q=85',
        calories: 290,
        prepTime: 30,
        ingredients: ['صدر دجاج مطبوخ ومفتت', 'بقدونس مفروم', 'بطاطا مسلوقة (بدل المقلية)', 'بيض', 'جبن قليل الدسم'],
        instructions: ['اخلط الدجاج مع البطاطا المسلوقة والبقدونس.', 'أضف البيض والجبن وامزج جيداً.', 'ضعه في طاجين واخبزه في الفرن حتى يحمر.'],
        category: 'عشاء',
        suitableFor: ['عالي البروتين', 'كيتو (بدون بطاطا)'],
        advice: 'بديل صحي رائع للطاجين التقليدي، مليء بالبروتين ومناسب للرياضيين.',
        sourceUrl: 'https://spoonacular.com'
      ),
      Recipe(
        id: 'libyan_5',
        title: 'بسيسة ليبية صحية بزيت الزيتون',
        imageUrl: 'https://images.unsplash.com/photo-1517673400267-0251440c45dc?auto=format&fit=crop&w=800&q=85',
        calories: 220,
        prepTime: 10,
        ingredients: ['دقيق شعير محمص', 'حمص محمص ومطحون', 'عدس محمص', 'زيت زيتون بكر', 'قليل من رب التمر للتحلية'],
        instructions: ['تُخلط المكونات الجافة (الشعير، الحمص، العدس، التوابل) جيداً.', 'يُضاف زيت الزيتون ورب التمر وتُعجن حتى تتماسك قليلاً.', 'تؤكل مع كوب من الشاي الأخضر.'],
        category: 'فطور',
        suitableFor: ['عالي الألياف', 'نباتي'],
        advice: 'وجبة فطور ليبية غنية جداً بالطاقة والألياف الطبيعية التي تشعرك بالشبع طوال اليوم.',
        sourceUrl: 'https://spoonacular.com'
      ),
      Recipe(
        id: 'libyan_6',
        title: 'شكشوكة ليبية صحية',
        imageUrl: 'https://images.unsplash.com/photo-1590412200988-a436970781fa?auto=format&fit=crop&w=800&q=85',
        calories: 260,
        prepTime: 20,
        ingredients: ['بيض', 'بصل مقطع', 'طماطم طازجة مفرومة', 'فلفل أخضر حار (اختياري)', 'ثوم', 'زيت زيتون'],
        instructions: ['شوح البصل والثوم في قليل من زيت الزيتون.', 'أضف الطماطم والفلفل واتركها تتسبك على نار هادئة.', 'أضف البيض وغطِ المقلاة حتى ينضج.'],
        category: 'فطور',
        suitableFor: ['كيتو', 'عالي البروتين'],
        advice: 'فطور بروتيني ممتاز، خالي من اللحوم المصنعة أو القديد الدسم.',
        sourceUrl: 'https://spoonacular.com'
      ),
      Recipe(
        id: 'libyan_7',
        title: 'عصيدة شوفان برب التمر',
        imageUrl: 'https://images.unsplash.com/photo-1586444248902-2f64eddc13df?auto=format&fit=crop&w=800&q=85',
        calories: 280,
        prepTime: 15,
        ingredients: ['دقيق الشوفان (بدل الدقيق الأبيض)', 'ماء مغلي', 'رشة ملح', 'رب التمر (عسل التمر الطبيعي)', 'زيت زيتون (بدل الزبدة)'],
        instructions: ['يُغلى الماء مع الملح، ثم يُضاف دقيق الشوفان تدريجياً مع التحريك المستمر والسريع (التعصيد).', 'تُشكل العصيدة وتُقدم دافئة.', 'يُصب حولها زيت الزيتون ورب التمر.'],
        category: 'تحلية',
        suitableFor: ['صديق للقولون', 'نباتي'],
        advice: 'نسخة صحية جداً من العصيدة الليبية، خفيفة على المعدة ولا ترفع السكر بسرعة.',
        sourceUrl: 'https://spoonacular.com'
      ),
      Recipe(
        id: 'libyan_8',
        title: 'مقروض ليبي مخبوز (بالشوفان)',
        imageUrl: 'https://images.unsplash.com/photo-1579619171098-b64893798c8f?auto=format&fit=crop&w=800&q=85',
        calories: 190,
        prepTime: 50,
        ingredients: ['سميد أسمر', 'دقيق الشوفان', 'تمر معجون (للحشو)', 'زيت زيتون (بدل السمن)', 'ماء زهر'],
        instructions: ['يُعجن السميد والشوفان بالزيت وماء الزهر.', 'يُحشى العجين بالتمر ويُشكل ويُقطع.', 'يُخبز في الفرن بدلاً من القلي، ويُحلى بقليل من العسل الطبيعي بدل القطر.'],
        category: 'تحلية',
        suitableFor: ['نباتي'],
        advice: 'حلوى ليبية أصيلة تم تعديلها لتكون مخبوزة وقليلة السكريات.',
        sourceUrl: 'https://spoonacular.com'
      ),
      Recipe(
        id: 'libyan_9',
        title: 'سلاطة مشوية ليبية',
        imageUrl: 'https://images.unsplash.com/photo-1512149177596-f817c7ef5d4c?auto=format&fit=crop&w=800&q=85',
        calories: 120,
        prepTime: 30,
        ingredients: ['طماطم', 'فلفل أخضر', 'بصل', 'ثوم', 'زيت زيتون', 'كمون وكروية'],
        instructions: ['اشوِ الخضار في الفرن أو على الفحم حتى تنضج.', 'قشر الخضار واهرسها جيداً في المهراس أو الخلاط الخشن.', 'تبلها بزيت الزيتون والكمون.'],
        category: 'وجبات خفيفة',
        suitableFor: ['كيتو', 'نباتي', 'قليل السعرات'],
        advice: 'وجبة خفيفة ومقبلات صحية جداً، خالية تماماً من الدهون الضارة وممتازة للهضم.',
        sourceUrl: 'https://spoonacular.com'
      ),
      Recipe(
        id: 'libyan_10',
        title: 'رشدة كسكاس صحية بالخضار',
        imageUrl: 'https://images.unsplash.com/photo-1621510456681-2330135e5871?auto=format&fit=crop&w=800&q=85',
        calories: 340,
        prepTime: 40,
        ingredients: ['رشدة (مكرونة شعيرية رفيعة)', 'حمص مسلوق', 'جزر وقرع', 'بصل شرائح', 'بهارات ليبية (بزار)'],
        instructions: ['تُبخر الرشدة على الكسكاس مرتين لتنضج بالبخار.', 'تُجهز صلصة خفيفة بالبصل والخضار والحمص (البصلة) بدون تكثير الزيت.', 'تُسقى الرشدة بالقليل من الصلصة وتُقدم.'],
        category: 'عشاء',
        suitableFor: ['نباتي'],
        advice: 'عشاء ليبي خفيف، يعتمد على الطبخ بالبخار الذي يحافظ على العناصر الغذائية.',
        sourceUrl: 'https://spoonacular.com'
      ),
      Recipe(
        id: 'libyan_11',
        title: 'البازين الصحي بدقيق الشعير',
        imageUrl: 'https://images.unsplash.com/photo-1541518763669-27fef04b14e8?auto=format&fit=crop&w=800&q=85',
        calories: 390,
        prepTime: 50,
        ingredients: ['دقيق شعير خالص', 'لحم عجل بدون دهن', 'طماطم طازجة مفرومة', 'حمص مسلوق', 'بطاطا مسلوقة', 'بيضة مسلوقة', 'زيت زيتون'],
        instructions: ['يُغلى دقيق الشعير في الماء ويعصد جيدا بالمعصاد حتى يتشكل القرص.', 'تطهى الصلصة الحمراء خفيفة بزيت الزيتون والحمص واللحم الهبر.', 'يُسكب المرق حول القرص ويُزين بالبيض المسلوق والبطاطا.'],
        category: 'غداء',
        suitableFor: ['عالي الألياف', 'صديق للقولون'],
        advice: 'البازين بالشعير غني جداً بألياف البيتا-جلوكان التي تخفض الكوليسترول وتنظم سكر الدم.',
        sourceUrl: 'https://spoonacular.com'
      ),
      Recipe(
        id: 'libyan_12',
        title: 'عصبان صحي مخبوز في الفرن',
        imageUrl: 'https://images.unsplash.com/photo-1544025162-d76694265947?auto=format&fit=crop&w=800&q=85',
        calories: 330,
        prepTime: 60,
        ingredients: ['بقدونس وشبت وشبت أخضر', 'بصل مفروم', 'طماطم طازجة', 'أرز بني', 'قطع لحم وكبدة صغيرة بدون دسم', 'بهارات عصبان (حرارات وشوشة)'],
        instructions: ['تُخلط الأعشاب المفرومة بكثرة مع الأرز البني واللحم والبهارات.', 'تُحشى الأمعاء المنظفة جيداً أو تُلف بقطع خفيفة.', 'تُسلق ثم تُحمر في الفرن بدلاً من القلي بالزيت.'],
        category: 'غداء',
        suitableFor: ['عالي البروتين', 'غني بالحديد'],
        advice: 'نسخة صحية جداً غنية بالأعشاب الخضراء والأرز البني وتطبخ بالفرن لتقليل الدهون.',
        sourceUrl: 'https://spoonacular.com'
      ),
      Recipe(
        id: 'libyan_13',
        title: 'كمونية ليبية صحية بالكمون والحمص',
        imageUrl: 'https://images.unsplash.com/photo-1546833999-b9f581a1996d?auto=format&fit=crop&w=800&q=85',
        calories: 310,
        prepTime: 35,
        ingredients: ['لحم كبدة وقلب هبر', 'ثوم مفروم', 'كمون حوت وكروية', 'حمص مسلوق', 'طماطم معجون', 'زيت زيتون'],
        instructions: ['يُشوح الثوم مع الكبدة واللحم في قليل من زيت الزيتون.', 'تُضاف التوابل والكمون العطري والحمص والماء.', 'تترك لتتسبك على نار هادئة حتى تنضج.'],
        category: 'غداء',
        suitableFor: ['عالي البروتين', 'غني بالحديد'],
        advice: 'وجبة ممتازة جداً لمن يعانون من أنيميا نقص الحديد ومرضى فقر الدم.',
        sourceUrl: 'https://spoonacular.com'
      ),
      Recipe(
        id: 'libyan_14',
        title: 'طبيخة فاصوليا ليبية بالخضار',
        imageUrl: 'https://images.unsplash.com/photo-1540420773420-3366772f4999?auto=format&fit=crop&w=800&q=85',
        calories: 270,
        prepTime: 40,
        ingredients: ['فاصوليا بيضاء مسلوقة', 'بصل مفروم', 'ثوم وكسبرة خضراء', 'طماطم مفرومة', 'زيت زيتون', 'كمون'],
        instructions: ['يُشوح البصل والثوم والكسبرة بزيت الزيتون.', 'تُضاف الفاصوليا المسلوقة والطماطم والماء.', 'تُترك لتتسبك وتُقدم دافئة مع خبز القمح الكامل.'],
        category: 'غداء',
        suitableFor: ['نباتي', 'عالي البروتين النباتي', 'صديق للقلب'],
        advice: 'الفاصوليا مليئة بالبروتين النباتي والألياف القابلة للذوبان المفيدة لصحة الشرايين.',
        sourceUrl: 'https://spoonacular.com'
      ),
      Recipe(
        id: 'local_1',
        title: 'سلطة الكينوا مع الخضار المشوية',
        imageUrl: 'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?auto=format&fit=crop&w=400&q=80',
        calories: 320,
        prepTime: 20,
        ingredients: ['1 كوب كينوا مطبوخة', 'كوسا مشوية', 'باذنجان', 'فلفل ملون', 'زيت زيتون', 'ليمون'],
        instructions: ['اغسل الكينوا جيداً واطبخها.', 'اشوِ الخضار في الفرن مع قليل من زيت الزيتون.', 'اخلط الكل مع الليمون وزيت الزيتون.'],
        category: 'سلطات',
        suitableFor: ['خالي من الجلوتين', 'نباتي'],
        advice: 'وجبة غنية بالألياف ومريحة جداً للقولون.',
        sourceUrl: 'https://spoonacular.com'
      ),
      Recipe(
        id: 'local_2',
        title: 'شوربة الشوفان الصحية',
        imageUrl: 'https://images.unsplash.com/photo-1547592166-23ac45744acd?auto=format&fit=crop&w=400&q=80',
        calories: 210,
        prepTime: 15,
        ingredients: ['نصف كوب شوفان كامل', 'بصل مفروم', 'مرق دجاج طبيعي', 'كركم', 'ملح خفيف'],
        instructions: ['قلب البصل مع قليل من الماء أو الزيت.', 'أضف الشوفان والمرق والبهارات.', 'اتركها تغلي حتى تنضج.'],
        category: 'شوربات',
        suitableFor: ['صديق للقولون'],
        advice: 'ممتازة لتهدئة المعدة وتقوية المناعة.',
        sourceUrl: 'https://spoonacular.com'
      ),
      Recipe(
        id: 'local_3',
        title: 'سمك السلمون المشوي بالليمون',
        imageUrl: 'https://images.unsplash.com/photo-1467003909585-2f8a72700288?auto=format&fit=crop&w=400&q=80',
        calories: 450,
        prepTime: 25,
        ingredients: ['شريحة سلمون طازجة', 'إكليل الجبل', 'شرائح ليمون', 'ثوم مهروس'],
        instructions: ['تبل السمك بالثوم والليمون.', 'ضعه في الفرن لمدة 15-20 دقيقة.', 'زينه بإكليل الجبل.'],
        category: 'غداء',
        suitableFor: ['كيتو', 'خالي من الجلوتين'],
        advice: 'غني بالأوميغا 3 الضروري لصحة القلب والأعصاب.',
        sourceUrl: 'https://spoonacular.com'
      ),
      Recipe(
        id: 'local_4',
        title: 'عجة البيض بالخضار',
        imageUrl: 'https://images.unsplash.com/photo-1510693206972-df098362cb41?auto=format&fit=crop&w=400&q=80',
        calories: 280,
        prepTime: 10,
        ingredients: ['3 بيضات', 'بصل مفروم', 'طماطم مقطعة', 'بقدونس', 'فلفل أسود'],
        instructions: ['اخفق البيض مع الملح والفلفل.', 'قلب الخضار في مقلاة مع زيت قليل.', 'أضف البيض واتركه حتى ينضج.'],
        category: 'فطور',
        suitableFor: ['كيتو', 'خالي من الجلوتين'],
        advice: 'وجبة غنية بالبروتين ومناسبة لبداية اليوم.',
        sourceUrl: 'https://spoonacular.com'
      ),
      Recipe(
        id: 'local_5',
        title: 'شوربة عدس بالليمون',
        imageUrl: 'https://images.unsplash.com/photo-1547592166-23ac45744acd?auto=format&fit=crop&w=400&q=80',
        calories: 250,
        prepTime: 30,
        ingredients: ['1 كوب عدس', 'بصل', 'ثوم', 'كمون', 'ليمون'],
        instructions: ['اطبخ العدس في مرق حتى يصبح طرياً.', 'قلب البصل والثوم ثم أضفه للعدس.', 'عصر الليمون قبل التقديم.'],
        category: 'شوربات',
        suitableFor: ['نباتي', 'خالي من الجلوتين'],
        advice: 'مصدر نباتي ممتاز للبروتين والألياف.',
        sourceUrl: 'https://spoonacular.com'
      ),
      Recipe(
        id: 'local_6',
        title: 'دجاج مشوي بالأعشاب',
        imageUrl: 'https://images.unsplash.com/photo-1598103442097-8b74394b95c6?auto=format&fit=crop&w=400&q=80',
        calories: 380,
        prepTime: 40,
        ingredients: ['صدر دجاج', 'إكليل الجبل', 'ثوم', 'زيت زيتون'],
        instructions: ['تتبيل الدجاج بالأعشاب والثوم.', 'شويه في الفرن لمدة 30 دقيقة.'],
        category: 'غداء',
        suitableFor: ['كيتو', 'خالي من الجلوتين'],
        advice: 'وجبة أساسية متوازنة ومغذية.',
        sourceUrl: 'https://spoonacular.com'
      ),
      Recipe(
        id: 'local_7',
        title: 'سلطة خضراء مع التونة',
        imageUrl: 'https://images.unsplash.com/photo-1540189549336-e6e99c3675fe?auto=format&fit=crop&w=400&q=80',
        calories: 220,
        prepTime: 10,
        ingredients: ['تونة', 'خس', 'خيار', 'طماطم', 'ليمون'],
        instructions: ['قطع الخضار وضع التونة فوقها.', 'أضف عصرة ليمون وزيت زيتون.'],
        category: 'سلطات',
        suitableFor: ['كيتو', 'خالي من الجلوتين'],
        advice: 'خيار سريع وخفيف لوجبة الغداء.',
        sourceUrl: 'https://spoonacular.com'
      ),
      Recipe(
        id: 'local_8',
        title: 'أرز بالخضار',
        imageUrl: 'https://images.unsplash.com/photo-1536304993881-ff6e9e73a62f?auto=format&fit=crop&w=400&q=80',
        calories: 310,
        prepTime: 25,
        ingredients: ['أرز', 'جزر', 'بازلاء', 'بصل', 'كركم'],
        instructions: ['اطبخ الأرز مع الكركم.', 'قلب الخضار وضعها فوق الأرز.'],
        category: 'نباتي',
        suitableFor: ['نباتي'],
        advice: 'وجبة كربوهيدرات معقدة توفر طاقة مستمرة.',
        sourceUrl: 'https://spoonacular.com'
      ),
      Recipe(
        id: 'local_9',
        title: 'فاصوليا خضراء بالثوم',
        imageUrl: 'https://images.unsplash.com/photo-1597362925123-77861d3fbac7?auto=format&fit=crop&w=400&q=80',
        calories: 150,
        prepTime: 15,
        ingredients: ['فاصوليا خضراء', 'ثوم', 'زيت زيتون', 'ملح'],
        instructions: ['سلق الفاصوليا، ثم تقليبها مع الثوم والزيت.'],
        category: 'جانبي',
        suitableFor: ['نباتي', 'خالي من الجلوتين'],
        advice: 'طبق جانبي صحي وغني بالفيتامينات.',
        sourceUrl: 'https://spoonacular.com'
      ),
      Recipe(
        id: 'local_10',
        title: 'زبادي مع فواكه',
        imageUrl: 'https://images.unsplash.com/photo-1488477181946-6428a0291777?auto=format&fit=crop&w=400&q=80',
        calories: 180,
        prepTime: 5,
        ingredients: ['زبادي', 'موز', 'تفاح', 'عسل'],
        instructions: ['خلط الفواكه المقطعة مع الزبادي وإضافة العسل.'],
        category: 'تحلية',
        suitableFor: ['نباتي'],
        advice: 'وجبة خفيفة ومغذية جداً.',
        sourceUrl: 'https://spoonacular.com'
      ),
    ];
  }

  // 🌟 قاموس ترجمة سريع للمكونات من العربية للإنجليزية
  String _translateIngredientToEnglish(String ingredient) {
    Map<String, String> dict = {
      'طماطم': 'tomato', 'بصل': 'onion', 'ثوم': 'garlic', 'بطاطا': 'potato', 'بطاطس': 'potato',
      'دجاج': 'chicken', 'لحم': 'meat', 'لحم بقر': 'beef', 'بيض': 'egg', 'حليب': 'milk',
      'جبن': 'cheese', 'جبنة': 'cheese', 'جزر': 'carrot', 'خيار': 'cucumber', 'فلفل': 'pepper',
      'رز': 'rice', 'أرز': 'rice', 'مكرونة': 'pasta', 'معكرونة': 'pasta', 'زيت': 'oil',
      'زيت زيتون': 'olive oil', 'زبدة': 'butter', 'دقيق': 'flour', 'سكر': 'sugar', 'ملح': 'salt',
      'تفاح': 'apple', 'موز': 'banana', 'برتقال': 'orange', 'ليمون': 'lemon', 'سمك': 'fish',
      'تونة': 'tuna', 'شوفان': 'oats', 'عدس': 'lentils', 'حمص': 'chickpeas', 'فول': 'beans',
      'لحم مفروم': 'ground beef', 'فطر': 'mushroom', 'مشروم': 'mushroom', 'سبانخ': 'spinach',
      'باذنجان': 'eggplant', 'كوسا': 'zucchini', 'قرع': 'pumpkin', 'عسل': 'honey',
    };
    String cleanWord = ingredient.toLowerCase().trim();
    return dict[cleanWord] ?? cleanWord;
  }

  // 🌟 دالة جلب الوصفات بناءً على المكونات (مخطط الطهي) 🌟
  Future<List<Recipe>> getRecipesByIngredientsList(
      List<String> ingredients) async {
    
    // ترجمة المكونات إلى الإنجليزية لأن الـ API لا يفهم العربية
    List<String> translatedIngredients = ingredients.map((e) => _translateIngredientToEnglish(e)).toList();

    // دمج المكونات بفاصلة (مثال: tomato,egg,onion)
    String ingredientsQuery = translatedIngredients.join(',');

    // استخدام includeIngredients للبحث عن وصفات تحتوي على هذه المكونات
    String url =
        '$_baseUrl?apiKey=$_apiKey&includeIngredients=$ingredientsQuery&addRecipeInformation=true&fillIngredients=true&addRecipeNutrition=true&number=10&sort=max-used-ingredients';

    print('-----------------------------------------');
    print('🥗 جاري البحث في مخطط الطهي عن: $ingredientsQuery');

    try {
      final response = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 7));

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        final List<dynamic> results = data['results'];

        print('✅ وجدنا ${results.length} وصفة تحتوي على هذه المكونات!');
        if (results.isNotEmpty) {
          return results.map((json) => _convertSpoonacularToRecipe(json)).toList();
        }
        // إذا كانت النتائج فارغة حتى مع 200، جرب TheMealDB
        return await _searchTheMealDBByIngredients(translatedIngredients);
      } else if (response.statusCode == 402) {
        print('⚠️ انتهى حد الاستخدام. جاري البحث في TheMealDB...');
        return await _searchTheMealDBByIngredients(translatedIngredients);
      } else {
        print('❌ السيرفر رفض الطلب! (${response.statusCode})');
        return await _searchTheMealDBByIngredients(translatedIngredients);
      }
    } catch (e) {
      print('🚨 خطأ في الاتصال: $e');
      return await _searchTheMealDBByIngredients(translatedIngredients);
    }
  }

  // 🌟 البحث في TheMealDB بكل مكون على حدة وجمع النتائج (مجاني بلا حد!)
  Future<List<Recipe>> _searchTheMealDBByIngredients(List<String> ingredients) async {
    final Set<String> seenIds = {};
    final List<Recipe> allRecipes = [];

    for (final ingredient in ingredients) {
      try {
        // TheMealDB يدعم البحث بالمكون مباشرة عبر filter.php?i=
        final filterUrl = 'https://www.themealdb.com/api/json/v1/1/filter.php?i=$ingredient';
        print('🔍 TheMealDB: بحث بمكون: $ingredient');
        final filterResponse = await http.get(Uri.parse(filterUrl)).timeout(const Duration(seconds: 5));

        if (filterResponse.statusCode == 200) {
          final data = json.decode(filterResponse.body);
          final meals = data['meals'] as List<dynamic>?;
          if (meals == null) continue;

          for (final m in meals.take(5)) {
            final id = m['idMeal']?.toString() ?? '';
            if (id.isEmpty || seenIds.contains(id)) continue;
            seenIds.add(id);

            // جلب تفاصيل الوصفة كاملة
            final detailUrl = 'https://www.themealdb.com/api/json/v1/1/lookup.php?i=$id';
            final detailResponse = await http.get(Uri.parse(detailUrl)).timeout(const Duration(seconds: 5));

            if (detailResponse.statusCode == 200) {
              final detailData = json.decode(detailResponse.body);
              final detailMeals = detailData['meals'] as List<dynamic>?;
              if (detailMeals != null && detailMeals.isNotEmpty) {
                final meal = detailMeals.first;
                allRecipes.add(Recipe(
                  id: meal['idMeal'] ?? '',
                  title: meal['strMeal'] ?? '',
                  imageUrl: meal['strMealThumb'] ?? '',
                  calories: 350,
                  prepTime: 30,
                  category: meal['strCategory'] ?? 'عام',
                  ingredients: _extractTheMealDBIngredients(meal),
                  instructions: (meal['strInstructions'] as String? ?? '')
                      .split('\n')
                      .where((s) => s.trim().isNotEmpty)
                      .take(10)
                      .toList(),
                  suitableFor: [],
                  sourceUrl: meal['strSource'],
                  advice: 'وصفة صحية من قاعدة بيانات TheMealDB.',
                ));
              }
            }
            if (allRecipes.length >= 10) break;
          }
        }
      } catch (e) {
        print('⚠️ TheMealDB فشل للمكون $ingredient: $e');
      }
      if (allRecipes.length >= 10) break;
    }

    if (allRecipes.isNotEmpty) {
      print('✅ TheMealDB: تم جلب ${allRecipes.length} وصفة بالمكونات المطلوبة');
      return allRecipes;
    }

    // آخر خيار: الوصفات المحلية
    print('📦 تحميل وصفات الطوارئ المحلية...');
    return _searchEmergencyLocalRecipes(ingredients);
  }

  // 🌟 دالة للبحث في وصفات الطوارئ المحلية بناءً على المكونات
  List<Recipe> _searchEmergencyLocalRecipes(List<String> ingredients) {
    final localRecipes = getEmergencyLocalRecipesSync();
    if (ingredients.isEmpty) return localRecipes;

    // تصفية الوصفات: جلب الوصفات التي تحتوي على أي من المكونات المطلوبة
    final matchedRecipes = localRecipes.where((recipe) {
      final recipeIngredientsStr = recipe.ingredients.join(' ').toLowerCase();
      for (var ingredient in ingredients) {
        // نترجم بعض الكلمات الشائعة للبحث في العربي (بسيط)
        String translated = ingredient.toLowerCase();
        if (translated.contains('tomato')) translated = 'طماطم';
        if (translated.contains('egg')) translated = 'بيض';
        if (translated.contains('onion')) translated = 'بصل';
        if (translated.contains('fish') || translated.contains('salmon')) translated = 'سمك';
        if (translated.contains('chicken')) translated = 'دجاج';
        if (translated.contains('lemon')) translated = 'ليمون';
        if (translated.contains('oat')) translated = 'شوفان';
        
        if (recipeIngredientsStr.contains(translated)) {
          return true;
        }
      }
      return false;
    }).toList();

    // إذا لم نجد شيء مطابق، نرجع كل الوصفات الطوارئ
    return matchedRecipes.isNotEmpty ? matchedRecipes : localRecipes;
  }

  // دالة تحويل بيانات Spoonacular إلى الـ Model بتاعنا
  Recipe _convertSpoonacularToRecipe(Map<String, dynamic> recipeData) {
    // 1. استخراج السعرات الحرارية من داخل المصفوفة المعقدة
    int calories = 0;
    if (recipeData['nutrition'] != null &&
        recipeData['nutrition']['nutrients'] != null) {
      var nutrientList = recipeData['nutrition']['nutrients'] as List;
      for (var nutrient in nutrientList) {
        if (nutrient['name'] == 'Calories') {
          calories = (nutrient['amount'] as num).toInt();
          break;
        }
      }
    }

    // 2. استخراج المقادير (محاولة جلبها من مكانين مختلفين لضمان الدقة)
    List<String> ingredientsList = [];
    if (recipeData['extendedIngredients'] != null) {
      ingredientsList = (recipeData['extendedIngredients'] as List)
          .map((e) => e['original'].toString())
          .toList();
    } else if (recipeData['usedIngredients'] != null ||
        recipeData['missedIngredients'] != null) {
      // لمحركات البحث بالمكونات
      final used = (recipeData['usedIngredients'] as List?)
              ?.map((e) => e['original'].toString())
              .toList() ??
          [];
      final missed = (recipeData['missedIngredients'] as List?)
              ?.map((e) => e['original'].toString())
              .toList() ??
          [];
      ingredientsList = [...used, ...missed];
    }

    // 3. استخراج خطوات التحضير
    List<String> instructionsList = [];
    
    // محاولة 1: الخطوات المحللة (Analyzed Instructions) - جلب جميع الخطوات من كل المجموعات
    if (recipeData['analyzedInstructions'] != null &&
        (recipeData['analyzedInstructions'] as List).isNotEmpty) {
      for (var instructionSet in (recipeData['analyzedInstructions'] as List)) {
        if (instructionSet['steps'] != null) {
          var steps = instructionSet['steps'] as List;
          instructionsList.addAll(steps.map((e) => e['step'].toString()).toList());
        }
      }
    } 
    
    // محاولة 2: إذا كانت القائمة لا تزال فارغة، نحاول مع الحقل الخام (instructions)
    if (instructionsList.isEmpty && recipeData['instructions'] != null && recipeData['instructions'].toString().isNotEmpty) {
      String rawInstructions = recipeData['instructions'].toString();
      // تنظيف النص من أكواد HTML
      rawInstructions = rawInstructions.replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), ' ');
      // تقسيم النص بناءً على النقطة المتبوعة بمسافة، أو الأرقام المتسلسلة، أو السطور الجديدة
      instructionsList = rawInstructions
          .split(RegExp(r'(?<=[.!?])\s+|(?=\d+\.)|\n'))
          .map((s) => s.trim())
          .where((s) => s.length > 5 && !RegExp(r'^\d+$').hasMatch(s))
          .toList();
    }

    // إذا لم نجد شيئاً بعد كل المحاولات
    if (instructionsList.isEmpty) {
      instructionsList = ['الخطوات متوفرة في رابط الوصفة الأصلي فقط حالياً.'];
    }

    return Recipe(
      id: recipeData['id']?.toString() ?? DateTime.now().toString(),
      title: recipeData['title'] ?? 'وصفة غير معروفة',
      imageUrl: recipeData['image'] ?? 'https://via.placeholder.com/150',
      calories: calories,
      prepTime: recipeData['readyInMinutes'] ?? 15,
      ingredients: ingredientsList,
      instructions: instructionsList,
      category: (recipeData['dishTypes'] as List<dynamic>?)?.isNotEmpty == true
          ? recipeData['dishTypes'][0].toString()
          : 'عام',
      suitableFor: (recipeData['diets'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      advice: 'هذه الوجبة آمنة ومختارة خصيصاً لحساسية المعدة.',
      sourceUrl: recipeData['sourceUrl']?.toString(),
    );
  }
}