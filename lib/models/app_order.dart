import 'package:cloud_firestore/cloud_firestore.dart';
import 'shipping_address.dart';

class AppOrder {
  final String id;
  final String userId;
  final List<Map<String, dynamic>> items; // Stores product info and quantity
  final double totalAmount;
  final ShippingAddress? shippingAddress;
  final String paymentMethod;
  final String status; // 'pending', 'processing', 'shipped', 'delivered', 'cancelled'
  final DateTime timestamp;

  AppOrder({
    required this.id,
    required this.userId,
    required this.items,
    required this.totalAmount,
    this.shippingAddress,
    required this.paymentMethod,
    this.status = 'pending',
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'items': items,
      'totalAmount': totalAmount,
      'shippingAddress': shippingAddress?.toMap(),
      'paymentMethod': paymentMethod,
      'status': status,
      'timestamp': timestamp,
    };
  }

  factory AppOrder.fromMap(Map<String, dynamic> map, String documentId) {
    return AppOrder(
      id: documentId,
      userId: map['userId'] ?? '',
      items: List<Map<String, dynamic>>.from(map['items'] ?? []),
      totalAmount: (map['totalAmount'] ?? 0.0).toDouble(),
      shippingAddress: map['shippingAddress'] != null 
          ? ShippingAddress.fromMap(map['shippingAddress'], '') 
          : null,
      paymentMethod: map['payme@ntMethod'] ?? 'كاش',
      status: map['status'] ?? 'pending',
      timestamp: map['timestamp'] != null 
          ? (map['timestamp'] is Timestamp 
              ? (map['timestamp'] as Timestamp).toDate() 
              : (map['timestamp'] is DateTime ? map['timestamp'] : DateTime.tryParse(map['timestamp'].toString()) ?? DateTime.now()))
          : DateTime.now(),
    );
  }
}
