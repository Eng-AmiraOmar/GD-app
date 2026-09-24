// ============================================================
// : screens/admin_panel_screen.dart
// :    ()
// : Screen Layer      
//
//      
//   1.    (Tabs)   :
//      -  (Products)
//      -  (Stores)
//      -  (Notifications)
//      -   (Libyan Recipes)
//      -   (Healthy Alternatives)
//   2.      (   ).
//   3.         ( ).
//   4.      ImgBB     Firestore.
// ============================================================
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:firebase_auth/firebase_auth.dart';
import '../app_config.dart';
import 'package:fl_chart/fl_chart.dart';
import '../widgets/custom_back_button.dart';

class AdminPanelScreen extends StatefulWidget {
  const AdminPanelScreen({super.key});

  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen> {
  // Product Form
  final _productFormKey = GlobalKey<FormState>();
  final TextEditingController _pNameController = TextEditingController();
  final TextEditingController _pPriceController = TextEditingController();
  final TextEditingController _pDescController = TextEditingController();
  final TextEditingController _pStoreController = TextEditingController();
  String _selectedCategory = 'طبيعي';
  final List<String> _categories = ['طبيعي', 'مكملات', 'نشويات صحية', 'مخبوزات', 'مشروبات', 'عناية شخصية'];
  XFile? _pImageFile;

  // Store Form
  final _storeFormKey = GlobalKey<FormState>();
  final TextEditingController _sNameController = TextEditingController();
  final TextEditingController _sAddressController = TextEditingController();
  final TextEditingController _sMapUrlController = TextEditingController();
  XFile? _sImageFile;
  bool _isOnlineStore = false;

  // Notification Form
  final _notifFormKey = GlobalKey<FormState>();
  final TextEditingController _nTitleController = TextEditingController();
  final TextEditingController _nBodyController = TextEditingController();
  String _selectedTargetAudience = 'الكل';
  String _selectedNotifCategory = 'تنبيه صحي';
  final List<String> _audiences = ['الكل', 'مرضى القولون', 'حساسية الجلوتين', 'حساسية اللاكتوز', 'مرضى السكري', 'حموضة المعدة'];
  final List<String> _notifCategories = ['تنبيه صحي', 'عرض خاص', 'نصيحة غذائية', 'تحديث هام'];

  // Libyan Recipe Form
  final _recipeFormKey = GlobalKey<FormState>();
  final TextEditingController _rTitleController = TextEditingController();
  final TextEditingController _rCaloriesController = TextEditingController();
  final TextEditingController _rTimeController = TextEditingController();
  final TextEditingController _rIngredientsController = TextEditingController();
  final TextEditingController _rInstructionsController = TextEditingController();
  final TextEditingController _rAdviceController = TextEditingController();
  XFile? _rImageFile;

  // Healthy Alternatives Form
  final _altFormKey = GlobalKey<FormState>();
  final TextEditingController _altOriginalNameCtrl = TextEditingController();
  final TextEditingController _altAlternativeNameCtrl = TextEditingController();
  final TextEditingController _altReasonCtrl = TextEditingController();
  XFile? _altOriginalImageFile;
  XFile? _altAlternativeImageFile;

  bool _isLoading = false;
  static const kPrimaryColor = Color(0xFF1E6F5C);

  Future<void> _pickImage(int type) async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (picked != null) {
      setState(() {
        if (type == 0) { _pImageFile = picked; }
        else if (type == 1) { _sImageFile = picked; }
        else if (type == 2) { _rImageFile = picked; }
        else if (type == 3) { _altOriginalImageFile = picked; }
        else if (type == 4) { _altAlternativeImageFile = picked; }
      });
    }
  }

  Future<void> _uploadProduct() async {
    if (!_productFormKey.currentState!.validate()) return;
    if (_pImageFile == null) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الرجاء اختيار صورة!'))); return; }
    setState(() => _isLoading = true);
    try {
      final imageUrl = await _uploadImageToImgbb(_pImageFile!);
      if (imageUrl == null) throw Exception('شل الرع إلى ImgBB');
      await FirebaseFirestore.instance.collection('products').add({
        'name': _pNameController.text.trim(),
        'price': double.tryParse(_pPriceController.text) ?? 0.0,
        'category': _selectedCategory,
        'storeName': _pStoreController.text.trim(),
        'description': _pDescController.text.trim(),
        'imageUrl': imageUrl,
        'isHealthy': true,
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم النشر بنجاح! ✅'), backgroundColor: kPrimaryColor));
        _pNameController.clear(); _pPriceController.clear(); _pDescController.clear(); _pStoreController.clear();
        setState(() { _pImageFile = null; _selectedCategory = 'طبيعي'; });
      }
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e'))); }
    finally { if (mounted) setState(() => _isLoading = false); }
  }

  // ─── دوال نظام المراجعة ────────────────────────────────────────────
  Future<void> _approveItem(DocumentReference ref) async {
    setState(() => _isLoading = true);
    try {
      await ref.update({'status': 'approved'});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ تم اعتماد العنصر وسيظهر للمستخدمين الآن'), backgroundColor: Color(0xFF1E6F5C)),
        );
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _rejectItem(DocumentReference ref) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تأكيد الرض والحذ 🗑', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
        content: const Text('هل أنت متأكد من حذ هذا العنصر نهائياً من قاعدة البيانات والتنبيهات؟', style: TextStyle(fontFamily: 'Tajawal')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذ نهائي 🗑'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    setState(() => _isLoading = true);
    try {
      await ref.delete();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('🗑 تم حذ العنصر نهائياً بنجاح ولن يظهر مجدداً'), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ أثناء الحذ: $e'), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _rejectAllPending(String collection) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذ جميع المعلقات 🗑', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
        content: const Text('هل أنت متأكد من حذ جميع العناصر التي تنتظر المواقة دعة واحدة؟ لن تظهر ي التنبيهات مجدداً.', style: TextStyle(fontFamily: 'Tajawal')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('نعم، احذ الكل 🗑'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    setState(() => _isLoading = true);
    try {
      final snap = await FirebaseFirestore.instance.collection(collection).where('status', isEqualTo: 'pending').get();
      final batch = FirebaseFirestore.instance.batch();
      for (final doc in snap.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('🗑 تم حذ ${snap.docs.length} عنصر نهائياً بنجاح'), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }


  Future<void> _seedDummyProducts() async {
    setState(() => _isLoading = true);
    try {
      final List<Map<String, dynamic>> dummyProducts = [
        {
          'name': 'خبز شوان صحي',
          'price': 5.0,
          'category': 'مخبوزات',
          'storeName': 'مخبز الطبيعة',
          'description': 'خبز مصنوع من الشوان الخالص بدون دقيق أبيض، مناسب للدايت ولمرضى السكري.',
          'imageUrl': 'https://images.unsplash.com/photo-1509440159596-0249088772ff?w=400&q=80',
          'isHealthy': true,
        },
        {
          'name': 'عسل سدر طبيعي 100%',
          'price': 45.0,
          'category': 'طبيعي',
          'storeName': 'مناحل الشاء',
          'description': 'عسل سدر أصلي ممتاز لتقوية المناعة وتخي السعال، خالي من السكر الصناعي.',
          'imageUrl': 'https://images.unsplash.com/photo-1587049352846-4a222e784d38?w=400&q=80',
          'isHealthy': true,
        },
        {
          'name': 'شاي الماتشا الياباني',
          'price': 35.0,
          'category': 'مشروبات',
          'storeName': 'عطارة الصحة',
          'description': 'شاي ماتشا عضوي يساعد على حرق الدهون ويزيد من التركيز.',
          'imageUrl': 'https://images.unsplash.com/photo-1582793988951-9aed5509eb97?w=400&q=80',
          'isHealthy': true,
        },
        {
          'name': 'بروتين مصل اللبن (Whey)',
          'price': 120.0,
          'category': 'مكملات',
          'storeName': 'عالم المكملات',
          'description': 'بروتين سريع الامتصاص لبناء العضلات، خالي من السكر المضا.',
          'imageUrl': 'https://images.unsplash.com/photo-1593095948071-474c5cc2989d?w=400&q=80',
          'isHealthy': true,
        },
        {
          'name': 'زبدة ول سوداني طبيعية',
          'price': 15.0,
          'category': 'طبيعي',
          'storeName': 'سوبر ماركت الطبيعة',
          'description': 'زبدة ول سوداني خالية من الزيوت المهدرجة والسكر.',
          'imageUrl': 'https://images.unsplash.com/photo-1586796336151-5182cb058e11?w=400&q=80',
          'isHealthy': true,
        },
        {
          'name': 'زيت زيتون بكر ممتاز',
          'price': 25.0,
          'category': 'طبيعي',
          'storeName': 'معصرة الجبل',
          'description': 'زيت زيتون عصرة أولى على البارد، صحي جداً للقلب.',
          'imageUrl': 'https://images.unsplash.com/photo-1474979266404-7eaacbcd87c5?w=400&q=80',
          'isHealthy': true,
        }
      ];

      final batch = FirebaseFirestore.instance.batch();
      for (final item in dummyProducts) {
        final ref = FirebaseFirestore.instance.collection('products').doc();
        batch.set(ref, {...item, 'createdAt': FieldValue.serverTimestamp()});
      }
      await batch.commit();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم إضاة منتجات تجريبية بنجاح! 📦'), backgroundColor: kPrimaryColor)
        );
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _uploadStore() async {
    if (!_storeFormKey.currentState!.validate()) return;
    if (_sImageFile == null) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الرجاء اختيار صورة!'))); return; }
    setState(() => _isLoading = true);
    try {
      final imageUrl = await _uploadImageToImgbb(_sImageFile!);
      if (imageUrl == null) throw Exception('شل الرع إلى ImgBB');
      await FirebaseFirestore.instance.collection('stores').add({
        'name': _sNameController.text.trim(),
        'address': _sAddressController.text.trim(),
        'mapUrl': _sMapUrlController.text.trim(),
        'imageUrl': imageUrl,
        'isOnline': _isOnlineStore,
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تمت الإضاة بنجاح! ✅'), backgroundColor: kPrimaryColor));
        _sNameController.clear(); _sAddressController.clear(); _sMapUrlController.clear();
        setState(() { _sImageFile = null; _isOnlineStore = false; });
      }
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e'))); }
    finally { if (mounted) setState(() => _isLoading = false); }
  }


  Future<void> _uploadAlternative() async {
    if (!_altFormKey.currentState!.validate()) return;
    if (_altOriginalImageFile == null) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الرجاء اختيار صورة الأكل الأصلي!'))); return; }
    if (_altAlternativeImageFile == null) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الرجاء اختيار صورة البديل الصحي!'))); return; }
    setState(() => _isLoading = true);
    try {
      final originalUrl = await _uploadImageToImgbb(_altOriginalImageFile!);
      if (originalUrl == null) throw Exception('شل رع صورة الأكل الأصلي');
      final alternativeUrl = await _uploadImageToImgbb(_altAlternativeImageFile!);
      if (alternativeUrl == null) throw Exception('شل رع صورة البديل');
      await FirebaseFirestore.instance.collection('healthy_alternatives').add({
        'originalFood': _altOriginalNameCtrl.text.trim(),
        'alternativeFood': _altAlternativeNameCtrl.text.trim(),
        'reason': _altReasonCtrl.text.trim(),
        'originalImage': originalUrl,
        'alternativeImage': alternativeUrl,
        'status': 'approved',
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تمت إضاة البديل بنجاح! 🌿'), backgroundColor: kPrimaryColor));
        _altOriginalNameCtrl.clear(); _altAlternativeNameCtrl.clear(); _altReasonCtrl.clear();
        setState(() { _altOriginalImageFile = null; _altAlternativeImageFile = null; });
      }
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e'))); }
    finally { if (mounted) setState(() => _isLoading = false); }
  }

  Future<void> _uploadRecipe() async {
    if (!_recipeFormKey.currentState!.validate()) return;
    if (_rImageFile == null) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الرجاء اختيار صورة للأكلة!'))); return; }
    setState(() => _isLoading = true);
    try {
      final imageUrl = await _uploadImageToImgbb(_rImageFile!);
      if (imageUrl == null) throw Exception('شل الرع إلى ImgBB');
      // تضا الأكلة بحالة 'approved' مباشرة لأن الأدمن هو من يضيها
      await FirebaseFirestore.instance.collection('libyan_recipes').add({
        'title': _rTitleController.text.trim(),
        'imageUrl': imageUrl,
        'calories': int.tryParse(_rCaloriesController.text) ?? 0,
        'prepTime': int.tryParse(_rTimeController.text) ?? 0,
        'category': 'ليبية',
        'ingredients': _rIngredientsController.text.split('\n').where((s) => s.isNotEmpty).toList(),
        'instructions': _rInstructionsController.text.split('\n').where((s) => s.isNotEmpty).toList(),
        'advice': _rAdviceController.text.trim(),
        'suitableFor': [],
        'status': 'approved',
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تمت إضاة الأكلة بنجاح وتظهر للمستخدمين الآن! 🥘'), backgroundColor: Colors.brown));
        _rTitleController.clear(); _rCaloriesController.clear(); _rTimeController.clear();
        _rIngredientsController.clear(); _rInstructionsController.clear(); _rAdviceController.clear();
        setState(() => _rImageFile = null);
      }
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e'))); }
    finally { if (mounted) setState(() => _isLoading = false); }
  }

  /// يرسل الأكلات المحلية المشّرة إلى Firestore بحالة pending للمراجعة
  Future<void> _seedLocalRecipesForReview() async {
    final localRecipes = [
      {'title': 'شربة ليبية صحية (بالدجاج والخضار)', 'imageUrl': 'https://images.unsplash.com/photo-1604152135912-04a022e23696?auto=format&fit=crop&w=800&q=85', 'calories': 250, 'prepTime': 35, 'category': 'شوربات', 'ingredients': ['صدر دجاج مقطع','بصل مبشور','طماطم معجون','شربة لسان العصور سمراء','نعناع مج','زيت زيتون'], 'instructions': ['شوح البصل والدجاج ي قليل من زيت الزيتون.','أض الطماطم والبهارات والماء واتركها تغلي.','أض الشربة السمراء والنعناع واتركها حتى تنضج.'], 'advice': 'نسخة صحية من الشربة الليبية، قليلة الدسم وممتازة للهضم.', 'suitableFor': ['صديق للقولون','عالي البروتين']},
      {'title': 'مبطن صحي ي الرن', 'imageUrl': 'https://images.unsplash.com/photo-1585032226651-759b368d7246?auto=format&fit=crop&w=800&q=85', 'calories': 320, 'prepTime': 45, 'category': 'غداء', 'ingredients': ['بطاطا مقطعة شرائح','لحم عجل مروم قليل الدسم','بقدونس وشبت','بصل مبشور','بيضة','بقسماط أسمر'], 'instructions': ['اخلط اللحم مع البصل والأعشاب والبهارات.','احش شرائح البطاطا بالخليط.','اغمسها ي البيض ثم البقسماط، واشويها ي الرن بدلاً من القلي.'], 'advice': 'مبطن ليبي أصيل مطبوخ بالرن لتقليل الدهون بنسبة 70%.', 'suitableFor': ['خالي من الجلوتين']},
      {'title': 'كسكسي ليبي بالخضار', 'imageUrl': 'https://images.unsplash.com/photo-1585937421612-70a008356fbe?auto=format&fit=crop&w=800&q=85', 'calories': 380, 'prepTime': 40, 'category': 'غداء', 'ingredients': ['كسكسي قمح كامل','قرع أحمر','جزر','كوسا','حمص مسلوق','بصل'], 'instructions': ['اطبخ الكسكسي على البخار.','جهز مرق الخضار مع البصل والحمص والبهارات الليبية.','اسق الكسكسي بالمرق وقدمه مع الخضار المطبوخة.'], 'advice': 'مليء بالأليا واليتامينات، ومثالي كوجبة متكاملة.', 'suitableFor': ['نباتي','عالي الأليا']},
      {'title': 'طاجين جبن ليبي صحي', 'imageUrl': 'https://images.unsplash.com/photo-1628292211915-4ba3d523678d?auto=format&fit=crop&w=800&q=85', 'calories': 290, 'prepTime': 30, 'category': 'عشاء', 'ingredients': ['صدر دجاج مطبوخ ومتت','بقدونس مروم','بطاطا مسلوقة','بيض','جبن قليل الدسم'], 'instructions': ['اخلط الدجاج مع البطاطا المسلوقة والبقدونس.','أض البيض والجبن وامزج جيداً.','ضعه ي طاجين واخبزه ي الرن حتى يحمر.'], 'advice': 'بديل صحي رائع للطاجين التقليدي، مليء بالبروتين ومناسب للرياضيين.', 'suitableFor': ['عالي البروتين']},
      {'title': 'بسيسة ليبية صحية بزيت الزيتون', 'imageUrl': 'https://images.unsplash.com/photo-1517673400267-0251440c45dc?auto=format&fit=crop&w=800&q=85', 'calories': 220, 'prepTime': 10, 'category': 'طور', 'ingredients': ['دقيق شعير محمص','حمص محمص ومطحون','عدس محمص','زيت زيتون بكر','قليل من رب التمر للتحلية'], 'instructions': ['تخلط المكونات الجاة جيداً.','يضا زيت الزيتون ورب التمر وتعجن.','تؤكل مع كوب من الشاي الأخضر.'], 'advice': 'وجبة طور ليبية غنية بالطاقة والأليا الطبيعية.', 'suitableFor': ['عالي الأليا','نباتي']},
      {'title': 'شكشوكة ليبية صحية', 'imageUrl': 'https://images.unsplash.com/photo-1590412200988-a436970781fa?auto=format&fit=crop&w=800&q=85', 'calories': 260, 'prepTime': 20, 'category': 'طور', 'ingredients': ['بيض','بصل مقطع','طماطم طازجة مرومة','لل أخضر حار','ثوم','زيت زيتون'], 'instructions': ['شوح البصل والثوم ي قليل من زيت الزيتون.','أض الطماطم واللل واتركها تتسبك.','أض البيض وغط المقلاة حتى ينضج.'], 'advice': 'طور بروتيني ممتاز، خالي من اللحوم المصنعة الدسمة.', 'suitableFor': ['كيتو','عالي البروتين']},
      {'title': 'عصيدة شوان برب التمر', 'imageUrl': 'https://images.unsplash.com/photo-1586444248902-2f64eddc13df?auto=format&fit=crop&w=800&q=85', 'calories': 280, 'prepTime': 15, 'category': 'تحلية', 'ingredients': ['دقيق الشوان','ماء مغلي','رشة ملح','رب التمر','زيت زيتون'], 'instructions': ['يغلى الماء مع الملح ثم يضا دقيق الشوان.','تشكل العصيدة وتقدم دائة.','يصب حولها زيت الزيتون ورب التمر.'], 'advice': 'نسخة صحية من العصيدة الليبية، خية على المعدة.', 'suitableFor': ['صديق للقولون','نباتي']},
      {'title': 'مقروض ليبي مخبوز (بالشوان)', 'imageUrl': 'https://images.unsplash.com/photo-1579619171098-b64893798c8f?auto=format&fit=crop&w=800&q=85', 'calories': 190, 'prepTime': 50, 'category': 'تحلية', 'ingredients': ['سميد أسمر','دقيق الشوان','تمر معجون','زيت زيتون','ماء زهر'], 'instructions': ['يعجن السميد والشوان بالزيت وماء الزهر.','يحشى العجين بالتمر ويشكل ويقطع.','يخبز ي الرن بدلاً من القلي.'], 'advice': 'حلوى ليبية أصيلة مخبوزة وقليلة السكريات.', 'suitableFor': ['نباتي']},
      {'title': 'سلاطة مشوية ليبية', 'imageUrl': 'https://images.unsplash.com/photo-1512149177596-f817c7ef5d4c?auto=format&fit=crop&w=800&q=85', 'calories': 120, 'prepTime': 30, 'category': 'وجبات خية', 'ingredients': ['طماطم','لل أخضر','بصل','ثوم','زيت زيتون','كمون وكروية'], 'instructions': ['اشو الخضار ي الرن أو على الحم.','قشر الخضار واهرسها جيداً.','تبلها بزيت الزيتون والكمون.'], 'advice': 'مقبلات صحية جداً، خالية من الدهون الضارة.', 'suitableFor': ['كيتو','نباتي','قليل السعرات']},
      {'title': 'رشدة كسكاس صحية بالخضار', 'imageUrl': 'https://images.unsplash.com/photo-1621510456681-2330135e5871?auto=format&fit=crop&w=800&q=85', 'calories': 340, 'prepTime': 40, 'category': 'عشاء', 'ingredients': ['رشدة (مكرونة شعيرية ريعة)','حمص مسلوق','جزر وقرع','بصل شرائح','بهارات ليبية'], 'instructions': ['تبخر الرشدة على الكسكاس مرتين.','تجهز صلصة خية بالبصل والخضار والحمص.','تسقى الرشدة بالقليل من الصلصة وتقدم.'], 'advice': 'عشاء ليبي خي يعتمد على الطبخ بالبخار.', 'suitableFor': ['نباتي']},
      {'title': 'البازين الصحي بدقيق الشعير', 'imageUrl': 'https://images.unsplash.com/photo-1541518763669-27fef04b14e8?auto=format&fit=crop&w=800&q=85', 'calories': 390, 'prepTime': 50, 'category': 'غداء', 'ingredients': ['دقيق شعير خالص','لحم عجل بدون دهن','طماطم طازجة','حمص مسلوق','بطاطا مسلوقة','بيضة مسلوقة','زيت زيتون'], 'instructions': ['يغلى دقيق الشعير ي الماء ويعصد جيداً.','تطهى الصلصة الحمراء خية بزيت الزيتون.','يسكب المرق حول القرص ويزين بالبيض والبطاطا.'], 'advice': 'البازين بالشعير غني بأليا تخض الكوليسترول وتنظم سكر الدم.', 'suitableFor': ['عالي الأليا','صديق للقولون']},
      {'title': 'عصبان صحي مخبوز ي الرن', 'imageUrl': 'https://images.unsplash.com/photo-1544025162-d76694265947?auto=format&fit=crop&w=800&q=85', 'calories': 330, 'prepTime': 60, 'category': 'غداء', 'ingredients': ['بقدونس وشبت أخضر','بصل مروم','طماطم طازجة','أرز بني','قطع لحم وكبدة صغيرة بدون دسم','بهارات عصبان'], 'instructions': ['تخلط الأعشاب مع الأرز البني واللحم والبهارات.','تحشى الأمعاء المنظة أو تل بقطع خية.','تسلق ثم تحمر ي الرن بدلاً من القلي.'], 'advice': 'غني بالأعشاب الخضراء والأرز البني ويطبخ بالرن لتقليل الدهون.', 'suitableFor': ['عالي البروتين','غني بالحديد']},
      {'title': 'كمونية ليبية صحية', 'imageUrl': 'https://images.unsplash.com/photo-1546833999-b9f581a1996d?auto=format&fit=crop&w=800&q=85', 'calories': 310, 'prepTime': 35, 'category': 'غداء', 'ingredients': ['لحم كبدة وقلب هبر','ثوم مروم','كمون حوت وكروية','حمص مسلوق','طماطم معجون','زيت زيتون'], 'instructions': ['يشوح الثوم مع الكبدة واللحم ي قليل من زيت الزيتون.','تضا التوابل والكمون والحمص والماء.','تترك لتتسبك على نار هادئة.'], 'advice': 'وجبة ممتازة لمن يعانون من أنيميا نقص الحديد وقر الدم.', 'suitableFor': ['عالي البروتين','غني بالحديد']},
      {'title': 'طبيخة اصوليا ليبية بالخضار', 'imageUrl': 'https://images.unsplash.com/photo-1540420773420-3366772f4999?auto=format&fit=crop&w=800&q=85', 'calories': 270, 'prepTime': 40, 'category': 'غداء', 'ingredients': ['اصوليا بيضاء مسلوقة','بصل مروم','ثوم وكسبرة خضراء','طماطم مرومة','زيت زيتون','كمون'], 'instructions': ['يشوح البصل والثوم والكسبرة بزيت الزيتون.','تضا الاصوليا المسلوقة والطماطم والماء.','تترك لتتسبك وتقدم دائة مع خبز القمح الكامل.'], 'advice': 'الاصوليا مليئة بالبروتين النباتي والأليا الميدة لصحة الشرايين.', 'suitableFor': ['نباتي','عالي البروتين النباتي','صديق للقلب']},
    ];

    setState(() => _isLoading = true);
    try {
      int added = 0;
      for (final recipe in localRecipes) {
        // تحقق إن كانت موجودة بالعل (بأي حالة) لتجنب التكرار
        final existing = await FirebaseFirestore.instance
            .collection('libyan_recipes')
            .where('title', isEqualTo: recipe['title'])
            .limit(1)
            .get();
        if (existing.docs.isEmpty) {
          await FirebaseFirestore.instance.collection('libyan_recipes').add({
            ...recipe,
            'status': 'pending',
            'sourceType': 'local_seed',
            'createdAt': FieldValue.serverTimestamp(),
          });
          added++;
        }
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(added > 0
              ? 'تم إرسال $added أكلة للمراجعة ✅ راجعها أدناه ي قسم "تنتظر المواقة"'
              : 'جميع الأكلات المحلية موجودة بالعل ي قاعدة البيانات'),
            backgroundColor: Colors.brown,
          ),
        );
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<String?> _uploadImageToImgbb(XFile file) async {
    final fileBytes = await file.readAsBytes();
    final base64Image = base64Encode(fileBytes);
    final response = await http.post(
      Uri.parse('https://api.imgbb.com/1/upload'),
      body: {'key': AppConfig.imgbbApiKey, 'image': base64Image},
    );
    final jsonResponse = jsonDecode(response.body);
    if (response.statusCode == 200 && jsonResponse['success'] == true) {
      return jsonResponse['data']['url'];
    }
    return null;
  }


  Future<void> _sendNotification() async {
    if (!_notifFormKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      await FirebaseFirestore.instance.collection('global_notifications').add({
        'title': _nTitleController.text.trim(),
        'body': _nBodyController.text.trim(),
        'targetAudience': _selectedTargetAudience,
        'category': _selectedNotifCategory,
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم إرسال التنبيه! 🔔'), backgroundColor: Colors.blue));
        _nTitleController.clear(); _nBodyController.clear();
      }
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e'))); }
    finally { if (mounted) setState(() => _isLoading = false); }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user?.email?.trim().toLowerCase() != AppConfig.adminEmail) {
      return const Scaffold(body: Center(child: Text('غير مصرح لك بدخول هذه الصحة')));
    }

    return DefaultTabController(
      length: 6,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          leading: const CustomBackButton(),
          title: const Text('لوحة تحكم التاجر 👑', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
          backgroundColor: kPrimaryColor,
          foregroundColor: Colors.white,
          centerTitle: true,
          actions: [

          ],
          bottom: const TabBar(
            indicatorColor: Colors.orange,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white60,
            isScrollable: true,
            tabs: [
              Tab(icon: Icon(Icons.dashboard), text: 'نظرة عامة'),
              Tab(icon: Icon(Icons.shopping_bag), text: 'منتج'),
              Tab(icon: Icon(Icons.store), text: 'متجر'),
              Tab(icon: Icon(Icons.campaign), text: 'تنبيه'),
              Tab(icon: Icon(Icons.restaurant_menu), text: 'أكلة ليبية'),
              Tab(icon: Icon(Icons.swap_horiz_rounded), text: 'البدائل'),
            ],
          ),
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator(color: kPrimaryColor))
            : TabBarView(
                children: [
                  _buildOverviewTab(),
                  _buildProductTab(),
                  _buildStoreTab(),
                  _buildNotificationTab(),
                  _buildRecipeTab(),
                  _buildAlternativesTab(),
                ],
              ),
      ),
    );
  }

  Widget _buildOverviewTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          // ── بطاقة تنبيه المحتوى المعلّق ─────────────────────────────
          _buildPendingAlertCard(),
          _buildStatCard('إجمالي المستخدمين المسجلين', 'users', Icons.people, Colors.blue, note: 'جميع البريدات المسجلة'),
          _buildStatCard('الملات الطبية المكتملة', 'health_profiles', Icons.health_and_safety, Colors.teal, filterField: 'isProfileSetup', filterValue: true),
          _buildConditionsBreakdown(),
          const Divider(height: 40),
          _buildStatCard('إجمالي المنتجات المعروضة', 'products', Icons.shopping_cart, Colors.green),
          _buildStatCard('المتاجر المشتركة', 'stores', Icons.store, Colors.orange),
          _buildStatCard('طلبات المستخدمين', 'orders', Icons.receipt_long, Colors.indigo),
          _buildStatCard('التنبيهات العالمية المرسلة', 'global_notifications', Icons.campaign, Colors.purple),
          _buildStatCard('الأكلات الليبية', 'libyan_recipes', Icons.restaurant, Colors.brown),
          _buildStatCard('البدائل الصحية', 'healthy_alternatives', Icons.swap_horiz_rounded, Colors.green),
        ],
      ),
    );
  }

  Widget _buildPendingAlertCard() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('libyan_recipes')
          .where('status', isEqualTo: 'pending')
          .snapshots(),
      builder: (context, recipeSnap) {
        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('healthy_alternatives')
              .where('status', isEqualTo: 'pending')
              .snapshots(),
          builder: (context, altSnap) {
            final recipePending = recipeSnap.data?.docs.length ?? 0;
            final altPending = altSnap.data?.docs.length ?? 0;
            final total = recipePending + altPending;
            if (total == 0) return const SizedBox();
            return InkWell(
              onTap: () {
                final controller = DefaultTabController.of(context);
                if (recipePending > 0) {
                  controller.animateTo(4);
                } else if (altPending > 0) {
                  controller.animateTo(5);
                }
              },
              borderRadius: BorderRadius.circular(15),
              child: Container(
                margin: const EdgeInsets.only(bottom: 15),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFFF3CD), Color(0xFFFFEBA3)],
                    begin: Alignment.topLeft, end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: const Color(0xFFFFC107), width: 1.5),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFC107).withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.pending_actions_rounded,
                          color: Color(0xFFE65100), size: 28),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$total عنصر يحتاج مواقتك 🔔',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontFamily: 'Tajawal',
                                fontSize: 15,
                                color: Color(0xFF7B3F00)),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${recipePending > 0 ? '🥘 $recipePending أكلة ليبية  ' : ''}${altPending > 0 ? '🌿 $altPending بديل صحي' : ''}',
                            style: const TextStyle(
                                fontFamily: 'Tajawal',
                                fontSize: 12,
                                color: Color(0xFF7B3F00)),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios_rounded,
                        color: Color(0xFFE65100), size: 16),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildConditionsBreakdown() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('health_profiles').snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox();
        final docs = snapshot.data!.docs;
        if (docs.isEmpty) return const SizedBox();

        final Map<String, int> conditionCounts = {};
        int totalProfilesWithCondition = 0;
        for (var doc in docs) {
          final data = doc.data() as Map<String, dynamic>;
          final condition = data['condition'] as String?;
          if (condition != null && condition.isNotEmpty && condition != 'لا يوجد') {
            conditionCounts[condition] = (conditionCounts[condition] ?? 0) + 1;
            totalProfilesWithCondition++;
          }
        }

        if (conditionCounts.isEmpty || totalProfilesWithCondition == 0) return const SizedBox();

        final sortedConditions = conditionCounts.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));

        final List<Color> chartColors = [
          Colors.teal, Colors.orange, Colors.blue, Colors.purple, Colors.redAccent, Colors.green
        ];

        return Card(
          elevation: 4,
          margin: const EdgeInsets.only(bottom: 15),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.pie_chart_outline_rounded, color: Colors.teal),
                    SizedBox(width: 8),
                    Text('تحليل الحالات الصحية للمستخدمين', style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Tajawal', fontSize: 15)),
                  ],
                ),
                const SizedBox(height: 30),
                SizedBox(
                  height: 200,
                  child: PieChart(
                    PieChartData(
                      sectionsSpace: 2,
                      centerSpaceRadius: 40,
                      sections: List.generate(sortedConditions.length, (i) {
                        final entry = sortedConditions[i];
                        final percentage = (entry.value / totalProfilesWithCondition) * 100;
                        final color = chartColors[i % chartColors.length];
                        return PieChartSectionData(
                          color: color,
                          value: entry.value.toDouble(),
                          title: '${percentage.toStringAsFixed(0)}%',
                          radius: 50,
                          titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white, fontFamily: 'Tajawal'),
                        );
                      }),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 15,
                  runSpacing: 10,
                  children: List.generate(sortedConditions.length, (i) {
                    final entry = sortedConditions[i];
                    final color = chartColors[i % chartColors.length];
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                        const SizedBox(width: 6),
                        Text('${entry.key} (${entry.value})', style: const TextStyle(fontSize: 12, fontFamily: 'Tajawal')),
                      ],
                    );
                  }),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatCard(
    String title,
    String collection,
    IconData icon,
    Color color, {
    String? note,
    String? filterField,
    Object? filterValue,
  }) {
    Query query = FirebaseFirestore.instance.collection(collection);
    if (filterField != null && filterValue != null) {
      query = query.where(filterField, isEqualTo: filterValue);
    }

    return StreamBuilder<QuerySnapshot>(
      stream: query.snapshots(),
      builder: (context, snapshot) {
        int count = snapshot.hasData ? snapshot.data!.docs.length : 0;
        final isLoading = snapshot.connectionState == ConnectionState.waiting;
        return Card(
          elevation: 4,
          margin: const EdgeInsets.only(bottom: 15),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          child: ListTile(
            onTap: (collection == 'users' || collection == 'health_profiles') ? null :
                   collection == 'orders' ? () => Navigator.push(context, MaterialPageRoute(builder: (context) => const AdminOrdersScreen())) :
                   () => Navigator.push(context, MaterialPageRoute(builder: (context) => _DataManagementScreen(collection: collection, title: title))),
            leading: CircleAvatar(backgroundColor: color.withOpacity(0.1), child: Icon(icon, color: color)),
            title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: note != null ? Text(note, style: const TextStyle(fontSize: 11, color: Colors.grey)) : null,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                isLoading
                  ? const SizedBox(width: 30, height: 30, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(count.toString(), style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color)),
                if (collection != 'users') const Icon(Icons.chevron_right, color: Colors.grey),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildProductTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _productFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildImagePicker(_pImageFile, 0),
            const SizedBox(height: 20),
            _buildTextField(controller: _pNameController, label: 'اسم المنتج', icon: Icons.shopping_bag_outlined),
            _buildTextField(controller: _pPriceController, label: 'السعر (د.ل)', icon: Icons.attach_money, isNumber: true),
            _buildTextField(controller: _pStoreController, label: 'اسم المتجر', icon: Icons.store_mall_directory_outlined),
            _buildTextField(controller: _pDescController, label: 'الوص التصيلي', icon: Icons.description_outlined, maxLines: 3),
            _buildCategoryDropdown(),
            const SizedBox(height: 40),
            _buildSubmitButton('نشر المنتج 🚀', _uploadProduct, kPrimaryColor),
            const SizedBox(height: 10),
            _buildSubmitButton('إضاة منتجات تجريبية (Seeder) 📦', _seedDummyProducts, Colors.orange),
            const SizedBox(height: 30),
            const Divider(),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Text('المنتجات المضاة مسبقاً', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, fontFamily: 'Tajawal')),
            ),
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('products').orderBy('createdAt', descending: true).snapshots(),
              builder: (context, snap) {
                if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                if (snap.data!.docs.isEmpty) return const Center(child: Padding(padding: EdgeInsets.all(20), child: Text('لا توجد منتجات مضاة بعد', style: TextStyle(color: Colors.grey, fontFamily: 'Tajawal'))));
                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: snap.data!.docs.length,
                  itemBuilder: (ctx, i) {
                    final doc = snap.data!.docs[i];
                    final d = doc.data() as Map<String, dynamic>;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: ListTile(
                        leading: d['imageUrl'] != null
                          ? ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.network(d['imageUrl'], width: 50, height: 50, fit: BoxFit.cover))
                          : const Icon(Icons.shopping_bag_outlined, color: kPrimaryColor),
                        title: Text(d['name'] ?? '', style: const TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Text('${d['price']?.toString() ?? '0'} د.ل  •  ${d['storeName'] ?? ''}', style: const TextStyle(fontFamily: 'Tajawal', fontSize: 12)),
                        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                          IconButton(
                            icon: const Icon(Icons.edit, color: Colors.blue, size: 20),
                            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EditProductScreen(doc: doc, data: d))),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                            onPressed: () => _confirmDelete(doc.reference),
                          ),
                        ]),
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(DocumentReference ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تأكيد الحذ', style: TextStyle(fontFamily: 'Tajawal')),
        content: const Text('هل أنت متأكد من حذ هذا العنصر نهائياً؟', style: TextStyle(fontFamily: 'Tajawal')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          TextButton(
            onPressed: () async { await ref.delete(); if (ctx.mounted) Navigator.pop(ctx); },
            child: const Text('حذ', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Widget _buildRecipeTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── قسم: أكلات تنتظر المواقة ───────────────────────────────
          _buildPendingRecipesSection(),
          const SizedBox(height: 20),

          // ── زر إرسال الأكلات المحلية للمراجعة ───────────────────────
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF795548), Color(0xFF5D4037)],
                begin: Alignment.topLeft, end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                const Row(
                  children: [
                    Icon(Icons.cloud_upload_rounded, color: Colors.white, size: 20),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'إرسال الأكلات المحلية (14 أكلة) للمراجعة',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontFamily: 'Tajawal', fontSize: 14),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'اضغط لإرسال الأكلات الليبية المدمجة ي التطبيق إلى قائمة المراجعة. ستظهر ي قسم "تنتظر المواقة" أدناه.',
                  style: TextStyle(color: Colors.white70, fontFamily: 'Tajawal', fontSize: 12),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _seedLocalRecipesForReview,
                    icon: const Icon(Icons.send_rounded, size: 18),
                    label: const Text('إرسال للمراجعة 📋', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.brown[700],
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Divider(),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Text('إضاة أكلة ليبية جديدة ', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, fontFamily: 'Tajawal', color: kPrimaryColor)),
          ),

          // ── نموذج إضاة أكلة جديدة ──────────────────────────────────
          Form(
            key: _recipeFormKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildImagePicker(_rImageFile, 2),
                const SizedBox(height: 20),
                _buildTextField(controller: _rTitleController, label: 'اسم الأكلة الليبية', icon: Icons.restaurant),
                Row(
                  children: [
                    Expanded(child: _buildTextField(controller: _rCaloriesController, label: 'السعرات', icon: Icons.local_fire_department, isNumber: true)),
                    const SizedBox(width: 10),
                    Expanded(child: _buildTextField(controller: _rTimeController, label: 'الوقت (دقائق)', icon: Icons.timer, isNumber: true)),
                  ],
                ),
                _buildTextField(controller: _rIngredientsController, label: 'المكونات (كل سطر مكون)', icon: Icons.list, maxLines: 5),
                _buildTextField(controller: _rInstructionsController, label: 'طريقة التحضير (كل سطر خطوة)', icon: Icons.format_list_numbered, maxLines: 5),
                _buildTextField(controller: _rAdviceController, label: 'نصيحة طبية للأكلة', icon: Icons.health_and_safety, maxLines: 3),
                const SizedBox(height: 40),
                _buildSubmitButton('إضاة الأكلة للموسوعة 🥘', _uploadRecipe, Colors.brown),
              ],
            ),
          ),
          const SizedBox(height: 30),
          const Divider(),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Text('الأكلات الحالية والمعتمدة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, fontFamily: 'Tajawal')),
          ),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('libyan_recipes')
                .snapshots(),
            builder: (context, snap) {
              if (!snap.hasData) return const Center(child: CircularProgressIndicator());
              final activeDocs = snap.data!.docs.where((d) {
                final st = (d.data() as Map<String, dynamic>)['status'];
                return st != 'pending' && st != 'rejected';
              }).toList();
              if (activeDocs.isEmpty) return const Center(child: Padding(padding: EdgeInsets.all(20), child: Text('لا توجد أكلات حالياً', style: TextStyle(color: Colors.grey, fontFamily: 'Tajawal'))));
              return ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: activeDocs.length,
                itemBuilder: (ctx, i) {
                  final doc = activeDocs[i];
                  final d = doc.data() as Map<String, dynamic>;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: ListTile(
                      leading: d['imageUrl'] != null
                        ? ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.network(d['imageUrl'], width: 50, height: 50, fit: BoxFit.cover))
                        : const Icon(Icons.restaurant, color: Colors.brown),
                      title: Text(d['title'] ?? '', style: const TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text('${d['calories']?.toString() ?? '0'} سعرة  •  ${d['category'] ?? ''}', style: const TextStyle(fontFamily: 'Tajawal', fontSize: 12)),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        IconButton(
                          icon: const Icon(Icons.edit, color: Colors.blue, size: 20),
                          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EditRecipeScreen(doc: doc, data: d))),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                          onPressed: () => _confirmDelete(doc.reference),
                        ),
                      ]),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildPendingRecipesSection() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('libyan_recipes')
          .where('status', isEqualTo: 'pending')
          .snapshots(),
      builder: (context, snap) {
        if (!snap.hasData || snap.data!.docs.isEmpty) return const SizedBox();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8E1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFFC107), width: 1.5),
              ),
              child: Row(
                children: [
                  const Icon(Icons.pending_actions_rounded, color: Color(0xFFE65100), size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${snap.data!.docs.length} أكلة تنتظر مواقتك 🔔',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Tajawal', fontSize: 14, color: Color(0xFF7B3F00)),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => _rejectAllPending('libyan_recipes'),
                    icon: const Icon(Icons.delete_sweep_rounded, color: Colors.red, size: 18),
                    label: const Text('حذ الكل', style: TextStyle(color: Colors.red, fontFamily: 'Tajawal', fontWeight: FontWeight.bold, fontSize: 12)),
                    style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: snap.data!.docs.length,
              itemBuilder: (ctx, i) {
                final doc = snap.data!.docs[i];
                final d = doc.data() as Map<String, dynamic>;
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFDE7),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFFFE082), width: 1.5),
                  ),
                  child: Column(
                    children: [
                      if ((d['imageUrl'] ?? '').isNotEmpty)
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                          child: Image.network(d['imageUrl'], height: 130, width: double.infinity, fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(height: 80, color: Colors.grey[200], child: const Icon(Icons.broken_image))),
                        ),
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(d['title'] ?? '', style: const TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold, fontSize: 15)),
                            const SizedBox(height: 4),
                            Text('${d['calories']?.toString() ?? '0'} سعرة  •  ${d['prepTime']?.toString() ?? '0'} دقيقة  •  ${d['category'] ?? ''}',
                                style: const TextStyle(fontFamily: 'Tajawal', fontSize: 12, color: Colors.grey)),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: () => _approveItem(doc.reference),
                                    icon: const Icon(Icons.check_circle_rounded, size: 18),
                                    label: const Text('قبول ✅', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: kPrimaryColor, foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                      padding: const EdgeInsets.symmetric(vertical: 10),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () => _rejectItem(doc.reference),
                                    icon: const Icon(Icons.cancel_outlined, size: 18, color: Colors.red),
                                    label: const Text('رض 🚫', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold, color: Colors.red)),
                                    style: OutlinedButton.styleFrom(
                                      side: const BorderSide(color: Colors.red),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                      padding: const EdgeInsets.symmetric(vertical: 10),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const Divider(height: 30),
          ],
        );
      },
    );
  }

  Widget _buildStoreTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _storeFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildImagePicker(_sImageFile, 1),
            const SizedBox(height: 20),
            _buildTextField(controller: _sNameController, label: 'اسم المتجر', icon: Icons.store),
            _buildTextField(controller: _sAddressController, label: _isOnlineStore ? 'وص المتجر (أونلاين)' : 'العنوان بالتصيل', icon: Icons.location_on),

            // --- Map Link Field + Guide ---
            _buildTextField(
              controller: _sMapUrlController,
              label: _isOnlineStore ? 'رابط صحة اليسبوك' : 'رابط Google Maps (انسخه مباشرة)',
              icon: _isOnlineStore ? Icons.link : Icons.map,
            ),

            if (!_isOnlineStore) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 15),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Icon(Icons.help_outline_rounded, color: Colors.blue.shade700, size: 18),
                      const SizedBox(width: 8),
                      Text('كي تحصل على رابط الموقع الصحيح؟',
                        style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue.shade700, fontFamily: 'Tajawal', fontSize: 13)),
                    ]),
                    const SizedBox(height: 10),
                    ...[
                      ('1', 'اتح Google Maps على هاتك 📱'),
                      ('2', 'ابحث عن المحل أو حرّك الخريطة لموقعه'),
                      ('3', 'اضغط على الموقع أو اسم المحل'),
                      ('4', 'اضغط على "مشاركة" ثم "نسخ الرابط"'),
                      ('5', 'الصق الرابط ي خانة رابط Google Maps أعلاه ✅'),
                    ].map((s) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 20, height: 20,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(color: Colors.blue.shade600, shape: BoxShape.circle),
                            child: Text(s.$1, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                          ),
                          const SizedBox(width: 8),
                          Expanded(child: Text(s.$2, style: TextStyle(fontSize: 12, color: Colors.blue.shade800, fontFamily: 'Tajawal'))),
                        ],
                      ),
                    )),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8)),
                      child: Text(
                        'مثال: https://maps.app.goo.gl/abc123\nأو: https://www.google.com/maps?q=32.87,13.18',
                        style: TextStyle(fontSize: 11, color: Colors.grey.shade700, fontFamily: 'Courier', height: 1.6),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            SwitchListTile(
              title: const Text('متجر أونلاين قط', style: TextStyle(fontFamily: 'Tajawal')),
              value: _isOnlineStore,
              onChanged: (v) => setState(() => _isOnlineStore = v),
            ),
            const SizedBox(height: 20),
            _buildSubmitButton('إضاة المتجر ', _uploadStore, Colors.orange),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _notifFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.campaign_rounded, size: 80, color: Colors.blue),
            const SizedBox(height: 20),
            _buildTextField(controller: _nTitleController, label: 'عنوان التنبيه الذكي', icon: Icons.title),
            _buildTextField(controller: _nBodyController, label: 'نص التنبيه', icon: Icons.message, maxLines: 4),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Text('إعدادات الاستهدا الذكي 🎯', style: TextStyle(fontWeight: FontWeight.bold, color: kPrimaryColor)),
            ),
            DropdownButtonFormField<String>(
              value: _selectedTargetAudience,
              decoration: InputDecoration(labelText: 'الئة المستهدة', prefixIcon: const Icon(Icons.people_outline, color: kPrimaryColor), border: OutlineInputBorder(borderRadius: BorderRadius.circular(15))),
              items: _audiences.map((a) => DropdownMenuItem(value: a, child: Text(a))).toList(),
              onChanged: (v) => setState(() => _selectedTargetAudience = v!),
            ),
            const SizedBox(height: 15),
            DropdownButtonFormField<String>(
              value: _selectedNotifCategory,
              decoration: InputDecoration(labelText: 'نوع التنبيه', prefixIcon: const Icon(Icons.category_outlined, color: kPrimaryColor), border: OutlineInputBorder(borderRadius: BorderRadius.circular(15))),
              items: _notifCategories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
              onChanged: (v) => setState(() => _selectedNotifCategory = v!),
            ),
            const SizedBox(height: 40),
            _buildSubmitButton('بث التنبيه الذكي الآن ✨', _sendNotification, Colors.blue),
            const SizedBox(height: 10),
            const Text('سيصل هذا التنبيه قط للمستخدمين الذين يطابقون الئة المختارة بناءً على ملهم الصحي.',
              style: TextStyle(fontSize: 11, color: Colors.grey), textAlign: TextAlign.center),
            const SizedBox(height: 30),
            const Divider(),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Text('التنبيهات المرسلة مسبقاً', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, fontFamily: 'Tajawal')),
            ),
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('global_notifications').orderBy('createdAt', descending: true).snapshots(),
              builder: (context, snap) {
                if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                if (snap.data!.docs.isEmpty) return const Center(child: Padding(padding: EdgeInsets.all(20), child: Text('لا توجد تنبيهات مرسلة بعد', style: TextStyle(color: Colors.grey, fontFamily: 'Tajawal'))));
                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: snap.data!.docs.length,
                  itemBuilder: (ctx, i) {
                    final doc = snap.data!.docs[i];
                    final d = doc.data() as Map<String, dynamic>;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: ListTile(
                        leading: CircleAvatar(backgroundColor: Colors.blue.withOpacity(0.1), child: const Icon(Icons.campaign, color: Colors.blue, size: 20)),
                        title: Text(d['title'] ?? '', style: const TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Text(d['body'] ?? '', style: const TextStyle(fontFamily: 'Tajawal', fontSize: 12), maxLines: 2, overflow: TextOverflow.ellipsis),
                        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                          IconButton(
                            icon: const Icon(Icons.edit, color: Colors.blue, size: 20),
                            onPressed: () => _showEditNotifDialog(doc, d),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                            onPressed: () => _confirmDelete(doc.reference),
                          ),
                        ]),
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showEditNotifDialog(DocumentSnapshot doc, Map<String, dynamic> d) {
    final titleCtrl = TextEditingController(text: d['title']);
    final bodyCtrl = TextEditingController(text: d['body']);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('تعديل التنبيه ', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              textAlign: TextAlign.right,
              decoration: InputDecoration(labelText: 'عنوان التنبيه', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), prefixIcon: const Icon(Icons.title, color: kPrimaryColor)),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: bodyCtrl,
              maxLines: 3,
              textAlign: TextAlign.right,
              decoration: InputDecoration(labelText: 'نص التنبيه', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), prefixIcon: const Icon(Icons.message, color: kPrimaryColor)),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () async {
              await doc.reference.update({'title': titleCtrl.text.trim(), 'body': bodyCtrl.text.trim()});
              if (ctx.mounted) Navigator.pop(ctx);
              if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تعديل التنبيه ✅'), backgroundColor: Colors.blue));
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: const Text('حظ', style: TextStyle(fontFamily: 'Tajawal')),
          ),
        ],
      ),
    );
  }

  Widget _buildImagePicker(XFile? file, int type) {
    return GestureDetector(
      onTap: () => _pickImage(type),
      child: Container(
        height: 150,
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor, 
          borderRadius: BorderRadius.circular(15), 
          border: Border.all(color: Colors.grey[300]!), 
          image: file != null 
            ? DecorationImage(
                image: kIsWeb ? NetworkImage(file.path) : FileImage(File(file.path)) as ImageProvider, 
                fit: BoxFit.cover
              ) 
            : null
        ),
        child: file == null ? const Icon(Icons.add_a_photo_outlined, size: 50, color: Colors.grey) : null,
      ),
    );
  }

  Widget _buildTextField({required TextEditingController controller, required String label, required IconData icon, bool isNumber = false, int maxLines = 1}) {
    TextInputType type = TextInputType.text;
    if (isNumber) {
      type = TextInputType.number;
    } else if (maxLines > 1) {
      type = TextInputType.multiline;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 15), 
      child: TextFormField(
        controller: controller, 
        keyboardType: type, 
        maxLines: maxLines, 
        textInputAction: maxLines > 1 ? TextInputAction.newline : TextInputAction.next,
        decoration: InputDecoration(
          labelText: label, 
          prefixIcon: Icon(icon, color: kPrimaryColor), 
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(15))
        )
      )
    );
  }

  Widget _buildAlternativesTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── قسم: بدائل تنتظر المواقة ─────────────────────────────
          _buildPendingAlternativesSection(),
          const SizedBox(height: 10),

          // ── زر إرسال البدائل الاتراضية للمراجعة ──────────────────
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF1E6F5C), Color(0xFF29A073)],
                begin: Alignment.topLeft, end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                const Row(
                  children: [
                    Icon(Icons.cloud_upload_rounded, color: Colors.white, size: 20),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'إرسال البدائل الاتراضية للمراجعة',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontFamily: 'Tajawal', fontSize: 14),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'اضغط لإرسال 8 بدائل صحية مدمجة ي التطبيق إلى قائمة المراجعة. ستظهر ي قسم "تنتظر المواقة" أعلاه.',
                  style: TextStyle(color: Colors.white70, fontFamily: 'Tajawal', fontSize: 12),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _seedDefaultAlternativesForReview,
                    icon: const Icon(Icons.send_rounded, size: 18),
                    label: const Text('إرسال للمراجعة 📋', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: kPrimaryColor,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const Divider(),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Text('إضاة بديل صحي جديد يدوياً ', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, fontFamily: 'Tajawal', color: kPrimaryColor)),
          ),

          // ── نموذج إضاة بديل جديد ──────────────────────────────────
          Form(
            key: _altFormKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('صورة الأكل الأصلي (ابتعد عنه) 🚫', style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Tajawal', color: Colors.red)),
                const SizedBox(height: 8),
                _buildImagePicker(_altOriginalImageFile, 3),
                const SizedBox(height: 16),
                const Text('صورة البديل الصحي (استبدله بـ) ✅', style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Tajawal', color: Color(0xFF1E6F5C))),
                const SizedBox(height: 8),
                _buildImagePicker(_altAlternativeImageFile, 4),
                const SizedBox(height: 20),
                _buildTextField(controller: _altOriginalNameCtrl, label: 'اسم الأكل الأصلي (مثل: السكر الأبيض)', icon: Icons.dangerous_outlined),
                _buildTextField(controller: _altAlternativeNameCtrl, label: 'اسم البديل الصحي (مثل: العسل الطبيعي)', icon: Icons.spa_outlined),
                _buildTextField(controller: _altReasonCtrl, label: 'سبب الاستبدال (الائدة الصحية)', icon: Icons.info_outline, maxLines: 4),
                const SizedBox(height: 20),
                _buildSubmitButton('إضاة البديل الصحي 🌿', _uploadAlternative, const Color(0xFF1E6F5C)),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Divider(),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Text('البدائل الحالية والمعتمدة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, fontFamily: 'Tajawal')),
          ),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('healthy_alternatives')
                .snapshots(),
            builder: (context, snap) {
              if (!snap.hasData) return const Center(child: CircularProgressIndicator());
              final activeDocs = snap.data!.docs.where((d) {
                final st = (d.data() as Map<String, dynamic>)['status'];
                return st != 'pending' && st != 'rejected';
              }).toList();
              if (activeDocs.isEmpty) return const Center(child: Padding(
                padding: EdgeInsets.all(20),
                child: Column(
                  children: [
                    Icon(Icons.swap_horiz_rounded, size: 50, color: Colors.grey),
                    SizedBox(height: 10),
                    Text('لا توجد بدائل حالياً',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey, fontFamily: 'Tajawal', height: 1.6)),
                  ],
                ),
              ));
              return ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: activeDocs.length,
                itemBuilder: (ctx, i) {
                  final doc = activeDocs[i];
                  final d = doc.data() as Map<String, dynamic>;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: (d['originalImage'] ?? '').isNotEmpty
                          ? Image.network(d['originalImage'], width: 55, height: 55, fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Icon(Icons.fastfood, size: 30))
                          : const Icon(Icons.fastfood, size: 30),
                      ),
                      title: Text(
                        d['originalFood'] ?? '',
                        style: const TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold, fontSize: 13, color: Colors.red),
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Row(
                        children: [
                          const Icon(Icons.arrow_forward_rounded, size: 14, color: Color(0xFF1E6F5C)),
                          const SizedBox(width: 4),
                          Expanded(child: Text(
                            d['alternativeFood'] ?? '',
                            style: const TextStyle(fontFamily: 'Tajawal', fontSize: 12, color: Color(0xFF1E6F5C), fontWeight: FontWeight.w600),
                            maxLines: 1, overflow: TextOverflow.ellipsis,
                          )),
                        ],
                      ),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        IconButton(
                          icon: const Icon(Icons.edit_rounded, color: Colors.blue, size: 22),
                          tooltip: 'تعديل',
                          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EditAlternativeScreen(doc: doc, data: d))),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_rounded, color: Colors.red, size: 22),
                          tooltip: 'حذ',
                          onPressed: () => _confirmDelete(doc.reference),
                        ),
                      ]),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildPendingAlternativesSection() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('healthy_alternatives')
          .where('status', isEqualTo: 'pending')
          .snapshots(),
      builder: (context, snap) {
        if (!snap.hasData || snap.data!.docs.isEmpty) return const SizedBox();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8E1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFFC107), width: 1.5),
              ),
              child: Row(
                children: [
                  const Icon(Icons.pending_actions_rounded, color: Color(0xFFE65100), size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${snap.data!.docs.length} بديل يحتاج مواقتك 🔔',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Tajawal', fontSize: 14, color: Color(0xFF7B3F00)),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => _rejectAllPending('healthy_alternatives'),
                    icon: const Icon(Icons.delete_sweep_rounded, color: Colors.red, size: 18),
                    label: const Text('حذ الكل', style: TextStyle(color: Colors.red, fontFamily: 'Tajawal', fontWeight: FontWeight.bold, fontSize: 12)),
                    style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: snap.data!.docs.length,
              itemBuilder: (ctx, i) {
                final doc = snap.data!.docs[i];
                final d = doc.data() as Map<String, dynamic>;
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFDE7),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFFFE082), width: 1.5),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            if ((d['originalImage'] ?? '').isNotEmpty)
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.network(d['originalImage'], width: 55, height: 55, fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => const Icon(Icons.fastfood, size: 30)),
                              ),
                            const SizedBox(width: 10),
                            const Icon(Icons.swap_horiz_rounded, color: kPrimaryColor, size: 22),
                            const SizedBox(width: 10),
                            if ((d['alternativeImage'] ?? '').isNotEmpty)
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.network(d['alternativeImage'], width: 55, height: 55, fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => const Icon(Icons.spa, size: 30)),
                              ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(d['originalFood'] ?? '', style: const TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold, fontSize: 13, color: Colors.red), maxLines: 1, overflow: TextOverflow.ellipsis),
                                  const SizedBox(height: 3),
                                  Text('→ ${d['alternativeFood'] ?? ''}', style: const TextStyle(fontFamily: 'Tajawal', fontSize: 12, color: Color(0xFF1E6F5C), fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if ((d['reason'] ?? '').isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(d['reason'], style: const TextStyle(fontFamily: 'Tajawal', fontSize: 12, color: Colors.grey), maxLines: 2, overflow: TextOverflow.ellipsis),
                        ],
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () => _approveItem(doc.reference),
                                icon: const Icon(Icons.check_circle_rounded, size: 18),
                                label: const Text('قبول ✅', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: kPrimaryColor, foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _rejectItem(doc.reference),
                                icon: const Icon(Icons.cancel_outlined, size: 18, color: Colors.red),
                                label: const Text('رض 🚫', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold, color: Colors.red)),
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(color: Colors.red),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const Divider(height: 30),
          ],
        );
      },
    );
  }

  /// يرسل البدائل الاتراضية إلى Firestore بحالة pending للمراجعة
  Future<void> _seedDefaultAlternativesForReview() async {
    final defaultAlternatives = [
      {'originalFood': 'السكر الأبيض المكرر', 'alternativeFood': 'العسل الطبيعي أو سكر الستييا', 'originalImage': 'https://images.unsplash.com/photo-1581441363689-1f3c3c414635?auto=format&fit=crop&w=800&q=85', 'alternativeImage': 'https://images.unsplash.com/photo-1587049352847-4a222e784d38?auto=format&fit=crop&w=800&q=85', 'reason': 'العسل الطبيعي غني بمضادات الأكسدة والمعادن ولا يسبب طرات حادة ي سكر الدم مقارنة بالسكر المكرر.'},
      {'originalFood': 'الزيوت النباتية المهدرجة', 'alternativeFood': 'زيت الزيتون البكر الممتاز', 'originalImage': 'https://images.unsplash.com/photo-1474979266404-7eaacbcd87c5?auto=format&fit=crop&w=800&q=85', 'alternativeImage': 'https://images.unsplash.com/photo-1541256942802-7b29531f0df8?auto=format&fit=crop&w=800&q=85', 'reason': 'زيت الزيتون غني بأحماض أوميغا-9 والدهون الصحية غير المشبعة التي تحمي الشرايين وتكاح الالتهابات.'},
      {'originalFood': 'الأرز الأبيض المكرر', 'alternativeFood': 'الأرز البني أو البرغل', 'originalImage': 'https://images.unsplash.com/photo-1586201375761-83865001e31c?auto=format&fit=crop&w=800&q=85', 'alternativeImage': 'https://images.unsplash.com/photo-1536304993881-ff6e9eefa2a6?auto=format&fit=crop&w=800&q=85', 'reason': 'الأرز البني يحتظ بنخالته الغنية بالأليا الطبيعية ويتامينات ب، مما يبقي مستوى الشبع والسكر مستقراً.'},
      {'originalFood': 'الخبز الأبيض السادة', 'alternativeFood': 'خبز القمح الكامل والشوان', 'originalImage': 'https://images.unsplash.com/photo-1509440159596-0249088772ff?auto=format&fit=crop&w=800&q=85', 'alternativeImage': 'https://images.unsplash.com/photo-1549931319-a545dcf3bc73?auto=format&fit=crop&w=800&q=85', 'reason': 'الخبز الكامل يزود الجسم بأليا تنشط حركة الأمعاء وتحمي من الإمساك وتمنع ارتاع الكوليسترول.'},
      {'originalFood': 'المشروبات الغازية والعصائر المصنعة', 'alternativeFood': 'الماء بالليمون والنعناع أو العصائر الطازجة', 'originalImage': 'https://images.unsplash.com/photo-1622483767028-3f66f32aef97?auto=format&fit=crop&w=800&q=85', 'alternativeImage': 'https://images.unsplash.com/photo-1613478223719-2ab802602423?auto=format&fit=crop&w=800&q=85', 'reason': 'تجنب كميات السكر الهائلة والمواد الملونة الضارة، والاعتماد على ترطيب حقيقي ويتامين C طبيعي.'},
      {'originalFood': 'رقائق الشيبس والبطاطس المقلية', 'alternativeFood': 'الشار بالهواء أو المكسرات النيئة', 'originalImage': 'https://images.unsplash.com/photo-1566478989037-eec170784d0b?auto=format&fit=crop&w=800&q=85', 'alternativeImage': 'https://images.unsplash.com/photo-1578849278619-e73505e9610f?auto=format&fit=crop&w=800&q=85', 'reason': 'الشار حبوب كاملة خية السعرات وغنية بالأليا، والمكسرات تمد الدماغ بالدهون الناعة.'},
      {'originalFood': 'شوكولاتة الحليب المصنعة', 'alternativeFood': 'الشوكولاتة الداكنة (70%+ كاكاو)', 'originalImage': 'https://images.unsplash.com/photo-1541781774459-bb2af2f05b55?auto=format&fit=crop&w=800&q=85', 'alternativeImage': 'https://images.unsplash.com/photo-1606312619070-d48b4c652a52?auto=format&fit=crop&w=800&q=85', 'reason': 'الشوكولاتة الداكنة مصدر ائق لمضادات الأكسدة اللاونويد التي تدعم صحة القلب وتخض ضغط الدم.'},
      {'originalFood': 'الحليب كامل الدسم والكريمة الثقيلة', 'alternativeFood': 'حليب اللوز أو الحليب قليل الدسم', 'originalImage': 'https://images.unsplash.com/photo-1550583724-b2692b85b150?auto=format&fit=crop&w=800&q=85', 'alternativeImage': 'https://images.unsplash.com/photo-1563636619-e9143da7973b?auto=format&fit=crop&w=800&q=85', 'reason': 'حليب اللوز خي جداً، خالي من اللاكتوز، ويقلل نسبة الدهون المشبعة والسعرات الزائدة.'},
    ];

    setState(() => _isLoading = true);
    try {
      int added = 0;
      for (final alt in defaultAlternatives) {
        final existing = await FirebaseFirestore.instance
            .collection('healthy_alternatives')
            .where('originalFood', isEqualTo: alt['originalFood'])
            .limit(1)
            .get();
        if (existing.docs.isEmpty) {
          await FirebaseFirestore.instance.collection('healthy_alternatives').add({
            ...alt,
            'status': 'pending',
            'sourceType': 'local_seed',
            'createdAt': FieldValue.serverTimestamp(),
          });
          added++;
        }
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(added > 0
              ? 'تم إرسال $added بديل للمراجعة ✅ راجعها ي قسم "تنتظر المواقة" أعلاه'
              : 'جميع البدائل الاتراضية موجودة بالعل ي قاعدة البيانات'),
            backgroundColor: kPrimaryColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }


  Widget _buildCategoryDropdown() {
    return Row(
      children: [
        Expanded(
          child: DropdownButtonFormField<String>(
            value: _selectedCategory,
            decoration: InputDecoration(
              labelText: 'التصني',
              prefixIcon: const Icon(Icons.category_outlined, color: kPrimaryColor),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
            ),
            items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
            onChanged: (v) => setState(() => _selectedCategory = v!),
          ),
        ),
        const SizedBox(width: 10),
        Tooltip(
          message: 'إضاة تصني جديد',
          child: InkWell(
            onTap: _showAddCategoryDialog,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: kPrimaryColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.add, color: Colors.white, size: 22),
            ),
          ),
        ),
      ],
    );
  }

  void _showAddCategoryDialog() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('إضاة تصني جديد', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textAlign: TextAlign.right,
          decoration: InputDecoration(
            hintText: 'اسم التصني (مثل: عضوي)',
            hintStyle: const TextStyle(fontFamily: 'Tajawal'),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            prefixIcon: const Icon(Icons.category_outlined, color: kPrimaryColor),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () {
              final name = ctrl.text.trim();
              if (name.isNotEmpty && !_categories.contains(name)) {
                setState(() {
                  _categories.add(name);
                  _selectedCategory = name;
                });
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('تمت إضاة تصني "$name" ✅'), backgroundColor: kPrimaryColor),
                );
              } else if (_categories.contains(name)) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('هذا التصني موجود بالعل'), backgroundColor: Colors.orange),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: kPrimaryColor, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: const Text('إضاة', style: TextStyle(fontFamily: 'Tajawal')),
          ),
        ],
      ),
    );
  }

  Widget _buildSubmitButton(String label, VoidCallback onPressed, Color color) {
    return ElevatedButton(onPressed: onPressed, style: ElevatedButton.styleFrom(backgroundColor: color, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 15), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))), child: Text(label, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Tajawal')));
  }
}

class _DataManagementScreen extends StatelessWidget {
  final String collection;
  final String title;
  const _DataManagementScreen({required this.collection, required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title, style: const TextStyle(fontFamily: 'Tajawal')), backgroundColor: const Color(0xFF1E6F5C), foregroundColor: Colors.white),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection(collection).snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          if (snapshot.data!.docs.isEmpty) return const Center(child: Text('لا توجد بيانات حالياً'));

          return ListView.builder(
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              final doc = snapshot.data!.docs[index];
              final data = doc.data() as Map<String, dynamic>;
              String itemTitle = data['name'] ?? data['title'] ?? data['originalFood'] ?? data['body'] ?? 'بدون عنوان';
              String? subtitle = data['storeName'] ?? data['address'] ?? data['category'] ?? data['alternativeFood'];
              final imgUrl = data['imageUrl'] ?? data['originalImage'];

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                child: ListTile(
                  leading: imgUrl != null 
                    ? ClipRRect(borderRadius: BorderRadius.circular(6), child: Image.network(imgUrl, width: 50, height: 50, fit: BoxFit.cover))
                    : const Icon(Icons.info),
                  title: Text(itemTitle, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text(subtitle ?? ''),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (collection == 'libyan_recipes')
                        IconButton(icon: const Icon(Icons.edit, color: Colors.blue),
                          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EditRecipeScreen(doc: doc, data: data)))),
                      if (collection == 'products')
                        IconButton(icon: const Icon(Icons.edit, color: Colors.blue),
                          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EditProductScreen(doc: doc, data: data)))),
                      if (collection == 'stores')
                        IconButton(icon: const Icon(Icons.edit, color: Colors.blue),
                          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EditStoreScreen(doc: doc, data: data)))),
                      if (collection == 'healthy_alternatives')
                        IconButton(icon: const Icon(Icons.edit, color: Colors.blue),
                          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EditAlternativeScreen(doc: doc, data: data)))),
                      if (collection == 'global_notifications')
                        IconButton(icon: const Icon(Icons.edit, color: Colors.blue),
                          onPressed: () => _editGlobalNotification(context, doc, data)),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _confirmDelete(context, doc.reference),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _confirmDelete(BuildContext context, DocumentReference ref) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تأكيد الحذ'),
        content: const Text('هل أنت متأكد من حذ هذا العنصر نهائياً؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          TextButton(
            onPressed: () async {
              await ref.delete();
              if (context.mounted) Navigator.pop(context);
            }, 
            child: const Text('حذ', style: TextStyle(color: Colors.red))
          ),
        ],
      ),
    );
  }

  void _editGlobalNotification(BuildContext context, DocumentSnapshot doc, Map<String, dynamic> d) {
    final titleCtrl = TextEditingController(text: d['title']);
    final bodyCtrl = TextEditingController(text: d['body']);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('تعديل التنبيه ', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              textAlign: TextAlign.right,
              decoration: InputDecoration(labelText: 'عنوان التنبيه', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), prefixIcon: const Icon(Icons.title, color: Colors.blue)),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: bodyCtrl,
              maxLines: 3,
              textAlign: TextAlign.right,
              decoration: InputDecoration(labelText: 'نص التنبيه', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), prefixIcon: const Icon(Icons.message, color: Colors.blue)),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () async {
              await doc.reference.update({'title': titleCtrl.text.trim(), 'body': bodyCtrl.text.trim()});
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تعديل التنبيه ✅'), backgroundColor: Colors.blue));
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: const Text('حظ', style: TextStyle(fontFamily: 'Tajawal')),
          ),
        ],
      ),
    );
  }
}


class EditRecipeScreen extends StatefulWidget {
  final DocumentSnapshot doc;
  final Map<String, dynamic> data;

  const EditRecipeScreen({super.key, required this.doc, required this.data});

  @override
  State<EditRecipeScreen> createState() => _EditRecipeScreenState();
}

class _EditRecipeScreenState extends State<EditRecipeScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleCtrl;
  late TextEditingController _caloriesCtrl;
  late TextEditingController _timeCtrl;
  late TextEditingController _ingredientsCtrl;
  late TextEditingController _instructionsCtrl;
  late TextEditingController _adviceCtrl;
  String _currentImageUrl = '';
  XFile? _newImageFile;
  bool _isLoading = false;
  static const String _imgbbApiKey = AppConfig.imgbbApiKey;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.data['title']);
    _caloriesCtrl = TextEditingController(text: widget.data['calories']?.toString());
    _timeCtrl = TextEditingController(text: widget.data['prepTime']?.toString());
    _ingredientsCtrl = TextEditingController(text: (widget.data['ingredients'] as List<dynamic>?)?.join('\n') ?? '');
    _instructionsCtrl = TextEditingController(text: (widget.data['instructions'] as List<dynamic>?)?.join('\n') ?? '');
    _adviceCtrl = TextEditingController(text: widget.data['advice']);
    _currentImageUrl = widget.data['imageUrl'] ?? '';
  }

  @override
  void dispose() {
    _titleCtrl.dispose(); _caloriesCtrl.dispose(); _timeCtrl.dispose();
    _ingredientsCtrl.dispose(); _instructionsCtrl.dispose(); _adviceCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickNewImage() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (picked != null) setState(() => _newImageFile = picked);
  }

  Future<String?> _uploadToImgbb(XFile file) async {
    final fileBytes = await file.readAsBytes();
    final base64Image = base64Encode(fileBytes);
    final response = await http.post(
      Uri.parse('https://api.imgbb.com/1/upload'),
      body: {'key': _imgbbApiKey, 'image': base64Image},
    );
    final jsonResponse = jsonDecode(response.body);
    if (response.statusCode == 200 && jsonResponse['success'] == true) {
      return jsonResponse['data']['url'];
    }
    return null;
  }

  Future<void> _updateRecipe() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      String finalImageUrl = _currentImageUrl;
      if (_newImageFile != null) {
        final uploaded = await _uploadToImgbb(_newImageFile!);
        if (uploaded != null) {
          finalImageUrl = uploaded;
        } else {
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('شل رع الصورة، تم الحظ بالصورة القديمة'), backgroundColor: Colors.orange));
        }
      }
      await widget.doc.reference.update({
        'title': _titleCtrl.text.trim(),
        'calories': int.tryParse(_caloriesCtrl.text) ?? 0,
        'prepTime': int.tryParse(_timeCtrl.text) ?? 0,
        'ingredients': _ingredientsCtrl.text.split('\n').where((s) => s.isNotEmpty).toList(),
        'instructions': _instructionsCtrl.text.split('\n').where((s) => s.isNotEmpty).toList(),
        'advice': _adviceCtrl.text.trim(),
        'imageUrl': finalImageUrl,
        'status': 'approved',
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تعديل الأكلة بنجاح! 🥘'), backgroundColor: Color(0xFF1E6F5C)));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const kColor = Color(0xFF1E6F5C);
    return Scaffold(
      appBar: AppBar(
        title: const Text('تعديل الأكلة الليبية', style: TextStyle(fontFamily: 'Tajawal')),
        backgroundColor: kColor,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
        ? const Center(child: CircularProgressIndicator(color: kColor))
        : SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  // -- Image Picker Area --
                  GestureDetector(
                    onTap: _pickNewImage,
                    child: Container(
                      height: 200,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: kColor, width: 2, style: BorderStyle.solid),
                        color: Colors.grey[100],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(13),
                        child: _newImageFile != null
                          ? Image.file(File(_newImageFile!.path), fit: BoxFit.cover)
                          : _currentImageUrl.isNotEmpty
                            ? Stack(
                                fit: StackFit.expand,
                                children: [
                                  Image.network(_currentImageUrl, fit: BoxFit.cover,
                                    errorBuilder: (c, e, s) => const Icon(Icons.broken_image, size: 60, color: Colors.grey)),
                                  Container(
                                    alignment: Alignment.bottomCenter,
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter, end: Alignment.bottomCenter,
                                        colors: [Colors.transparent, Colors.black.withOpacity(0.6)],
                                      ),
                                    ),
                                    padding: const EdgeInsets.all(12),
                                    child: const Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.camera_alt, color: Colors.white, size: 18),
                                        SizedBox(width: 6),
                                        Text('اضغط لتغيير الصورة', style: TextStyle(color: Colors.white, fontFamily: 'Tajawal', fontSize: 14)),
                                      ],
                                    ),
                                  )
                                ],
                              )
                            : const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.add_a_photo_outlined, size: 60, color: kColor),
                                  SizedBox(height: 10),
                                  Text('اضغط لاختيار صورة من هاتك', style: TextStyle(color: kColor, fontFamily: 'Tajawal')),
                                ],
                              ),
                      ),
                    ),
                  ),
                  if (_newImageFile != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle, color: Colors.green, size: 16),
                          const SizedBox(width: 6),
                          const Text('تم اختيار صورة جديدة ✅', style: TextStyle(color: Colors.green, fontFamily: 'Tajawal', fontSize: 13)),
                          const Spacer(),
                          TextButton(
                            onPressed: () => setState(() => _newImageFile = null),
                            child: const Text('إلغاء', style: TextStyle(color: Colors.red)),
                          )
                        ],
                      ),
                    ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _titleCtrl,
                    decoration: InputDecoration(labelText: 'اسم الأكلة', prefixIcon: const Icon(Icons.restaurant, color: kColor), border: OutlineInputBorder(borderRadius: BorderRadius.circular(15))),
                    validator: (v) => v!.isEmpty ? 'مطلوب' : null,
                  ),
                  const SizedBox(height: 15),
                  Row(children: [
                    Expanded(child: TextFormField(
                      controller: _caloriesCtrl,
                      decoration: InputDecoration(labelText: 'السعرات', prefixIcon: const Icon(Icons.local_fire_department, color: kColor), border: OutlineInputBorder(borderRadius: BorderRadius.circular(15))),
                      keyboardType: TextInputType.number,
                    )),
                    const SizedBox(width: 15),
                    Expanded(child: TextFormField(
                      controller: _timeCtrl,
                      decoration: InputDecoration(labelText: 'الوقت (دقائق)', prefixIcon: const Icon(Icons.timer, color: kColor), border: OutlineInputBorder(borderRadius: BorderRadius.circular(15))),
                      keyboardType: TextInputType.number,
                    )),
                  ]),
                  const SizedBox(height: 15),
                  TextFormField(
                    controller: _ingredientsCtrl,
                    decoration: InputDecoration(labelText: 'المكونات (كل مكون ي سطر)', prefixIcon: const Icon(Icons.list, color: kColor), border: OutlineInputBorder(borderRadius: BorderRadius.circular(15))),
                    maxLines: 5,
                  ),
                  const SizedBox(height: 15),
                  TextFormField(
                    controller: _instructionsCtrl,
                    decoration: InputDecoration(labelText: 'طريقة التحضير (كل خطوة ي سطر)', prefixIcon: const Icon(Icons.format_list_numbered, color: kColor), border: OutlineInputBorder(borderRadius: BorderRadius.circular(15))),
                    maxLines: 5,
                  ),
                  const SizedBox(height: 15),
                  TextFormField(
                    controller: _adviceCtrl,
                    decoration: InputDecoration(labelText: 'نصيحة طبية', prefixIcon: const Icon(Icons.medical_information, color: kColor), border: OutlineInputBorder(borderRadius: BorderRadius.circular(15))),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 30),
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton.icon(
                      onPressed: _updateRecipe,
                      icon: const Icon(Icons.save),
                      label: const Text('حظ التعديلات', style: TextStyle(fontSize: 18, fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kColor, foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
    );
  }
}

// ─── Edit Product Screen ──────────────────────────────────────────────────────
class EditProductScreen extends StatefulWidget {
  final DocumentSnapshot doc;
  final Map<String, dynamic> data;
  const EditProductScreen({super.key, required this.doc, required this.data});
  @override
  State<EditProductScreen> createState() => _EditProductScreenState();
}

class _EditProductScreenState extends State<EditProductScreen> {
  late TextEditingController _nameCtrl, _priceCtrl, _descCtrl, _storeCtrl;
  String _currentImageUrl = '';
  XFile? _newImageFile;
  bool _isLoading = false;
  static const String _key = "4b9d5a87c98188b4e2a8e616c4542278";
  static const kColor = Color(0xFF1E6F5C);

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.data['name']);
    _priceCtrl = TextEditingController(text: widget.data['price']?.toString());
    _descCtrl = TextEditingController(text: widget.data['description']);
    _storeCtrl = TextEditingController(text: widget.data['storeName']);
    _currentImageUrl = widget.data['imageUrl'] ?? '';
  }

  @override
  void dispose() { _nameCtrl.dispose(); _priceCtrl.dispose(); _descCtrl.dispose(); _storeCtrl.dispose(); super.dispose(); }

  Future<String?> _uploadImg(XFile f) async {
    final b = base64Encode(await f.readAsBytes());
    final r = await http.post(Uri.parse('https://api.imgbb.com/1/upload'), body: {'key': _key, 'image': b});
    final j = jsonDecode(r.body);
    return (r.statusCode == 200 && j['success'] == true) ? j['data']['url'] : null;
  }

  Future<void> _save() async {
    setState(() => _isLoading = true);
    try {
      String imgUrl = _currentImageUrl;
      if (_newImageFile != null) { imgUrl = await _uploadImg(_newImageFile!) ?? imgUrl; }
      await widget.doc.reference.update({
        'name': _nameCtrl.text.trim(), 'price': double.tryParse(_priceCtrl.text) ?? 0,
        'description': _descCtrl.text.trim(), 'storeName': _storeCtrl.text.trim(), 'imageUrl': imgUrl,
      });
      if (mounted) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تعديل المنتج ✅'), backgroundColor: kColor)); Navigator.pop(context); }
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e'))); }
    finally { if (mounted) setState(() => _isLoading = false); }
  }

  Widget _imgPicker() => GestureDetector(
    onTap: () async { final p = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85); if (p != null) setState(() => _newImageFile = p); },
    child: Container(height: 180, width: double.infinity,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(15), border: Border.all(color: kColor, width: 2), color: Colors.grey[100]),
      child: ClipRRect(borderRadius: BorderRadius.circular(13),
        child: _newImageFile != null ? Image.file(File(_newImageFile!.path), fit: BoxFit.cover)
          : _currentImageUrl.isNotEmpty
            ? Stack(fit: StackFit.expand, children: [
                Image.network(_currentImageUrl, fit: BoxFit.cover, errorBuilder: (c,e,s) => const Icon(Icons.broken_image, size: 50)),
                Container(alignment: Alignment.bottomCenter,
                  decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black54])),
                  padding: const EdgeInsets.all(10),
                  child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.camera_alt, color: Colors.white, size: 18), SizedBox(width: 6), Text('اضغط لتغيير الصورة', style: TextStyle(color: Colors.white, fontFamily: 'Tajawal'))]))])
            : const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.add_a_photo_outlined, size: 60, color: kColor),
                SizedBox(height: 10), Text('اضغط لاختيار صورة', style: TextStyle(color: kColor, fontFamily: 'Tajawal'))]))),
  );

  Widget _tf(TextEditingController c, String label, IconData icon, {bool isNum = false, int lines = 1}) => Padding(
    padding: const EdgeInsets.only(bottom: 15),
    child: TextField(controller: c, maxLines: lines, keyboardType: isNum ? TextInputType.number : lines > 1 ? TextInputType.multiline : TextInputType.text,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon, color: kColor), border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)))));

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('تعديل المنتج', style: TextStyle(fontFamily: 'Tajawal')), backgroundColor: kColor, foregroundColor: Colors.white),
    body: _isLoading ? const Center(child: CircularProgressIndicator(color: kColor))
      : SingleChildScrollView(padding: const EdgeInsets.all(20), child: Column(children: [
          _imgPicker(), const SizedBox(height: 20),
          _tf(_nameCtrl, 'اسم المنتج', Icons.shopping_bag_outlined),
          _tf(_priceCtrl, 'السعر (د.ل)', Icons.attach_money, isNum: true),
          _tf(_storeCtrl, 'اسم المتجر', Icons.store_mall_directory_outlined),
          _tf(_descCtrl, 'الوص', Icons.description_outlined, lines: 3),
          const SizedBox(height: 20),
          SizedBox(width: double.infinity, height: 55,
            child: ElevatedButton.icon(onPressed: _save, icon: const Icon(Icons.save),
              label: const Text('حظ', style: TextStyle(fontSize: 18, fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(backgroundColor: kColor, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))))),
        ])),
  );
}

// ─── Edit Store Screen ────────────────────────────────────────────────────────
class EditStoreScreen extends StatefulWidget {
  final DocumentSnapshot doc;
  final Map<String, dynamic> data;
  const EditStoreScreen({super.key, required this.doc, required this.data});
  @override
  State<EditStoreScreen> createState() => _EditStoreScreenState();
}

class _EditStoreScreenState extends State<EditStoreScreen> {
  late TextEditingController _nameCtrl, _addrCtrl, _mapCtrl;
  String _currentImageUrl = '';
  XFile? _newImageFile;
  bool _isLoading = false;
  static const String _key = "4b9d5a87c98188b4e2a8e616c4542278";

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.data['name']);
    _addrCtrl = TextEditingController(text: widget.data['address']);
    _mapCtrl = TextEditingController(text: widget.data['mapUrl']);
    _currentImageUrl = widget.data['imageUrl'] ?? '';
  }

  @override
  void dispose() { _nameCtrl.dispose(); _addrCtrl.dispose(); _mapCtrl.dispose(); super.dispose(); }

  Future<String?> _uploadImg(XFile f) async {
    final b = base64Encode(await f.readAsBytes());
    final r = await http.post(Uri.parse('https://api.imgbb.com/1/upload'), body: {'key': _key, 'image': b});
    final j = jsonDecode(r.body);
    return (r.statusCode == 200 && j['success'] == true) ? j['data']['url'] : null;
  }

  Future<void> _save() async {
    setState(() => _isLoading = true);
    try {
      String imgUrl = _currentImageUrl;
      if (_newImageFile != null) { imgUrl = await _uploadImg(_newImageFile!) ?? imgUrl; }
      await widget.doc.reference.update({'name': _nameCtrl.text.trim(), 'address': _addrCtrl.text.trim(), 'mapUrl': _mapCtrl.text.trim(), 'imageUrl': imgUrl});
      if (mounted) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تعديل المتجر ✅'), backgroundColor: Colors.orange)); Navigator.pop(context); }
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e'))); }
    finally { if (mounted) setState(() => _isLoading = false); }
  }

  Widget _imgPicker() => GestureDetector(
    onTap: () async { final p = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85); if (p != null) setState(() => _newImageFile = p); },
    child: Container(height: 180, width: double.infinity,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(15), border: Border.all(color: Colors.orange, width: 2), color: Colors.grey[100]),
      child: ClipRRect(borderRadius: BorderRadius.circular(13),
        child: _newImageFile != null ? Image.file(File(_newImageFile!.path), fit: BoxFit.cover)
          : _currentImageUrl.isNotEmpty
            ? Stack(fit: StackFit.expand, children: [
                Image.network(_currentImageUrl, fit: BoxFit.cover, errorBuilder: (c,e,s) => const Icon(Icons.broken_image, size: 50)),
                Container(alignment: Alignment.bottomCenter,
                  decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black54])),
                  padding: const EdgeInsets.all(10),
                  child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.camera_alt, color: Colors.white, size: 18), SizedBox(width: 6), Text('اضغط لتغيير الصورة', style: TextStyle(color: Colors.white, fontFamily: 'Tajawal'))]))])
            : const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.add_a_photo_outlined, size: 60, color: Colors.orange),
                SizedBox(height: 10), Text('اضغط لاختيار صورة', style: TextStyle(color: Colors.orange, fontFamily: 'Tajawal'))]))),
  );

  Widget _tf(TextEditingController c, String label, IconData icon, {int lines = 1}) => Padding(
    padding: const EdgeInsets.only(bottom: 15),
    child: TextField(controller: c, maxLines: lines,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon, color: Colors.orange), border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)))));

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('تعديل المتجر', style: TextStyle(fontFamily: 'Tajawal')), backgroundColor: const Color(0xFF1E6F5C), foregroundColor: Colors.white),
    body: _isLoading ? const Center(child: CircularProgressIndicator())
      : SingleChildScrollView(padding: const EdgeInsets.all(20), child: Column(children: [
          _imgPicker(), const SizedBox(height: 20),
          _tf(_nameCtrl, 'اسم المتجر', Icons.store),
          _tf(_addrCtrl, 'العنوان', Icons.location_on, lines: 2),
          // Map URL field
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: TextField(
              controller: _mapCtrl,
              decoration: InputDecoration(
                labelText: 'رابط Google Maps (انسخه مباشرة)',
                prefixIcon: const Icon(Icons.map, color: Colors.orange),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                helperText: 'انسخ الرابط من Google Maps وضعه هنا',
              ),
            ),
          ),
          // Instructions box
          Container(
            margin: const EdgeInsets.only(bottom: 20),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.blue.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Icon(Icons.help_outline_rounded, color: Colors.blue.shade700, size: 18),
                  const SizedBox(width: 8),
                  Text('كي تحصل على الرابط الصحيح؟',
                    style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue.shade700, fontFamily: 'Tajawal', fontSize: 13)),
                ]),
                const SizedBox(height: 10),
                ...[
                  ('1', 'اتح Google Maps على هاتك 📱'),
                  ('2', 'ابحث عن المحل أو انتقل لموقعه'),
                  ('3', 'اضغط على اسم المحل أو الدبوس'),
                  ('4', 'اضغط "مشاركة" ثم "نسخ الرابط"'),
                  ('5', 'الصق الرابط ي الخانة أعلاه ✅'),
                ].map((s) => Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 19, height: 19,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: Colors.blue.shade600, shape: BoxShape.circle),
                        child: Text(s.$1, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: Text(s.$2, style: TextStyle(fontSize: 12, color: Colors.blue.shade800, fontFamily: 'Tajawal'))),
                    ],
                  ),
                )),
                if (_mapCtrl.text.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8)),
                    child: Text(
                      'الرابط الحالي:\n${_mapCtrl.text}',
                      style: TextStyle(fontSize: 10, color: Colors.grey.shade600, height: 1.5),
                    ),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(width: double.infinity, height: 55,
            child: ElevatedButton.icon(onPressed: _save, icon: const Icon(Icons.save),
              label: const Text('حظ التعديلات', style: TextStyle(fontSize: 18, fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))))),
          const SizedBox(height: 20),
        ])),
  );
}

// ─── Edit Alternative Screen ──────────────────────────────────────────────────
class EditAlternativeScreen extends StatefulWidget {
  final DocumentSnapshot doc;
  final Map<String, dynamic> data;
  const EditAlternativeScreen({super.key, required this.doc, required this.data});
  @override
  State<EditAlternativeScreen> createState() => _EditAlternativeScreenState();
}

class _EditAlternativeScreenState extends State<EditAlternativeScreen> {
  late TextEditingController _origCtrl, _altCtrl, _reasonCtrl;
  String _currentOrigImg = '', _currentAltImg = '';
  XFile? _newOrigFile, _newAltFile;
  bool _isLoading = false;
  static const String _key = "4b9d5a87c98188b4e2a8e616c4542278";
  static const kColor = Color(0xFF1E6F5C);

  @override
  void initState() {
    super.initState();
    _origCtrl = TextEditingController(text: widget.data['originalFood']);
    _altCtrl = TextEditingController(text: widget.data['alternativeFood']);
    _reasonCtrl = TextEditingController(text: widget.data['reason']);
    _currentOrigImg = widget.data['originalImage'] ?? '';
    _currentAltImg = widget.data['alternativeImage'] ?? '';
  }

  @override
  void dispose() { _origCtrl.dispose(); _altCtrl.dispose(); _reasonCtrl.dispose(); super.dispose(); }

  Future<String?> _uploadImg(XFile f) async {
    final b = base64Encode(await f.readAsBytes());
    final r = await http.post(Uri.parse('https://api.imgbb.com/1/upload'), body: {'key': _key, 'image': b});
    final j = jsonDecode(r.body);
    return (r.statusCode == 200 && j['success'] == true) ? j['data']['url'] : null;
  }

  Future<void> _save() async {
    setState(() => _isLoading = true);
    try {
      String origUrl = _currentOrigImg;
      String altUrl = _currentAltImg;
      if (_newOrigFile != null) { origUrl = await _uploadImg(_newOrigFile!) ?? origUrl; }
      if (_newAltFile != null) { altUrl = await _uploadImg(_newAltFile!) ?? altUrl; }
      await widget.doc.reference.update({
        'originalFood': _origCtrl.text.trim(), 'alternativeFood': _altCtrl.text.trim(),
        'reason': _reasonCtrl.text.trim(), 'originalImage': origUrl, 'alternativeImage': altUrl,
        'status': 'approved',
      });
      if (mounted) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تعديل البديل ✅'), backgroundColor: kColor)); Navigator.pop(context); }
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e'))); }
    finally { if (mounted) setState(() => _isLoading = false); }
  }

  Widget _imgPicker(XFile? file, String currentUrl, Color color, Function(XFile) onPicked) => GestureDetector(
    onTap: () async { final p = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85); if (p != null) onPicked(p); },
    child: Container(height: 160, width: double.infinity,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(15), border: Border.all(color: color, width: 2), color: Colors.grey[100]),
      child: ClipRRect(borderRadius: BorderRadius.circular(13),
        child: file != null ? Image.file(File(file.path), fit: BoxFit.cover)
          : currentUrl.isNotEmpty
            ? Stack(fit: StackFit.expand, children: [
                Image.network(currentUrl, fit: BoxFit.cover, errorBuilder: (c,e,s) => const Icon(Icons.broken_image, size: 50)),
                Container(alignment: Alignment.bottomCenter,
                  decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black54])),
                  padding: const EdgeInsets.all(10),
                  child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.camera_alt, color: Colors.white, size: 18), SizedBox(width: 6), Text('اضغط لتغيير الصورة', style: TextStyle(color: Colors.white, fontFamily: 'Tajawal'))]))])
            : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.add_a_photo_outlined, size: 50, color: color),
                const SizedBox(height: 8), Text('اضغط لاختيار صورة', style: TextStyle(color: color, fontFamily: 'Tajawal'))]))),
  );

  Widget _tf(TextEditingController c, String label, IconData icon, {int lines = 1}) => Padding(
    padding: const EdgeInsets.only(bottom: 15),
    child: TextField(controller: c, maxLines: lines, keyboardType: lines > 1 ? TextInputType.multiline : TextInputType.text,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon, color: kColor), border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)))));

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('تعديل البديل الصحي', style: TextStyle(fontFamily: 'Tajawal')), backgroundColor: kColor, foregroundColor: Colors.white),
    body: _isLoading ? const Center(child: CircularProgressIndicator(color: kColor))
      : SingleChildScrollView(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('🚫 صورة الأكل الأصلي', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red, fontFamily: 'Tajawal')),
          const SizedBox(height: 8),
          _imgPicker(_newOrigFile, _currentOrigImg, Colors.red, (f) => setState(() => _newOrigFile = f as XFile)),
          const SizedBox(height: 16),
          const Text('✅ صورة البديل الصحي', style: TextStyle(fontWeight: FontWeight.bold, color: kColor, fontFamily: 'Tajawal')),
          const SizedBox(height: 8),
          _imgPicker(_newAltFile, _currentAltImg, kColor, (f) => setState(() => _newAltFile = f as XFile)),
          const SizedBox(height: 20),
          _tf(_origCtrl, 'اسم الأكل الأصلي', Icons.dangerous_outlined),
          _tf(_altCtrl, 'اسم البديل الصحي', Icons.spa_outlined),
          _tf(_reasonCtrl, 'سبب الاستبدال', Icons.info_outline, lines: 4),
          const SizedBox(height: 20),
          SizedBox(height: 55,
            child: ElevatedButton.icon(onPressed: _save, icon: const Icon(Icons.save),
              label: const Text('حظ التعديلات', style: TextStyle(fontSize: 18, fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(backgroundColor: kColor, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))))),
          const SizedBox(height: 20),
        ])),
  );
}

class AdminOrdersScreen extends StatelessWidget {
  const AdminOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const kPrimaryColor = Color(0xFF1E6F5C);
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text('إدارة الطلبات 📦', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
        backgroundColor: kPrimaryColor,
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 0,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('orders').orderBy('timestamp', descending: true).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: kPrimaryColor));
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const Center(child: Text('لا توجد طلبات حتى الآن', style: TextStyle(fontFamily: 'Tajawal')));

          final orders = snapshot.data!.docs;
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: orders.length,
            itemBuilder: (context, index) {
              final doc = orders[index];
              final data = doc.data() as Map<String, dynamic>;
              final timestamp = (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now();
              final items = List<Map<String, dynamic>>.from(data['items'] ?? []);
              final total = (data['totalAmount'] ?? 0.0).toDouble();
              final city = data['shippingAddress']?['city'] ?? '';
              final street = data['shippingAddress']?['street'] ?? '';
              final phone = data['shippingAddress']?['phone'] ?? '';
              final status = data['status'] ?? 'جاري التجهيز ';

              Color getStatusColor(String s) {
                if (s == 'مكتمل ✅') return Colors.green;
                if (s == 'مروض ') return Colors.red;
                if (s == 'جاري التوصيل 🚚') return Colors.blue;
                return Colors.orange;
              }

              final validStatuses = ['جاري التجهيز ', 'جاري التوصيل 🚚', 'مكتمل ✅', 'مروض '];
              final displayStatus = validStatuses.contains(status) ? status : 'جاري التجهيز ';

              return Card(
                elevation: 4,
                shadowColor: Colors.black12,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                margin: const EdgeInsets.only(bottom: 16),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('تاريخ الطلب:', style: TextStyle(color: Colors.grey[600], fontSize: 12, fontFamily: 'Tajawal')),
                              Text('${timestamp.day}/${timestamp.month}/${timestamp.year} - ${timestamp.hour}:${timestamp.minute.toString().padLeft(2, '0')}', style: const TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Tajawal', fontSize: 14)),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color: getStatusColor(displayStatus).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(color: getStatusColor(displayStatus).withOpacity(0.3)),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: displayStatus,
                                icon: Icon(Icons.arrow_drop_down, color: getStatusColor(displayStatus)),
                                style: TextStyle(color: getStatusColor(displayStatus), fontFamily: 'Tajawal', fontWeight: FontWeight.bold, fontSize: 13),
                                items: validStatuses.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                                onChanged: (val) {
                                  if (val != null) doc.reference.update({'status': val});
                                },
                              ),
                            ),
                          )
                        ],
                      ),
                      const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Divider()),
                      const Text('تاصيل المنتجات:', style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Tajawal', color: kPrimaryColor)),
                      const SizedBox(height: 8),
                      ...items.map((i) {
                         final itemName = i['product']?['name'] ?? i['name'] ?? 'اسم غير معرو';
                         return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(8)),
                                child: const Icon(Icons.shopping_bag_outlined, size: 16, color: kPrimaryColor),
                              ),
                              const SizedBox(width: 10),
                              Expanded(child: Text(itemName, style: const TextStyle(fontFamily: 'Tajawal', fontSize: 14, fontWeight: FontWeight.w500))),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(12)),
                                child: Text('x${i['quantity']}', style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 13)),
                              ),
                            ],
                          ),
                         );
                      }),
                      const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Divider()),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('الإجمالي', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, fontFamily: 'Tajawal')),
                          Text('${total.toStringAsFixed(2)} د.ل', style: const TextStyle(color: kPrimaryColor, fontWeight: FontWeight.bold, fontSize: 18, fontFamily: 'Tajawal')),
                        ],
                      ),
                      if (city.isNotEmpty || phone.isNotEmpty) ...[
                        const SizedBox(height: 15),
                        Container(
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(color: kPrimaryColor.withOpacity(0.05), borderRadius: BorderRadius.circular(15), border: Border.all(color: kPrimaryColor.withOpacity(0.1))),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                Container(padding: const EdgeInsets.all(6), decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle), child: const Icon(Icons.location_on, size: 16, color: Colors.redAccent)), 
                                const SizedBox(width: 10), 
                                Expanded(child: Text('$city - $street', style: const TextStyle(fontSize: 13, fontFamily: 'Tajawal', fontWeight: FontWeight.w600)))
                              ]),
                              const SizedBox(height: 10),
                              Row(children: [
                                Container(padding: const EdgeInsets.all(6), decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle), child: const Icon(Icons.phone, size: 16, color: Colors.blueAccent)), 
                                const SizedBox(width: 10), 
                                Text(phone, style: const TextStyle(fontSize: 13, fontFamily: 'Tajawal', fontWeight: FontWeight.w600, letterSpacing: 1))
                              ]),
                            ],
                          ),
                        ),
                      ]
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
