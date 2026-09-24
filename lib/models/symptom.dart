// ============================================================
// الملف: models/symptom.dart
// الوظيفة: تعريف هيكل بيانات عَرَض صحي مسجَّل من المستخدم
// المكانة: Model Layer
//
// 🎯 لماذا نسجل الأعراض؟
//   الهدف الرئيسي من التطبيق هو مساعدة مرضى الحساسية على تتبع
//   أعراضهم بمرور الوقت لمعرفة المحفزات (Triggers) وتحسين جودة حياتهم.
//   يمكن تصدير هذه الأعراض كـ PDF وعرضها على الطبيب.
//
// 🔗 من يستخدم هذا الملف؟
//   - SymptomProvider → يحتفظ بقائمة Symptoms
//   - SymptomsScreen → يعرض ويُضيف Symptoms
//   - FirebaseService → يحفظ Symptom في Firestore
//   - PdfService → يستخدمها لإنشاء التقرير الصحي
// ============================================================

import 'package:cloud_firestore/cloud_firestore.dart';

class Symptom {
  final String id;

  // ملاحظة نصية يكتبها المستخدم (مثال: "ألم شديد بعد أكل القمح")
  final String note;

  // شدة الأعراض: 'بسيطة' أو 'متوسطة' أو 'شديدة'
  // 🔍 لماذا String وليس enum؟
  //   استخدام enum سيكون أفضل برمجياً، لكن String أبسط للتعامل مع Firebase
  final String severity;

  // 🔍 لماذا symptoms هنا List<String> وليس symptom واحد؟
  //   المستخدم يختار من قائمة متعددة مثل:
  //   ['انتفاخ', 'ألم بطن', 'غثيان']
  //   قد يكون لديه أكثر من عَرَض في نفس الوقت
  final List<String> symptoms;

  // وقت التسجيل
  final DateTime timestamp;

  Symptom({
    required this.id,
    required this.note,
    required this.severity,
    required this.symptoms,
    required this.timestamp,
  });

  // ============================================================
  // BLOCK 1: toMap() — تحويل للحفظ
  // ============================================================
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'note': note,
      'severity': severity,
      'symptoms': symptoms, // List<String> يُحفظ كـ Array في Firestore
      'timestamp': timestamp,
    };
  }

  // ============================================================
  // BLOCK 2: factory Symptom.fromMap()
  //
  // 🔍 List<String>.from(map['symptoms'] ?? [])
  //   map['symptoms'] يأتي من Firestore كـ List<dynamic>
  //   List<String>.from() يُحوِّله لـ List<String>
  //   ?? [] → إذا كان null، أرجع قائمة فارغة
  // ============================================================
  factory Symptom.fromMap(Map<String, dynamic> map, String id) {
    return Symptom(
      id: id,
      note: map['note'] ?? '',
      severity: map['severity'] ?? 'بسيطة',
      // تحويل آمن من List<dynamic> إلى List<String>
      symptoms: List<String>.from(map['symptoms'] ?? []),
      // نفس منطق تحويل timestamp في meal.dart
      timestamp: map['timestamp'] is Timestamp 
          ? (map['timestamp'] as Timestamp).toDate() 
          : (map['timestamp'] is DateTime 
              ? map['timestamp'] 
              : DateTime.parse(map['timestamp'].toString())),
    );
  }
}
