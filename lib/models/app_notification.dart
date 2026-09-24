// ============================================================
// الملف: models/app_notification.dart
// الوظيفة: تعريف هيكل بيانات إشعار داخلي للتطبيق
// المكانة: Model Layer
//
// 🎯 الفرق بين أنواع الإشعارات في المشروع:
//   1. AppNotification (هذا الملف): إشعار داخلي يُحفظ في Firestore
//      ويظهر في شاشة NotificationsScreen
//   2. Local Notifications (NotificationService): إشعارات تظهر
//      في شريط الإشعارات بالجهاز (خارج التطبيق)
//   3. Firebase Messaging: إشعارات Push من الخادم (للمشرف)
// ============================================================

import 'package:cloud_firestore/cloud_firestore.dart';

class AppNotification {
  final String id;

  // عنوان الإشعار (مثال: "💧 اشرب ماء الآن!")
  final String title;

  // نص الإشعار التفصيلي
  final String body;

  // وقت إنشاء الإشعار
  final DateTime timestamp;

  // هل قرأ المستخدم هذا الإشعار؟ — قيمة افتراضية false
  final bool isRead;

  // نوع الإشعار — اختياري:
  // 'system' → إشعار عام من النظام
  // 'achievement' → مكافأة (اكتملت السعرات، وصلت الهدف)
  // 'reminder' → تذكير (دواء، ماء)
  final String? type;

  // رابط اختياري للانتقال إليه عند الضغط على الإشعار
  final String? linkUrl;

  AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.timestamp,
    this.isRead = false,  // غير مقروء بالافتراضي
    this.type,
    this.linkUrl,
  });

  // ============================================================
  // toMap() — لحفظ الإشعار في Firestore
  // ============================================================
  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'body': body,
      'timestamp': timestamp,
      'isRead': isRead,
      'type': type ?? 'system', // إذا null، نحفظ 'system' كافتراضي
      'linkUrl': linkUrl,
    };
  }

  // ============================================================
  // factory fromMap() — استرجاع من Firestore
  //
  // 🔍 لاحظي:
  //   (map['timestamp'] as Timestamp).toDate()
  //   Firestore دائماً تحفظ التواريخ كـ Timestamp.
  //   يجب تحويله لـ DateTime بـ .toDate()
  // ============================================================
  factory AppNotification.fromMap(Map<String, dynamic> map, String documentId) {
    return AppNotification(
      id: documentId,
      title: map['title'] ?? '',
      body: map['body'] ?? '',
      timestamp: map['timestamp'] != null
          ? (map['timestamp'] as Timestamp).toDate()
          : DateTime.now(),
      isRead: map['isRead'] ?? false,
      type: map['type'],
      linkUrl: map['linkUrl'],
    );
  }
}
