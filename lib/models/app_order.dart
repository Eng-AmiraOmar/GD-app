// ============================================================
// الملف: models/app_order.dart
// الوظيفة: تعريف هيكل بيانات طلب شراء من المتجر
// المكانة: Model Layer
//
// 🔗 من يستخدم هذا الملف؟
//   - FirebaseService → يحفظ ويجلب Orders
//   - CheckoutScreen → يُنشئ Order جديد
//   - MyOrdersScreen → يعرض قائمة Orders
// ============================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'shipping_address.dart'; // نستورد ShippingAddress لأن Order يحتوي عليه

class AppOrder {
  final String id;

  // معرّف المستخدم الذي أجرى الطلب
  final String userId;

  // ============================================================
  // 🔍 لماذا items هي List<Map<String, dynamic>> وليس List<Product>؟
  //   لأنه لا يكفي حفظ المنتج فقط — نحتاج الكمية أيضاً.
  //   كل عنصر في القائمة يحتوي على:
  //   {
  //     'product': { ... بيانات المنتج ... },
  //     'productId': 'abc123',
  //     'quantity': 3
  //   }
  //   هذا يُحفظ مباشرة في Firestore بدون تعقيد إضافي.
  // ============================================================
  final List<Map<String, dynamic>> items;

  // المبلغ الإجمالي للطلب بعد حساب جميع المنتجات والكميات
  final double totalAmount;

  // عنوان التوصيل — اختياري (قد يكون الاستلام شخصياً)
  final ShippingAddress? shippingAddress;

  // طريقة الدفع (مثال: 'كاش', 'بطاقة')
  final String paymentMethod;

  // ============================================================
  // حالة الطلب — تتغير مع مرور الوقت:
  // 'pending' → 'processing' → 'shipped' → 'delivered'
  // أو: 'cancelled'
  //
  // 🔍 لماذا String وليس enum؟
  //   لسهولة التخزين في Firestore والتحقق منه في لوحة التحكم.
  // ============================================================
  final String status;

  // وقت إنشاء الطلب
  final DateTime timestamp;

  AppOrder({
    required this.id,
    required this.userId,
    required this.items,
    required this.totalAmount,
    this.shippingAddress,
    required this.paymentMethod,
    this.status = 'pending', // الحالة الافتراضية عند الإنشاء
    required this.timestamp,
  });

  // ============================================================
  // toMap() — لحفظ الطلب في Firestore
  //
  // 🔍 shippingAddress?.toMap()
  //   علامة ? تعني: "استدعِ toMap() فقط إذا لم تكن null".
  //   إذا كانت null، تُرجع null مباشرة.
  //   هذا يُسمى Null-safe method call.
  // ============================================================
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'items': items,
      'totalAmount': totalAmount,
      'shippingAddress': shippingAddress?.toMap(), // null-safe
      'paymentMethod': paymentMethod,
      'status': status,
      'timestamp': timestamp,
    };
  }

  // ============================================================
  // factory fromMap() — استرجاع من Firestore
  //
  // ⚠️ ملاحظة مهمة: لاحظي هذا الخطأ في الكود:
  //   map['payme@ntMethod'] → يوجد @ خطأ في اسم المفتاح!
  //   هذا bug حقيقي في المشروع — قد لا تُسترجع طريقة الدفع بشكل صحيح.
  //   يجب تصحيحه إلى: map['paymentMethod']
  // ============================================================
  factory AppOrder.fromMap(Map<String, dynamic> map, String documentId) {
    return AppOrder(
      id: documentId,
      userId: map['userId'] ?? '',
      // تحويل List<dynamic> إلى List<Map<String, dynamic>>
      items: List<Map<String, dynamic>>.from(map['items'] ?? []),
      totalAmount: (map['totalAmount'] ?? 0.0).toDouble(),
      // إنشاء ShippingAddress من Map إذا كانت موجودة
      shippingAddress: map['shippingAddress'] != null 
          ? ShippingAddress.fromMap(map['shippingAddress'], '') 
          : null,
      // ⚠️ هذا يحتوي على خطأ إملائي: 'payme@ntMethod' بدلاً من 'paymentMethod'
      paymentMethod: map['payme@ntMethod'] ?? 'كاش',
      status: map['status'] ?? 'pending',
      // تحويل timestamp من أنواع مختلفة
      timestamp: map['timestamp'] != null 
          ? (map['timestamp'] is Timestamp 
              ? (map['timestamp'] as Timestamp).toDate() 
              : (map['timestamp'] is DateTime 
                  ? map['timestamp'] 
                  : DateTime.tryParse(map['timestamp'].toString()) ?? DateTime.now()))
          : DateTime.now(),
    );
  }
}
