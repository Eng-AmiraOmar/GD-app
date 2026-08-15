import 'package:cloud_firestore/cloud_firestore.dart';

class Review {
  final String id;
  final String userId;
  final String userName;
  final String? userImage;
  final double rating;
  final String comment;
  final DateTime timestamp;
  final String targetId; // Product ID or Recipe ID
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
