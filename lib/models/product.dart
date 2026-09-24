// ============================================================
// الملف: models/product.dart
// الوظيفة: تعريف هيكل بيانات المنتج الصحي
// المكانة: Model Layer — يمثل بيانات منتج واحد من قاعدة البيانات
//
// 🎯 ما هو الـ Model؟
//   الـ Model هو "قالب" أو "نموذج" يصف شكل البيانات.
//   مثل: كيف يبدو المنتج؟ ما معلوماته؟
//
// 🔗 من يستخدم هذا الملف؟
//   - CartProvider → يحتفظ بقائمة Product في عربة التسوق
//   - AllProductsScreen → يعرض قائمة Products
//   - ProductDetailsScreen → يعرض تفاصيل Product واحد
//   - firebase_service.dart → يحوّل بيانات Firestore إلى Product
//   - admin_panel_screen.dart → يرفع Products جديدة لـ Firestore
// ============================================================

// ============================================================
// class Product — كلاس يمثل منتجاً صحياً واحداً
//
// 🔍 لماذا final في كل الخصائص؟
//   final يعني: "لا يمكن تغيير هذه القيمة بعد إنشاء الكائن".
//   هذا يجعل الـ Model غير قابل للتعديل (Immutable).
//   لتعديل منتج، نُنشئ نسخة جديدة بدلاً من تعديل القديمة.
//   هذا Pattern يُقلل من الأخطاء.
// ============================================================
class Product {
  // معرّف فريد للمنتج — يأتي من Firestore (Document ID)
  final String id;

  // اسم المنتج (مثال: مكرونة ذرة)
  final String name;

  // وصف أو مكونات (مثال: خالية من الجلوتين واللاكتوز)
  final String description;

  // السعر (double يسمح بأرقام عشرية مثل 15.5 دينار)
  final double price;

  // رابط صورة المنتج (URL مخزّن في Firebase Storage أو imgbb)
  final String imageUrl;

  // اسم المتجر الذي يبيع هذا المنتج (مثال: غدائك دوائك)
  final String storeName;

  // التصنيف الصحي (مثال: خالي من الجلوتين، خالي من اللاكتوز)
  // يُستخدم لفلترة المنتجات حسب الحالة الصحية للمستخدم
  final String category;

  // ============================================================
  // Constructor — دالة الإنشاء (البناء)
  //
  // 🔍 ما هو Constructor؟
  //   الدالة التي تُستدعى عند إنشاء نسخة (object) من الكلاس.
  //   مثال: Product(id: '1', name: 'مكرونة', ...)
  //
  // 🔍 ما معنى required؟
  //   هذا المعامل إلزامي — لا يمكن إنشاء Product بدونه.
  //   إذا نسيت إحدى القيم، سيُعطيك Dart خطأ وقت الترجمة
  //   وليس وقت التشغيل.
  //
  // 🔍 لماذا نستخدم Named Parameters {}؟
  //   لوضوح الكود: نكتب product(name: 'مكرونة') بدلاً من
  //   product('مكرونة') وهو أوضح خاصة عند 7 معاملات.
  // ============================================================
  Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.imageUrl,
    required this.storeName,
    required this.category,
  });

  // ============================================================
  // BLOCK 1: factory Product.fromMap() — مُحوِّل Firestore → Product
  //
  // 🔍 ما هو factory constructor؟
  //   نوع خاص من الـ Constructor لا يُنشئ النسخة مباشرة،
  //   بل يقرر كيف يُنشئها (يمكنه إعادة نسخة موجودة أو نسخة مختلفة).
  //   هنا نستخدمه لتحويل Map (بيانات خام) إلى Product object.
  //
  // 🔍 ما هو Map<String, dynamic>؟
  //   Map هي بنية بيانات مفتاح-قيمة (مثل Dictionary في Python).
  //   String → نوع المفتاح (اسم الحقل مثل 'name')
  //   dynamic → نوع القيمة يمكن أن يكون أي شيء (String, int, double...)
  //
  // 🔍 ما معنى map['name'] ?? ''؟
  //   map['name'] → يجلب قيمة مفتاح 'name' من الـ Map
  //   ?? '' → إذا كانت null (غير موجودة)، استخدم '' (نص فارغ)
  //   هذا يحمي من حالات حيث الحقل غير موجود في Firestore
  //
  // 🔍 ما معنى (map['price'] ?? 0.0).toDouble()؟
  //   map['price'] قد تكون int (5) أو double (5.0) في Firestore
  //   .toDouble() تضمن أن القيمة دائماً double
  //
  // 🔍 من يستدعي هذه الدالة؟
  //   ApiService وFirebaseService عند جلب المنتجات:
  //   Product.fromMap(doc.data(), doc.id)
  // ============================================================
  factory Product.fromMap(Map<String, dynamic> map, String documentId) {
    return Product(
      id: documentId,           // ID يأتي من Firestore كـ Parameter منفصل
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      price: (map['price'] ?? 0.0).toDouble(),
      imageUrl: map['imageUrl'] ?? '',
      storeName: map['storeName'] ?? '',
      category: map['category'] ?? '',
    );
  }

  // ============================================================
  // BLOCK 2: toMap() — مُحوِّل Product → Map لـ Firestore
  //
  // 🔍 لماذا نحتاج toMap()؟
  //   Firestore لا تقبل Dart Objects مباشرة — تقبل فقط Map<String, dynamic>.
  //   لذلك عند حفظ أو تحديث منتج في Firebase، نُحوِّله أولاً لـ Map.
  //
  // 🔍 لماذا لا نضع 'id' داخل toMap()؟
  //   لأن Firestore تحفظ الـ id كـ Document ID تلقائياً، وليس كحقل
  //   داخل الـ Document. لذلك id لا يُحفظ مرتين.
  //
  // 🔍 من يستدعي toMap()؟
  //   - CartProvider.CartItem.toMap() عند مزامنة السلة مع Firebase
  //   - admin_panel_screen عند رفع منتج جديد
  // ============================================================
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'description': description,
      'price': price,
      'imageUrl': imageUrl,
      'storeName': storeName,
      'category': category,
    };
  }
}