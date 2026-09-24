// ============================================================
// الملف: models/meal.dart
// الوظيفة: تعريف هيكل بيانات وجبة واحدة في مفكرة الطعام
// المكانة: Model Layer
//
// 🎯 لماذا نحتاج Model منفصل للوجبة؟
//   الوجبة تختلف عن الوصفة:
//   - الوصفة (Recipe): محتوى ثابت من API/Firebase يراه الجميع
//   - الوجبة (Meal): سجل شخصي — ما أكله هذا المستخدم تحديداً اليوم
//
// 🔗 من يستخدم هذا الملف؟
//   - MealProvider → يحتفظ بقائمة Meals للمستخدم
//   - FoodDiaryScreen → يعرض ويُضيف Meals
//   - FirebaseService → يحفظ Meal في Firestore
// ============================================================

import 'package:cloud_firestore/cloud_firestore.dart';

class Meal {
  final String id;

  // نوع الوجبة: فطور، غداء، عشاء، وجبة خفيفة
  final String name;

  // ما أكله المستخدم فعلياً (مثلاً: "بيتزا ذرة مع سلطة")
  final String description;

  // رابط صورة اختيارية للوجبة — علامة ? تعني nullable
  final String? imageUrl;

  // شعور المستخدم بعد الأكل (مثل: "جيد 😊", "تعب 😔", "غثيان 🤢")
  // هذه الميزة تساعد في ربط الأعراض بنوع الطعام
  final String mood;

  // وقت وتاريخ تسجيل الوجبة
  final DateTime timestamp;

  Meal({
    required this.id,
    required this.name,
    required this.description,
    this.imageUrl,
    required this.mood,
    required this.timestamp,
  });

  // ============================================================
  // BLOCK 1: toMap() — تحويل للحفظ في Firestore أو Hive
  // ============================================================
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'imageUrl': imageUrl,
      'mood': mood,
      'timestamp': timestamp, // يُحوَّل تلقائياً عند الحفظ في Firestore
    };
  }

  // ============================================================
  // BLOCK 2: factory Meal.fromMap() — استرجاع من Firestore أو Hive
  //
  // 🔍 لماذا هذا الشرط المعقد لـ timestamp؟
  //   map['timestamp'] is Timestamp
  //       ? (map['timestamp'] as Timestamp).toDate()   ← من Firestore
  //       : (map['timestamp'] is DateTime
  //           ? map['timestamp']                        ← من Hive (محفوظ كـ DateTime)
  //           : DateTime.parse(map['timestamp'].toString()) ← من Hive (محفوظ كـ String)
  //
  //   السبب: البيانات تأتي من مصدرين مختلفين:
  //   1. من Firestore: timestamp يكون Timestamp Object
  //   2. من Hive: timestamp قد يكون DateTime أو String (حسب طريقة الحفظ)
  //   لذلك نتعامل مع الثلاث حالات.
  // ============================================================
  factory Meal.fromMap(Map<String, dynamic> map, String id) {
    return Meal(
      id: id,
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      imageUrl: map['imageUrl'],
      mood: map['mood'] ?? 'neutral',
      // معالجة timestamp من مصادر مختلفة بشكل آمن
      timestamp: map['timestamp'] is Timestamp 
          ? (map['timestamp'] as Timestamp).toDate()   // من Firestore
          : (map['timestamp'] is DateTime 
              ? map['timestamp']                        // من Hive كـ DateTime
              : DateTime.parse(map['timestamp'].toString())), // من Hive كـ String
    );
  }
}
