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
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? get userId => _auth.currentUser?.uid;

  // 1. المفضلة
  Future<void> addToFavorites(Recipe recipe) async {
    if (userId == null) return;
    try {
      await _db
          .collection('users')
          .doc(userId)
          .collection('favorites')
          .doc(recipe.id)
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

  Future<void> removeFromFavorites(String recipeId) async {
    if (userId == null) return;
    try {
      await _db
          .collection('users')
          .doc(userId)
          .collection('favorites')
          .doc(recipeId)
          .delete();
      print('🗑️ تم حذف الوصفة من المفضلة.');
    } catch (e) {
      print('❌ خطأ في الحذف: $e');
    }
  }

  Future<bool> isFavorite(String recipeId) async {
    if (userId == null) return false;
    try {
      final doc = await _db
          .collection('users')
          .doc(userId)
          .collection('favorites')
          .doc(recipeId)
          .get();
      return doc.exists;
    } catch (e) {
      return false;
    }
  }

  // 2. سجل الأعراض
  Future<void> logSymptom(Symptom symptom) async {
    if (userId == null) return;
    try {
      await _db
          .collection('users')
          .doc(userId)
          .collection('symptoms')
          .add(symptom.toMap());
      print('✅ تم تسجيل العرض بنجاح!');
    } catch (e) {
      print('❌ خطأ في تسجيل العرض: $e');
    }
  }

  Stream<List<Symptom>> getSymptomsStream() {
    if (userId == null) return Stream.value([]);
    return _db
        .collection('users')
        .doc(userId)
        .collection('symptoms')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Symptom.fromMap(doc.data(), doc.id))
            .toList());
  }

  // 3. مفكرة الطعام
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

  // 4. ملف المستخدم (User Profile)
  Future<void> createUserProfile(UserProfile profile) async {
    try {
      await _db.collection('users').doc(profile.uid).set(profile.toMap(), SetOptions(merge: true));
      print('✅ تم إنشاء/تحديث بيانات المستخدم بنجاح!');
    } catch (e) {
      print('❌ خطأ في حفظ بيانات المستخدم: $e');
    }
  }

  Future<UserProfile?> getUserProfile(String uid) async {
    try {
      final doc = await _db.collection('users').doc(uid).get();
      if (doc.exists) {
        return UserProfile.fromMap(doc.data()!, doc.id);
      }
    } catch (e) {
      print('❌ خطأ في جلب بيانات المستخدم: $e');
    }
    return null;
  }

  // 5. التقييمات والمراجعات (Reviews)
  Future<void> addReview(Review review) async {
    try {
      // حفظ التقييم في مجموعة فرعية داخل المنتج أو الوصفة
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

  // 6. الإشعارات (Notifications)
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

  Future<void> markNotificationAsRead(String notificationId) async {
    if (userId == null) return;
    try {
      await _db
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .doc(notificationId)
          .update({'isRead': true});
    } catch (e) {
      print('❌ خطأ في تحديث حالة الإشعار: $e');
    }
  }

  // ==========================================
  // 🛒 المتجر الإلكتروني (E-Commerce)
  // ==========================================

  // 1. عناوين التوصيل (Shipping Addresses)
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

  // 2. الطلبات (Orders)
  Future<void> placeOrder(AppOrder order) async {
    try {
      // 1. حفظ نسخة في مجلد الطلبات العام للإدارة (دائماً)
      await _db.collection('orders').doc(order.id).set(order.toMap());
      
      // 2. حفظ الطلب في مجلد المستخدم (فقط إذا كان مسجلاً)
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

  // 3. السلة السحابية (Cloud Cart)
  Future<void> syncCloudCart(List<Map<String, dynamic>> itemsData) async {
    if (userId == null) return;
    try {
      await _db
          .collection('users')
          .doc(userId)
          .collection('cart')
          .doc('current_cart')
          .set({'items': itemsData});
    } catch (e) {
      print('❌ خطأ في مزامنة السلة: $e');
    }
  }

  Future<List<Map<String, dynamic>>> getCloudCart() async {
    if (userId == null) return [];
    try {
      final doc = await _db
          .collection('users')
          .doc(userId)
          .collection('cart')
          .doc('current_cart')
          .get();
      if (doc.exists && doc.data()!.containsKey('items')) {
        return List<Map<String, dynamic>>.from(doc.data()!['items']);
      }
    } catch (e) {
      print('❌ خطأ في جلب السلة السحابية: $e');
    }
    return [];
  }

  // ==========================================
  // 🩺 السجلات الصحية اليومية (Health History Logs)
  // ==========================================

  Future<void> logWaterIntake(int amountMl) async {
    if (userId == null) return;
    try {
      await _db
          .collection('users')
          .doc(userId)
          .collection('water_logs')
          .add({
        'amount': amountMl,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('❌ خطأ في تسجيل الماء: $e');
    }
  }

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
              data['id'] = doc.id;
              return data;
            }).toList());
  }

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