// ============================================================
// الملف: services/firebase_service.dart
// الوظيفة: بوابة موحّدة للتعامل مع Firebase Firestore
// المكانة: Service Layer — يُجرِّد عمليات قاعدة البيانات
//
// 🎯 مبدأ الـ Service Layer:
//   بدلاً من أن يكتب كل Provider وكل Screen كود Firebase مباشرة،
//   يتعاملون مع FirebaseService فقط.
//   هذا يُسمى "Separation of Concerns" — فصل المسؤوليات.
//   إذا غيّرنا من Firestore لقاعدة بيانات أخرى، نُغيِّر هنا فقط.
//
// 🔍 ما هي Firestore؟
//   قاعدة بيانات NoSQL سحابية من Google في Firebase.
//   تُنظِّم البيانات في:
//   - Collection (مجموعة): مثل مجلد — يحتوي على Documents
//   - Document: مثل ملف — يحتوي على Fields (حقول)
//   - Sub-collection: مجموعة داخل Document
//
// 🔍 هيكل قاعدة البيانات في هذا المشروع:
//   users/ (Collection)
//     └─ {userId}/ (Document)
//           ├─ favorites/ (Sub-collection) → وصفات المفضلة
//           ├─ symptoms/ (Sub-collection) → الأعراض
//           ├─ meals/ (Sub-collection) → الوجبات
//           ├─ notifications/ (Sub-collection) → الإشعارات
//           ├─ addresses/ (Sub-collection) → عناوين التوصيل
//           ├─ orders/ (Sub-collection) → طلبات المستخدم
//           ├─ cart/ (Sub-collection) → سلة التسوق
//           ├─ water_logs/ (Sub-collection) → سجل الماء
//           └─ calorie_logs/ (Sub-collection) → سجل السعرات
//
//   products/ (Collection) → منتجات المتجر (عامة)
//   recipes/ (Collection) → الوصفات (عامة)
//   orders/ (Collection) → جميع الطلبات (للمسؤول)
//   health_profiles/ (Collection) → الملفات الصحية
//   login_audit_logs/ (Collection) → سجل محاولات الدخول (للأمان)
// ============================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/recipe.dart';
import '../models/symptom.dart';
import '../models/meal.dart';
import '../models/user_profile.dart';
import '../models/review.dart';
import '../models/app_notification.dart';
import '../models/shipping_address.dart';
import '../models/app_order.dart';

class FirebaseService {
  // ============================================================
  // BLOCK 1: اتصالات Firebase
  //
  // 🔍 FirebaseFirestore.instance:
  //   Singleton (نسخة واحدة في التطبيق كله) للوصول لـ Firestore.
  //   لا نُنشئ اتصالاً جديداً في كل مرة — نستخدم نفس الاتصال.
  //
  // 🔍 FirebaseAuth.instance:
  //   Singleton للوصول لخدمة المصادقة.
  //   نستخدمه للحصول على userId الحالي.
  //
  // 🔍 userId getter:
  //   _auth.currentUser?.uid
  //   currentUser → المستخدم المسجَّل حالياً (أو null إذا لم يُسجَّل)
  //   ?. → Null-safe access (لا تُسبِّب خطأ إذا currentUser = null)
  //   .uid → معرّف المستخدم الفريد
  //   يُرجع String? (قد يكون null إذا لم يُسجَّل الدخول)
  // ============================================================
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // getter لجلب ID المستخدم الحالي بأمان
  String? get userId => _auth.currentUser?.uid;

  // ============================================================
  // BLOCK 2: المفضلة (Favorites)
  //
  // 🔍 تسلسل Firestore Path:
  //   _db.collection('users')     → مجموعة users
  //     .doc(userId)              → Document المستخدم
  //     .collection('favorites')  → Sub-collection المفضلة
  //     .doc(recipe.id)           → Document الوصفة
  //     .set({ ... })             → حفظ البيانات
  //
  // 🔍 لماذا .doc(recipe.id) وليس .add()?
  //   .add() يُولِّد ID عشوائياً تلقائياً
  //   .doc(recipe.id).set() → نُعيِّن ID بأنفسنا = ID الوصفة
  //   هذا يسمح بالتحقق السريع: هل الوصفة في المفضلة؟ (.doc(id).get())
  //
  // 🔍 try/catch في كل دالة:
  //   إذا انقطع الإنترنت أو حدث خطأ في Firestore
  //   → نطبع رسالة الخطأ بدلاً من تعطل التطبيق.
  //   هذا يُسمى Error Handling.
  // ============================================================

  // إضافة وصفة للمفضلة
  Future<void> addToFavorites(Recipe recipe) async {
    if (userId == null) return; // لا يوجد مستخدم مسجَّل → توقف
    try {
      await _db
          .collection('users')
          .doc(userId)
          .collection('favorites')
          .doc(recipe.id) // نستخدم ID الوصفة كـ Document ID
          .set({
        'id': recipe.id,
        'title': recipe.title,
        'imageUrl': recipe.imageUrl,
        'calories': recipe.calories,
        'prepTime': recipe.prepTime,
        'category': recipe.category,
        'advice': recipe.advice,
        'ingredients': recipe.ingredients,
        'instructions': recipe.instructions,
      });
      print('✅ تم إضافة الوصفة للمفضلة بنجاح!');
    } catch (e) {
      print('❌ خطأ في الحفظ: $e');
    }
  }

  // حذف وصفة من المفضلة
  Future<void> removeFromFavorites(String recipeId) async {
    if (userId == null) return;
    try {
      await _db
          .collection('users')
          .doc(userId)
          .collection('favorites')
          .doc(recipeId)
          .delete(); // حذف Document بأكمله
      print('🗑️ تم حذف الوصفة من المفضلة.');
    } catch (e) {
      print('❌ خطأ في الحذف: $e');
    }
  }

  // التحقق: هل هذه الوصفة في المفضلة؟
  // 🔍 يُرجع Future<bool> — يستغرق لحظة للتحقق من Firestore
  Future<bool> isFavorite(String recipeId) async {
    if (userId == null) return false;
    try {
      final doc = await _db
          .collection('users')
          .doc(userId)
          .collection('favorites')
          .doc(recipeId)
          .get(); // جلب Document واحد
      return doc.exists; // true إذا كانت الوصفة محفوظة في المفضلة
    } catch (e) {
      return false; // في حالة الخطأ، اعتبر أنها غير مفضَّلة
    }
  }

  // ============================================================
  // BLOCK 3: سجل الأعراض (Symptoms)
  //
  // 🔍 .add() في logSymptom:
  //   .add() يُولِّد Document بـ ID عشوائي تلقائياً.
  //   هنا نستخدمه لأن الأعراض لا تحتاج ID محدداً مسبقاً.
  //
  // 🔍 getSymptomsStream() → Stream<List<Symptom>>:
  //   .snapshots() → يُرجع Stream — تدفق مستمر من تحديثات Firestore
  //   .map() → يُحوِّل كل Firestore QuerySnapshot إلى List<Symptom>
  //   .orderBy('timestamp', descending: true) → ترتيب تنازلي (الأحدث أولاً)
  //
  // 🔍 ما هو Stream<List<Symptom>>؟
  //   تخيّلي نهراً يجري باستمرار. كل مرة تتغير بيانات الأعراض
  //   في Firestore، يُرسل النهر قائمة جديدة من Symptoms.
  //   SymptomProvider يستمع لهذا النهر بـ .listen()
  // ============================================================

  // تسجيل عَرَض جديد في Firestore
  Future<void> logSymptom(Symptom symptom) async {
    if (userId == null) return;
    try {
      await _db
          .collection('users')
          .doc(userId)
          .collection('symptoms')
          .add(symptom.toMap()); // .add() يُولِّد ID تلقائياً
      print('✅ تم تسجيل العرض بنجاح!');
    } catch (e) {
      print('❌ خطأ في تسجيل العرض: $e');
    }
  }

  // Stream مستمر للأعراض — يتحدث تلقائياً مع كل تغيير
  Stream<List<Symptom>> getSymptomsStream() {
    if (userId == null) return Stream.value([]); // مستخدم غير مسجَّل → Stream فارغ
    return _db
        .collection('users')
        .doc(userId)
        .collection('symptoms')
        .orderBy('timestamp', descending: true) // الأحدث أولاً
        .snapshots() // Stream مستمر
        .map((snapshot) => snapshot.docs
            .map((doc) => Symptom.fromMap(doc.data(), doc.id)) // Map → Symptom
            .toList());
  }

  // ============================================================
  // BLOCK 4: مفكرة الطعام (Meals)
  // نفس نمط الأعراض تماماً
  // ============================================================

  // تسجيل وجبة جديدة
  Future<void> logMeal(Meal meal) async {
    if (userId == null) return;
    try {
      await _db
          .collection('users')
          .doc(userId)
          .collection('meals')
          .add(meal.toMap());
      print('✅ تم تسجيل الوجبة بنجاح!');
    } catch (e) {
      print('❌ خطأ في تسجيل الوجبة: $e');
    }
  }

  // Stream مستمر للوجبات
  Stream<List<Meal>> getMealsStream() {
    if (userId == null) return Stream.value([]);
    return _db
        .collection('users')
        .doc(userId)
        .collection('meals')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Meal.fromMap(doc.data(), doc.id))
            .toList());
  }

  // ============================================================
  // BLOCK 5: ملف المستخدم (User Profile)
  //
  // 🔍 SetOptions(merge: true) في createUserProfile:
  //   .set() عادةً يُحذِّف كل البيانات القديمة ويضع الجديدة.
  //   SetOptions(merge: true) → يُحدِّث الحقول الموجودة فقط.
  //   مثال: لو عندك {name: 'أمل', age: 25} وتكتب {name: 'أميرة'}
  //   بدون merge: { name: 'أميرة' } (age محذوف!)
  //   مع merge: { name: 'أميرة', age: 25 } (age محفوظ)
  //
  // 🔍 getUserProfile():
  //   .get() يُرجع DocumentSnapshot
  //   doc.exists → true إذا الـ Document موجود
  //   doc.data()! → نستخدم ! لأنا تحققنا من exists أولاً
  //   doc.id → الـ Document ID
  // ============================================================

  // إنشاء أو تحديث ملف المستخدم (merge لا يحذف الحقول القديمة)
  Future<void> createUserProfile(UserProfile profile) async {
    try {
      await _db.collection('users').doc(profile.uid).set(profile.toMap(), SetOptions(merge: true));
      print('✅ تم إنشاء/تحديث بيانات المستخدم بنجاح!');
    } catch (e) {
      print('❌ خطأ في حفظ بيانات المستخدم: $e');
    }
  }

  // جلب ملف مستخدم واحد من Firestore
  Future<UserProfile?> getUserProfile(String uid) async {
    try {
      final doc = await _db.collection('users').doc(uid).get();
      if (doc.exists) {
        return UserProfile.fromMap(doc.data()!, doc.id);
      }
    } catch (e) {
      print('❌ خطأ في جلب بيانات المستخدم: $e');
    }
    return null; // المستخدم غير موجود أو حدث خطأ
  }

  // ============================================================
  // BLOCK 6: التقييمات (Reviews)
  //
  // 🔍 تصميم مثير للاهتمام: Review تُحفظ في مكانين
  //   تُحفظ داخل Document المنتج أو الوصفة كـ Sub-collection.
  //   هذا يُسهِّل جلبها مع بيانات المنتج في نفس الوقت.
  //
  // 🔍 targetType == 'product' ? 'products' : 'recipes'
  //   Ternary Operator — اختيار بين Collection بناءً على نوع التقييم.
  // ============================================================

  // إضافة تقييم جديد
  Future<void> addReview(Review review) async {
    try {
      // نحدد أولاً: هل التقييم لمنتج أم وصفة؟
      await _db
          .collection(review.targetType == 'product' ? 'products' : 'recipes')
          .doc(review.targetId)
          .collection('reviews')
          .doc(review.id)
          .set(review.toMap());
      print('✅ تم إضافة التقييم بنجاح!');
    } catch (e) {
      print('❌ خطأ في حفظ التقييم: $e');
    }
  }

  // Stream مستمر لتقييمات منتج أو وصفة معينة
  Stream<List<Review>> getReviewsStream(String targetId, String targetType) {
    return _db
        .collection(targetType == 'product' ? 'products' : 'recipes')
        .doc(targetId)
        .collection('reviews')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Review.fromMap(doc.data(), doc.id))
            .toList());
  }

  // ============================================================
  // BLOCK 7: الإشعارات الداخلية (In-App Notifications)
  // ============================================================

  // حفظ إشعار جديد في Firestore (يُستدعى من NotificationService)
  Future<void> saveNotification(AppNotification notification, String uid) async {
    try {
      await _db
          .collection('users')
          .doc(uid)
          .collection('notifications')
          .doc(notification.id)
          .set(notification.toMap());
    } catch (e) {
      print('❌ خطأ في حفظ الإشعار: $e');
    }
  }

  // Stream مستمر لإشعارات المستخدم (يُستخدم في NotificationsScreen)
  Stream<List<AppNotification>> getNotificationsStream() {
    if (userId == null) return Stream.value([]);
    return _db
        .collection('users')
        .doc(userId)
        .collection('notifications')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => AppNotification.fromMap(doc.data(), doc.id))
            .toList());
  }

  // تحديث حالة الإشعار: غير مقروء → مقروء
  // 🔍 .update() يُحدِّث حقلاً واحداً فقط دون المساس بالباقي
  Future<void> markNotificationAsRead(String notificationId) async {
    if (userId == null) return;
    try {
      await _db
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .doc(notificationId)
          .update({'isRead': true}); // تحديث حقل isRead فقط
    } catch (e) {
      print('❌ خطأ في تحديث حالة الإشعار: $e');
    }
  }

  // ============================================================
  // BLOCK 8: المتجر الإلكتروني (E-Commerce)
  // ============================================================

  // --- عناوين التوصيل ---

  // حفظ عنوان توصيل جديد
  Future<void> saveShippingAddress(ShippingAddress address) async {
    if (userId == null) return;
    try {
      await _db
          .collection('users')
          .doc(userId)
          .collection('addresses')
          .doc(address.id)
          .set(address.toMap());
    } catch (e) {
      print('❌ خطأ في حفظ العنوان: $e');
    }
  }

  // Stream مستمر لعناوين التوصيل
  Stream<List<ShippingAddress>> getShippingAddressesStream() {
    if (userId == null) return Stream.value([]);
    return _db
        .collection('users')
        .doc(userId)
        .collection('addresses')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ShippingAddress.fromMap(doc.data(), doc.id))
            .toList());
  }

  // ============================================================
  // --- الطلبات (Orders) ---
  //
  // 🔍 placeOrder يحفظ نسختين:
  //   1. في orders/ (Collection عامة) → يراها المسؤول في لوحة التحكم
  //   2. في users/{id}/orders/ → يراها المستخدم في سجل طلباته
  //
  //   السبب: المسؤول يحتاج لرؤية جميع الطلبات دفعة واحدة.
  //   المستخدم يحتاج لرؤية طلباته فقط.
  // ============================================================

  // تأكيد طلب جديد
  Future<void> placeOrder(AppOrder order) async {
    try {
      // 1. حفظ في مجموعة الطلبات العامة (للمسؤول)
      await _db.collection('orders').doc(order.id).set(order.toMap());
      
      // 2. حفظ في مجلد المستخدم (لو مسجَّل)
      if (userId != null) {
        await _db
            .collection('users')
            .doc(userId)
            .collection('orders')
            .doc(order.id)
            .set(order.toMap());
      }
    } catch (e) {
      print('❌ خطأ في تأكيد الطلب: $e');
    }
  }

  // Stream مستمر لطلبات المستخدم
  Stream<List<AppOrder>> getUserOrdersStream() {
    if (userId == null) return Stream.value([]);
    return _db
        .collection('users')
        .doc(userId)
        .collection('orders')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => AppOrder.fromMap(doc.data(), doc.id))
            .toList());
  }

  // ============================================================
  // --- السلة السحابية (Cloud Cart) ---
  //
  // 🔍 syncCloudCart — استراتيجية بسيطة:
  //   نُحفِّظ كل السلة في Document واحد:
  //   users/{id}/cart/current_cart → { items: [ ... ] }
  //   في كل تغيير نكتب السلة كاملاً من جديد.
  //   (ليس أفضل الحلول لكنه بسيط ويعمل)
  // ============================================================

  // مزامنة السلة مع Firebase (تكتب السلة كاملة في كل مرة)
  Future<void> syncCloudCart(List<Map<String, dynamic>> itemsData) async {
    if (userId == null) return;
    try {
      await _db
          .collection('users')
          .doc(userId)
          .collection('cart')
          .doc('current_cart') // Document ثابت الاسم — يحتوي على كل السلة
          .set({'items': itemsData}); // تحديث كامل للسلة
    } catch (e) {
      print('❌ خطأ في مزامنة السلة: $e');
    }
  }

  // جلب السلة من Firebase
  Future<List<Map<String, dynamic>>> getCloudCart() async {
    if (userId == null) return [];
    try {
      final doc = await _db
          .collection('users')
          .doc(userId)
          .collection('cart')
          .doc('current_cart')
          .get();
      // التحقق من وجود Document ووجود حقل 'items' داخله
      if (doc.exists && doc.data()!.containsKey('items')) {
        return List<Map<String, dynamic>>.from(doc.data()!['items']);
      }
    } catch (e) {
      print('❌ خطأ في جلب السلة السحابية: $e');
    }
    return []; // قائمة فارغة إذا لا سلة أو حدث خطأ
  }

  // ============================================================
  // BLOCK 9: سجلات الصحة اليومية (Health History Logs)
  //
  // 🔍 FieldValue.serverTimestamp():
  //   بدلاً من استخدام وقت الجهاز (قد يكون خاطئاً)،
  //   نطلب من Firebase أن يضع وقت خادمها الموثوق.
  //   هذا يضمن دقة التواريخ حتى لو كان وقت الجهاز خاطئاً.
  // ============================================================

  // تسجيل كمية ماء في سجل الماء اليومي (للرسم البياني الأسبوعي)
  Future<void> logWaterIntake(int amountMl) async {
    if (userId == null) return;
    try {
      await _db
          .collection('users')
          .doc(userId)
          .collection('water_logs')
          .add({
        'amount': amountMl,
        'timestamp': FieldValue.serverTimestamp(), // وقت الخادم (موثوق)
      });
    } catch (e) {
      print('❌ خطأ في تسجيل الماء: $e');
    }
  }

  // تسجيل سعرات في سجل السعرات اليومي (للرسم البياني الأسبوعي)
  Future<void> logCalorieIntake(int amount) async {
    if (userId == null) return;
    try {
      await _db
          .collection('users')
          .doc(userId)
          .collection('calorie_logs')
          .add({
        'amount': amount,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('❌ خطأ في تسجيل السعرات: $e');
    }
  }

  // Stream لسجل الماء (يُستخدم في HealthDashboardScreen)
  Stream<List<Map<String, dynamic>>> getWaterLogsStream() {
    if (userId == null) return Stream.value([]);
    return _db
        .collection('users')
        .doc(userId)
        .collection('water_logs')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
              final data = doc.data();
              data['id'] = doc.id; // إضافة ID للـ Map
              return data;
            }).toList());
  }

  // Stream لسجل السعرات
  Stream<List<Map<String, dynamic>>> getCalorieLogsStream() {
    if (userId == null) return Stream.value([]);
    return _db
        .collection('users')
        .doc(userId)
        .collection('calorie_logs')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
              final data = doc.data();
              data['id'] = doc.id;
              return data;
            }).toList());
  }
}