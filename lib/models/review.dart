// ============================================================
// الملف: models/review.dart
// الوظيفة: تعريف هيكل بيانات تقييم أو مراجعة لمنتج أو وصفة
// المكانة: Model Layer
//
// 🎯 ما هي Review؟
//   نظام التقييمات (1-5 نجوم + تعليق نصي) مثل Amazon أو Google Play.
//   المستخدم يُقيِّم المنتجات والوصفات.
//
// 🔗 من يستخدم هذا الملف؟
//   - FirebaseService → يحفظ ويجلب Reviews
//   - ReviewsSection (Widget) → يعرض Reviews ويُضيف جديدة
//   - ProductDetailsScreen → يحتوي على ReviewsSection
// ============================================================

import 'package:cloud_firestore/cloud_firestore.dart';

class Review {
  final String id;

  // معرّف المستخدم الذي كتب التقييم (من Firebase Auth)
  final String userId;

  // اسم المستخدم للعرض
  final String userName;

  // رابط صورة المستخدم — اختيارية
  final String? userImage;

  // التقييم من 1.0 إلى 5.0 (double لأن Dart يتعامل مع Stars كـ double)
  final double rating;

  // التعليق النصي
  final String comment;

  final DateTime timestamp;

  // ============================================================
  // 🔍 لماذا targetId و targetType؟
  //   نفس كلاس Review يُستخدم لتقييم كلٍّ من:
  //   - المنتجات (products)
  //   - الوصفات (recipes)
  //
  //   بدلاً من إنشاء كلاسين منفصلين، نستخدم:
  //   targetId → ID المنتج أو الوصفة
  //   targetType → 'product' أو 'recipe'
  //
  //   ويُستخدمان في FirebaseService لتحديد أين تُحفظ Review:
  //   collection(targetType == 'product' ? 'products' : 'recipes')
  // ============================================================
  final String targetId;
  final String targetType; // 'product' or 'recipe'

  Review({
    required this.id,
    required this.userId,
    required this.userName,
    this.userImage,
    required this.rating,
    required this.comment,
    required this.timestamp,
    required this.targetId,
    required this.targetType,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'userName': userName,
      'userImage': userImage,
      'rating': rating,
      'comment': comment,
      'timestamp': timestamp,
      'targetId': targetId,
      'targetType': targetType,
    };
  }

  factory Review.fromMap(Map<String, dynamic> map, String documentId) {
    return Review(
      id: documentId,
      userId: map['userId'] ?? '',
      userName: map['userName'] ?? 'مستخدم مجهول',
      userImage: map['userImage'],
      rating: (map['rating'] ?? 0.0).toDouble(),
      comment: map['comment'] ?? '',
      timestamp: map['timestamp'] != null
          ? (map['timestamp'] as Timestamp).toDate()
          : DateTime.now(),
      targetId: map['targetId'] ?? '',
      targetType: map['targetType'] ?? 'product',
    );
  }
}
