// ============================================================
// الملف: models/user_profile.dart
// الوظيفة: تعريف هيكل بيانات الملف الشخصي للمستخدم
// المكانة: Model Layer — يمثل بيانات المستخدم المحفوظة في Firestore
//
// 🎯 ما الفرق بين UserProfile وFirebase Auth User؟
//   - Firebase Auth User: يحتوي على email + uid فقط (بيانات المصادقة)
//   - UserProfile: يحتوي على بيانات إضافية نحفظها بأنفسنا في Firestore
//     مثل: رقم الهاتف، تاريخ الإنشاء، صورة الملف الشخصي
//
// 🔗 من يستخدم هذا الملف؟
//   - firebase_service.dart → يُنشئ UserProfile عند إنشاء حساب
//   - profile_screen.dart → يعرض معلومات المستخدم
// ============================================================

// استيراد Firestore لاستخدام نوع Timestamp (وقت Firebase)
import 'package:cloud_firestore/cloud_firestore.dart';

class UserProfile {
  // معرّف المستخدم الفريد — هو نفسه uid في Firebase Auth
  // هذا الـ uid يربط بين Authentication وFirestore
  final String uid;

  // الاسم الكامل للمستخدم
  final String name;

  // البريد الإلكتروني
  final String email;

  // رقم الهاتف — علامة الاستفهام تعني: قد يكون null (اختياري)
  // 🔍 ما معنى String?؟
  //   في Dart، الـ ? تعني أن المتغير يمكن أن يكون null (غير موجود).
  //   هذا يُسمى Nullable Type. إذا كان String بدون ? فلا يمكنه أن يكون null.
  final String? phone;

  // رابط صورة الملف الشخصي (من Firebase Storage) — اختيارية
  final String? photoUrl;

  // تاريخ إنشاء الحساب — يُستخدم لعرض "عضو منذ..."
  final DateTime createdAt;

  // ============================================================
  // Constructor مع معاملات مطلوبة واختيارية
  //
  // 🔍 لماذا phone و photoUrl بدون required؟
  //   لأنهما اختياريان — المستخدم قد يُنشئ حساباً بدون صورة أو هاتف.
  //   قيمتهما الافتراضية هي null.
  // ============================================================
  UserProfile({
    required this.uid,
    required this.name,
    required this.email,
    this.phone,       // اختياري — قيمته الافتراضية null
    this.photoUrl,    // اختياري — قيمته الافتراضية null
    required this.createdAt,
  });

  // ============================================================
  // BLOCK 1: toMap() — تحويل UserProfile إلى Map لـ Firestore
  // ============================================================
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'phone': phone,        // إذا كان null، يُحفظ null في Firestore
      'photoUrl': photoUrl,  // إذا كان null، يُحفظ null في Firestore
      'createdAt': createdAt,
    };
  }

  // ============================================================
  // BLOCK 2: factory UserProfile.fromMap() — تحويل Firestore → UserProfile
  //
  // 🔍 لاحظي هذا السطر المهم:
  //   createdAt: map['createdAt'] != null
  //       ? (map['createdAt'] as Timestamp).toDate()
  //       : DateTime.now(),
  //
  //   هنا مشكلة خاصة بـ Firestore:
  //   Firebase تحفظ التواريخ كـ Timestamp (نوع خاص بها)
  //   وليس كـ DateTime (نوع Dart).
  //   لذلك نحتاج تحويل: (Timestamp).toDate() → DateTime
  //
  // 🔍 ما هو Timestamp؟
  //   نوع بيانات خاص بـ Firestore يمثل لحظة زمنية دقيقة.
  //   يحتوي على seconds و nanoseconds منذ 1 يناير 1970.
  //   .toDate() يُحوّله لـ DateTime قابل للاستخدام في Dart.
  //
  // 🔍 ما معنى as Timestamp؟
  //   Type Casting — نُخبر Dart أن هذا الكائن هو Timestamp.
  //   بدونها، Dart لا تعرف نوع map['createdAt'].
  // ============================================================
  factory UserProfile.fromMap(Map<String, dynamic> map, String documentId) {
    return UserProfile(
      uid: documentId,
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      phone: map['phone'],       // يمكن أن يكون null
      photoUrl: map['photoUrl'], // يمكن أن يكون null
      createdAt: map['createdAt'] != null
          ? (map['createdAt'] as Timestamp).toDate() // تحويل Timestamp → DateTime
          : DateTime.now(),                           // قيمة افتراضية إذا لم يكن موجوداً
    );
  }
}
