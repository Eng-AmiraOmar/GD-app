import 'package:cloud_firestore/cloud_firestore.dart';

class Meal {
  final String id;
  final String name; // اسم الوجبة (فطور، غداء، الخ)
  final String description; // وصف الأكل (مثلاً: بيتزا، سلطة)
  final String? imageUrl; // رابط الصورة لو وجد
  final String mood; // الشعور بعد الأكل (سعيد، تعب، الخ)
  final DateTime timestamp;

  Meal({
    required this.id,
    required this.name,
    required this.description,
    this.imageUrl,
    required this.mood,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'imageUrl': imageUrl,
      'mood': mood,
      'timestamp': timestamp,
    };
  }

  factory Meal.fromMap(Map<String, dynamic> map, String id) {
    return Meal(
      id: id,
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      imageUrl: map['imageUrl'],
      mood: map['mood'] ?? 'neutral',
      timestamp: map['timestamp'] is Timestamp 
          ? (map['timestamp'] as Timestamp).toDate() 
          : (map['timestamp'] is DateTime ? map['timestamp'] : DateTime.parse(map['timestamp'].toString())),
    );
  }
}
