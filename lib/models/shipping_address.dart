class ShippingAddress {
  final String id;
  final String city;
  final String street;
  final String phone;
  final bool isDefault;

  ShippingAddress({
    required this.id,
    required this.city,
    required this.street,
    required this.phone,
    this.isDefault = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'city': city,
      'street': street,
      'phone': phone,
      'isDefault': isDefault,
    };
  }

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
