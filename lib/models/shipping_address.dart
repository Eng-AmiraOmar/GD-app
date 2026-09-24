// ============================================================
// الملف: models/shipping_address.dart
// الوظيفة: تعريف هيكل بيانات عنوان الشحن للمستخدم
// المكانة: Model Layer
//
// 🔗 من يستخدم هذا الملف؟
//   - AppOrder → كل طلب يحتوي على ShippingAddress اختيارية
//   - FirebaseService → يحفظ ويجلب العناوين
//   - CheckoutScreen → يعرض ويُضيف العناوين
// ============================================================

class ShippingAddress {
  final String id;

  // المدينة (مثال: طرابلس، بنغازي)
  final String city;

  // الشارع والعنوان التفصيلي
  final String street;

  // رقم الهاتف للتواصل مع المستخدم عند التوصيل
  final String phone;

  // هل هذا العنوان الافتراضي للمستخدم؟ يمكن أن يملك عناوين متعددة
  final bool isDefault;

  ShippingAddress({
    required this.id,
    required this.city,
    required this.street,
    required this.phone,
    this.isDefault = false, // الافتراضي: ليس العنوان الرئيسي
  });

  // ============================================================
  // toMap() — لحفظ العنوان في Firestore
  // ============================================================
  Map<String, dynamic> toMap() {
    return {
      'city': city,
      'street': street,
      'phone': phone,
      'isDefault': isDefault,
    };
  }

  // ============================================================
  // factory fromMap() — استرجاع من Firestore
  // ============================================================
  factory ShippingAddress.fromMap(Map<String, dynamic> map, String documentId) {
    return ShippingAddress(
      id: documentId,
      city: map['city'] ?? '',
      street: map['street'] ?? '',
      phone: map['phone'] ?? '',
      isDefault: map['isDefault'] ?? false,
    );
  }
}
