import 'package:cloud_firestore/cloud_firestore.dart';

class Symptom {
  final String id;
  final String note;
  final String severity; // بسيطة، متوسطة، شديدة
  final List<String> symptoms; // قائمة بالأعراض (انتفاخ، ألم، الخ)
  final DateTime timestamp;

  Symptom({
    required this.id,
    required this.note,
    required this.severity,
    required this.symptoms,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'note': note,
      'severity': severity,
      'symptoms': symptoms,
      'timestamp': timestamp,
    };
  }

  factory Symptom.fromMap(Map<String, dynamic> map, String id) {
    return Symptom(
      id: id,
      note: map['note'] ?? '',
      severity: map['severity'] ?? 'بسيطة',
      symptoms: List<String>.from(map['symptoms'] ?? []),
      timestamp: map['timestamp'] is Timestamp 
          ? (map['timestamp'] as Timestamp).toDate() 
          : (map['timestamp'] is DateTime ? map['timestamp'] : DateTime.parse(map['timestamp'].toString())),
    );
  }
}
