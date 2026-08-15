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
        if (type == 0) _pImageFile = picked;
        else if (type == 1) _sImageFile = picked;
        else if (type == 2) _rImageFile = picked;
        else if (type == 3) _altOriginalImageFile = picked;
        else if (type == 4) _altAlternativeImageFile = picked;
      });
    }
  }

  Future<void> _uploadProduct() async {
    if (!_productFormKey.currentState!.validate()) return;
    if (_pImageFile == null) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الرجاء اختيار صورة!'))); return; }
    setState(() => _isLoading = true);
    try {
      final imageUrl = await _uploadImageToImgbb(_pImageFile!);
      if (imageUrl == null) throw Exception('فشل الرفع إلى ImgBB');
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

  Future<void> _seedDummyProducts() async {
    setState(() => _isLoading = true);
    try {
      final List<Map<String, dynamic>> dummyProducts = [
        {
          'name': 'خبز شوفان صحي',
          'price': 5.0,
          'category': 'مخبوزات',
          'storeName': 'مخبز الطبيعة',
          'description': 'خبز مصنوع من الشوفان الخالص بدون دقيق أبيض، مناسب للدايت ولمرضى السكري.',
          'imageUrl': 'https://images.unsplash.com/photo-1509440159596-0249088772ff?w=400&q=80',
          'isHealthy': true,
        },
        {
          'name': 'عسل سدر طبيعي 100%',
          'price': 45.0,
          'category': 'طبيعي',
          'storeName': 'مناحل الشفاء',
          'description': 'عسل سدر أصلي ممتاز لتقوية المناعة وتخفيف السعال، خالي من السكر الصناعي.',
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
          'description': 'بروتين سريع الامتصاص لبناء العضلات، خالي من السكر المضاف.',
          'imageUrl': 'https://images.unsplash.com/photo-1593095948071-474c5cc2989d?w=400&q=80',
          'isHealthy': true,
        },
        {
          'name': 'زبدة فول سوداني طبيعية',
          'price': 15.0,
          'category': 'طبيعي',
          'storeName': 'سوبر ماركت الطبيعة',
          'description': 'زبدة فول سوداني خالية من الزيوت المهدرجة والسكر.',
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
          const SnackBar(content: Text('تم إضافة منتجات تجريبية بنجاح! 📦'), backgroundColor: kPrimaryColor)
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
      if (imageUrl == null) throw Exception('فشل الرفع إلى ImgBB');
      await FirebaseFirestore.instance.collection('stores').add({
        'name': _sNameController.text.trim(),
        'address': _sAddressController.text.trim(),
        'mapUrl': _sMapUrlController.text.trim(),
        'imageUrl': imageUrl,
        'isOnline': _isOnlineStore,
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تمت الإضافة بنجاح! ✅'), backgroundColor: kPrimaryColor));
        _sNameController.clear(); _sAddressController.clear(); _sMapUrlController.clear();
        setState(() { _sImageFile = null; _isOnlineStore = false; });
      }
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e'))); }
    finally { if (mounted) setState(() => _isLoading = false); }
  }

  Future<void> _seedDefaultAlternatives() async {
    setState(() => _isLoading = true);
    try {
      final existing = await FirebaseFirestore.instance.collection('healthy_alternatives').get();
      final existingNames = existing.docs.map((d) => d.data()['originalFood'] as String?).where((n) => n != null).toList();

      final List<Map<String, dynamic>> defaults = [
        {
          'originalFood': 'السكر الأبيض',
          'alternativeFood': 'عسل طبيعي',
          'reason': 'العسل الطبيعي غني بمضادات الأكسدة والإنزيمات المفيدة، بينما السكر الأبيض مُكرَّر ولا يحتوي على أي قيمة غذائية.',
          'originalImage': 'https://images.unsplash.com/photo-1559181567-c3190ca9d112?w=400&q=80',
          'alternativeImage': 'https://images.unsplash.com/photo-1587049352846-4a222e784d38?w=400&q=80',
        },
        {
          'originalFood': 'الخبز الأبيض',
          'alternativeFood': 'خبز القمح الكامل',
          'reason': 'خبز القمح الكامل غني بالألياف والمعادن ويُبطئ امتصاص السكر، عكس الخبز الأبيض الذي يرفع السكر بسرعة.',
          'originalImage': 'https://images.unsplash.com/photo-1587536849024-50c43cd1d963?w=400&q=80',
          'alternativeImage': 'https://images.unsplash.com/photo-1509440159596-0249088772ff?w=400&q=80',
        },
        {
          'originalFood': 'الأرز الأبيض',
          'alternativeFood': 'الأرز البني',
          'reason': 'الأرز البني يحتوي على القشرة الخارجية الغنية بالألياف والفيتامينات، وهو أقل تأثيراً على مستوى السكر في الدم.',
          'originalImage': 'https://images.unsplash.com/photo-1536304447766-da0ed4ce1b73?w=400&q=80',
          'alternativeImage': 'https://images.unsplash.com/photo-1586201375761-83865001e31c?w=400&q=80',
        },
        {
          'originalFood': 'الحليب كامل الدسم',
          'alternativeFood': 'حليب اللوز',
          'reason': 'حليب اللوز خالٍ من اللاكتوز ومنخفض السعرات، مثالي لمن لديهم حساسية للاكتوز أو يريدون تقليل الدهون.',
          'originalImage': 'https://images.unsplash.com/photo-1563636619-e9143da7973b?w=400&q=80',
          'alternativeImage': 'https://images.unsplash.com/photo-1600185365926-3a2ce3cdb9eb?w=400&q=80',
        },
        {
          'originalFood': 'الزبدة العادية',
          'alternativeFood': 'زيت الزيتون',
          'reason': 'زيت الزيتون البكر الممتاز يحتوي على دهون أحادية غير مشبعة مفيدة للقلب، بعكس الزبدة الغنية بالدهون المشبعة.',
          'originalImage': 'https://images.unsplash.com/photo-1589985270826-4b7bb135bc9d?w=400&q=80',
          'alternativeImage': 'https://images.unsplash.com/photo-1474979266404-7eaacbcd87c5?w=400&q=80',
        },
        {
          'originalFood': 'المشروبات الغازية',
          'alternativeFood': 'ماء مع ليمون ونعناع',
          'reason': 'المشروبات الغازية مليئة بالسكر والمواد الحافظة. ماء الليمون والنعناع يُرطب الجسم ويُعزز الهضم بشكل طبيعي.',
          'originalImage': 'https://images.unsplash.com/photo-1624517452488-04869289c4ca?w=400&q=80',
          'alternativeImage': 'https://images.unsplash.com/photo-1556679343-c7306c1976bc?w=400&q=80',
        },
        {
          'originalFood': 'البطاطس المقلية',
          'alternativeFood': 'البطاطا الحلوة المشوية',
          'reason': 'البطاطا الحلوة المشوية غنية بفيتامين A والألياف وذات مؤشر جلايسيمي أقل من البطاطس المقلية بالزيت.',
          'originalImage': 'https://images.unsplash.com/photo-1630384060421-cb20d0e0649d?w=400&q=80',
          'alternativeImage': 'https://images.unsplash.com/photo-1596097635121-14b63b7a0c19?w=400&q=80',
        },
        {
          'originalFood': 'رقائق الشيبس',
          'alternativeFood': 'المكسرات الطبيعية',
          'reason': 'المكسرات الطبيعية غنية بالدهون الصحية والبروتين والمعادن، بينما الشيبس مليء بالملح والدهون المهدرجة الضارة.',
          'originalImage': 'https://images.unsplash.com/photo-1566478989037-eec170784d0b?w=400&q=80',
          'alternativeImage': 'https://images.unsplash.com/photo-1598454444604-0b8c2c3e5fdd?w=400&q=80',
        },
        {
          'originalFood': 'الآيس كريم',
          'alternativeFood': 'فاكهة مجمدة مهروسة',
          'reason': 'الفاكهة المجمدة المهروسة (مثل الموز والمانجو) تُعطيك نفس الإحساس الكريمي بدون سكر مضاف أو دهون مشبعة.',
          'originalImage': 'https://images.unsplash.com/photo-1563805042-7684c019e1cb?w=400&q=80',
          'alternativeImage': 'https://images.unsplash.com/photo-1505252585461-04db1eb84625?w=400&q=80',
        },
        {
          'originalFood': 'الملح الأبيض الزائد',
          'alternativeFood': 'الأعشاب والتوابل الطبيعية',
          'reason': 'الإكثار من الملح يرفع ضغط الدم. استخدام الكركم والكمون والزعتر يُضيف نكهة رائعة ويُقلل الالتهابات.',
          'originalImage': 'https://images.unsplash.com/photo-1518110925495-5fe2fda0442c?w=400&q=80',
          'alternativeImage': 'https://images.unsplash.com/photo-1506368083636-6defb67639a2?w=400&q=80',
        },
        {
          'originalFood': 'الشوكولاتة بالحليب',
          'alternativeFood': 'الشوكولاتة الداكنة',
          'reason': 'الشوكولاتة الداكنة (70%+) غنية بمضادات الأكسدة والمغنيسيوم وأقل سكراً بكثير من الشوكولاتة بالحليب.',
          'originalImage': 'https://images.unsplash.com/photo-1548907040-4d42de1f4bb5?w=400&q=80',
          'alternativeImage': 'https://images.unsplash.com/photo-1511381939415-e44015466834?w=400&q=80',
        },
        {
          'originalFood': 'المايونيز',
          'alternativeFood': 'الأفوكادو المهروس',
          'reason': 'الأفوكادو يمنحك نفس الكريمية الغنية مع دهون صحية أحادية غير مشبعة وفيتامينات متعددة، بدلاً من الدهون المشبعة في المايونيز.',
          'originalImage': 'https://images.unsplash.com/photo-1512290923902-8a9f81dc236c?w=400&q=80',
          'alternativeImage': 'https://images.unsplash.com/photo-1519162808019-7de1683fa2ad?w=400&q=80',
        },
      ];

      final itemsToAdd = defaults.where((item) => !existingNames.contains(item['originalFood'])).toList();
      
      if (itemsToAdd.isEmpty) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('جميع البدائل الافتراضية موجودة بالفعل ✅'), backgroundColor: Colors.orange));
        return;
      }

      final batch = FirebaseFirestore.instance.batch();
      for (final item in itemsToAdd) {
        final ref = FirebaseFirestore.instance.collection('healthy_alternatives').doc();
        batch.set(ref, {...item, 'createdAt': FieldValue.serverTimestamp()});
      }
      await batch.commit();

      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم إضافة ${itemsToAdd.length} بدائل جديدة بنجاح! 🌿'), backgroundColor: const Color(0xFF1E6F5C)));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _uploadAlternative() async {
    if (!_altFormKey.currentState!.validate()) return;
    if (_altOriginalImageFile == null) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الرجاء اختيار صورة الأكل الأصلي!'))); return; }
    if (_altAlternativeImageFile == null) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الرجاء اختيار صورة البديل الصحي!'))); return; }
    setState(() => _isLoading = true);
    try {
      final originalUrl = await _uploadImageToImgbb(_altOriginalImageFile!);
      if (originalUrl == null) throw Exception('فشل رفع صورة الأكل الأصلي');
      final alternativeUrl = await _uploadImageToImgbb(_altAlternativeImageFile!);
      if (alternativeUrl == null) throw Exception('فشل رفع صورة البديل');
      await FirebaseFirestore.instance.collection('healthy_alternatives').add({
        'originalFood': _altOriginalNameCtrl.text.trim(),
        'alternativeFood': _altAlternativeNameCtrl.text.trim(),
        'reason': _altReasonCtrl.text.trim(),
        'originalImage': originalUrl,
        'alternativeImage': alternativeUrl,
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تمت إضافة البديل بنجاح! 🌿'), backgroundColor: kPrimaryColor));
        _altOriginalNameCtrl.clear(); _altAlternativeNameCtrl.clear(); _altReasonCtrl.clear();
        setState(() { _altOriginalImageFile = null; _altAlternativeImageFile = null; });
      }
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e'))); }
    finally { if (mounted) setState(() => _isLoading = false); }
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

  Future<void> _uploadRecipe() async {
    if (!_recipeFormKey.currentState!.validate()) return;
    if (_rImageFile == null) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الرجاء اختيار صورة للأكلة!'))); return; }
    setState(() => _isLoading = true);
    try {
      final fileBytes = await _rImageFile!.readAsBytes();
      final base64Image = base64Encode(fileBytes);
      final response = await http.post(
        Uri.parse('https://api.imgbb.com/1/upload'),
        body: {'key': AppConfig.imgbbApiKey, 'image': base64Image},
      );
      final jsonResponse = jsonDecode(response.body);
      String imageUrl = '';
      if (response.statusCode == 200 && jsonResponse['success'] == true) {
        imageUrl = jsonResponse['data']['url'];
      } else {
        // Fallback placeholder if ImgBB fails
        imageUrl = 'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?auto=format&fit=crop&w=500&q=60';
      }
      await FirebaseFirestore.instance.collection('libyan_recipes').add({
        'title': _rTitleController.text.trim(),
        'calories': int.tryParse(_rCaloriesController.text) ?? 0,
        'prepTime': int.tryParse(_rTimeController.text) ?? 0,
        'ingredients': _rIngredientsController.text.split('\n').where((s) => s.isNotEmpty).toList(),
        'instructions': _rInstructionsController.text.split('\n').where((s) => s.isNotEmpty).toList(),
        'advice': _rAdviceController.text.trim(),
        'imageUrl': imageUrl,
        'isHealthy': true,
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تمت إضافة الأكلة بنجاح! 🥘'), backgroundColor: kPrimaryColor));
        _rTitleController.clear(); _rCaloriesController.clear(); _rTimeController.clear();
        _rIngredientsController.clear(); _rInstructionsController.clear(); _rAdviceController.clear();
        setState(() => _rImageFile = null);
      }
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e'))); }
    finally { if (mounted) setState(() => _isLoading = false); }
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
      return const Scaffold(body: Center(child: Text('غير مصرح لك بدخول هذه الصفحة')));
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
          _buildStatCard('إجمالي المستخدمين المسجلين', 'users', Icons.people, Colors.blue, note: 'جميع البريدات المسجلة'),
          _buildStatCard('الملفات الطبية المكتملة', 'health_profiles', Icons.health_and_safety, Colors.teal, filterField: 'isProfileSetup', filterValue: true),
          _buildConditionsBreakdown(),
          const Divider(height: 40),
          _buildStatCard('إجمالي المنتجات المعروضة', 'products', Icons.shopping_cart, Colors.green),
          _buildStatCard('المتاجر المشتركة', 'stores', Icons.store, Colors.orange),
          _buildStatCard('طلبات المستخدمين', 'orders', Icons.receipt_long, Colors.indigo),
          _buildStatCard('التنبيهات العالمية المرسلة', 'global_notifications', Icons.campaign, Colors.purple),
          _buildStatCard('الأكلات الليبية في الموسوعة', 'libyan_recipes', Icons.restaurant, Colors.brown),
          _buildStatCard('البدائل الصحية المضافة', 'healthy_alternatives', Icons.swap_horiz_rounded, Colors.green),
        ],
      ),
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
            _buildTextField(controller: _pDescController, label: 'الوصف التفصيلي', icon: Icons.description_outlined, maxLines: 3),
            _buildCategoryDropdown(),
            const SizedBox(height: 40),
            _buildSubmitButton('نشر المنتج 🚀', _uploadProduct, kPrimaryColor),
            const SizedBox(height: 10),
            _buildSubmitButton('إضافة منتجات تجريبية (Seeder) 📦', _seedDummyProducts, Colors.orange),
            const SizedBox(height: 30),
            const Divider(),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Text('المنتجات المضافة مسبقاً', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, fontFamily: 'Tajawal')),
            ),
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('products').orderBy('createdAt', descending: true).snapshots(),
              builder: (context, snap) {
                if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                if (snap.data!.docs.isEmpty) return const Center(child: Padding(padding: EdgeInsets.all(20), child: Text('لا توجد منتجات مضافة بعد', style: TextStyle(color: Colors.grey, fontFamily: 'Tajawal'))));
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
        title: const Text('تأكيد الحذف', style: TextStyle(fontFamily: 'Tajawal')),
        content: const Text('هل أنت متأكد من حذف هذا العنصر نهائياً؟', style: TextStyle(fontFamily: 'Tajawal')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          TextButton(
            onPressed: () async { await ref.delete(); if (ctx.mounted) Navigator.pop(ctx); },
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Widget _buildRecipeTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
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
            _buildSubmitButton('إضافة الأكلة للموسوعة 🥘', _uploadRecipe, Colors.brown),
          ],
        ),
      ),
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
            _buildTextField(controller: _sAddressController, label: _isOnlineStore ? 'وصف المتجر (أونلاين)' : 'العنوان بالتفصيل', icon: Icons.location_on),

            // --- Map Link Field + Guide ---
            _buildTextField(
              controller: _sMapUrlController,
              label: _isOnlineStore ? 'رابط صفحة الفيسبوك' : 'رابط Google Maps (انسخه مباشرة)',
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
                      Text('كيف تحصل على رابط الموقع الصحيح؟',
                        style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue.shade700, fontFamily: 'Tajawal', fontSize: 13)),
                    ]),
                    const SizedBox(height: 10),
                    ...[
                      ('1', 'افتح Google Maps على هاتفك 📱'),
                      ('2', 'ابحث عن المحل أو حرّك الخريطة لموقعه'),
                      ('3', 'اضغط على الموقع أو اسم المحل'),
                      ('4', 'اضغط على "مشاركة" ثم "نسخ الرابط"'),
                      ('5', 'الصق الرابط في خانة رابط Google Maps أعلاه ✅'),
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
              title: const Text('متجر أونلاين فقط', style: TextStyle(fontFamily: 'Tajawal')),
              value: _isOnlineStore,
              onChanged: (v) => setState(() => _isOnlineStore = v),
            ),
            const SizedBox(height: 20),
            _buildSubmitButton('إضافة المتجر 🏪', _uploadStore, Colors.orange),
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
              child: Text('إعدادات الاستهداف الذكي 🎯', style: TextStyle(fontWeight: FontWeight.bold, color: kPrimaryColor)),
            ),
            DropdownButtonFormField<String>(
              value: _selectedTargetAudience,
              decoration: InputDecoration(labelText: 'الفئة المستهدفة', prefixIcon: const Icon(Icons.people_outline, color: kPrimaryColor), border: OutlineInputBorder(borderRadius: BorderRadius.circular(15))),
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
            const Text('سيصل هذا التنبيه فقط للمستخدمين الذين يطابقون الفئة المختارة بناءً على ملفهم الصحي.',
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
        title: const Text('تعديل التنبيه ✏️', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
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
            child: const Text('حفظ', style: TextStyle(fontFamily: 'Tajawal')),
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
      child: Form(
        key: _altFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Seed Button Banner
            Container(
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1E6F5C), Color(0xFF29A073)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  const Row(
                    children: [
                      Icon(Icons.auto_awesome, color: Colors.white, size: 20),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'تعبئة البدائل الافتراضية تلقائياً',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontFamily: 'Tajawal', fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'اضغط الزر أدناه لإضافة 12 بديل صحي جاهز مع صور مناسبة لكل بديل.',
                    style: TextStyle(color: Colors.white70, fontFamily: 'Tajawal', fontSize: 12),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _seedDefaultAlternatives,
                      icon: const Icon(Icons.download_rounded, size: 18),
                      label: const Text('تعبئة البدائل الآن 🌿', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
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
              child: Text('أو أضف بديلاً يدوياً 📝', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, fontFamily: 'Tajawal', color: kPrimaryColor)),
            ),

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
            _buildTextField(controller: _altReasonCtrl, label: 'سبب الاستبدال (الفائدة الصحية)', icon: Icons.info_outline, maxLines: 4),
            const SizedBox(height: 20),
            _buildSubmitButton('إضافة البديل الصحي 🌿', _uploadAlternative, const Color(0xFF1E6F5C)),
            const SizedBox(height: 20),
            const Divider(),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Text('البدائل المضافة مسبقاً', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, fontFamily: 'Tajawal')),
            ),
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('healthy_alternatives').orderBy('createdAt', descending: true).snapshots(),
              builder: (context, snap) {
                if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                if (snap.data!.docs.isEmpty) return const Center(child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Icon(Icons.swap_horiz_rounded, size: 50, color: Colors.grey),
                      SizedBox(height: 10),
                      Text('لا توجد بدائل مضافة بعد\nاضغط "تعبئة البدائل الآن" أعلاه',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey, fontFamily: 'Tajawal', height: 1.6)),
                    ],
                  ),
                ));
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
                            tooltip: 'حذف',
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


  Widget _buildCategoryDropdown() {
    return Row(
      children: [
        Expanded(
          child: DropdownButtonFormField<String>(
            value: _selectedCategory,
            decoration: InputDecoration(
              labelText: 'التصنيف',
              prefixIcon: const Icon(Icons.category_outlined, color: kPrimaryColor),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
            ),
            items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
            onChanged: (v) => setState(() => _selectedCategory = v!),
          ),
        ),
        const SizedBox(width: 10),
        Tooltip(
          message: 'إضافة تصنيف جديد',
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
        title: const Text('إضافة تصنيف جديد', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textAlign: TextAlign.right,
          decoration: InputDecoration(
            hintText: 'اسم التصنيف (مثل: عضوي)',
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
                  SnackBar(content: Text('تمت إضافة تصنيف "$name" ✅'), backgroundColor: kPrimaryColor),
                );
              } else if (_categories.contains(name)) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('هذا التصنيف موجود بالفعل'), backgroundColor: Colors.orange),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: kPrimaryColor, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: const Text('إضافة', style: TextStyle(fontFamily: 'Tajawal')),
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
        title: const Text('تأكيد الحذف'),
        content: const Text('هل أنت متأكد من حذف هذا العنصر نهائياً؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          TextButton(
            onPressed: () async {
              await ref.delete();
              if (context.mounted) Navigator.pop(context);
            }, 
            child: const Text('حذف', style: TextStyle(color: Colors.red))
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
        title: const Text('تعديل التنبيه ✏️', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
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
            child: const Text('حفظ', style: TextStyle(fontFamily: 'Tajawal')),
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
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('فشل رفع الصورة، تم الحفظ بالصورة القديمة'), backgroundColor: Colors.orange));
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
                                  Text('اضغط لاختيار صورة من هاتفك', style: TextStyle(color: kColor, fontFamily: 'Tajawal')),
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
                    decoration: InputDecoration(labelText: 'المكونات (كل مكون في سطر)', prefixIcon: const Icon(Icons.list, color: kColor), border: OutlineInputBorder(borderRadius: BorderRadius.circular(15))),
                    maxLines: 5,
                  ),
                  const SizedBox(height: 15),
                  TextFormField(
                    controller: _instructionsCtrl,
                    decoration: InputDecoration(labelText: 'طريقة التحضير (كل خطوة في سطر)', prefixIcon: const Icon(Icons.format_list_numbered, color: kColor), border: OutlineInputBorder(borderRadius: BorderRadius.circular(15))),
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
                      label: const Text('حفظ التعديلات', style: TextStyle(fontSize: 18, fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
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
          _tf(_descCtrl, 'الوصف', Icons.description_outlined, lines: 3),
          const SizedBox(height: 20),
          SizedBox(width: double.infinity, height: 55,
            child: ElevatedButton.icon(onPressed: _save, icon: const Icon(Icons.save),
              label: const Text('حفظ', style: TextStyle(fontSize: 18, fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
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
                  Text('كيف تحصل على الرابط الصحيح؟',
                    style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue.shade700, fontFamily: 'Tajawal', fontSize: 13)),
                ]),
                const SizedBox(height: 10),
                ...[
                  ('1', 'افتح Google Maps على هاتفك 📱'),
                  ('2', 'ابحث عن المحل أو انتقل لموقعه'),
                  ('3', 'اضغط على اسم المحل أو الدبوس'),
                  ('4', 'اضغط "مشاركة" ثم "نسخ الرابط"'),
                  ('5', 'الصق الرابط في الخانة أعلاه ✅'),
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
              label: const Text('حفظ التعديلات', style: TextStyle(fontSize: 18, fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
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
              label: const Text('حفظ التعديلات', style: TextStyle(fontSize: 18, fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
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
              final status = data['status'] ?? 'جاري التجهيز ⏳';

              Color getStatusColor(String s) {
                if (s == 'مكتمل ✅') return Colors.green;
                if (s == 'مرفوض ❌') return Colors.red;
                if (s == 'جاري التوصيل 🚚') return Colors.blue;
                return Colors.orange;
              }

              final validStatuses = ['جاري التجهيز ⏳', 'جاري التوصيل 🚚', 'مكتمل ✅', 'مرفوض ❌'];
              final displayStatus = validStatuses.contains(status) ? status : 'جاري التجهيز ⏳';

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
                      const Text('تفاصيل المنتجات:', style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Tajawal', color: kPrimaryColor)),
                      const SizedBox(height: 8),
                      ...items.map((i) {
                         final itemName = i['product']?['name'] ?? i['name'] ?? 'اسم غير معروف';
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
