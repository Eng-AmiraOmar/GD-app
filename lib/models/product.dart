class Product {
  final String id;
  final String name; // اسم المنتج (مثال: مكرونة ذرة)
  final String description; // وصف أو مكونات (مثال: خالية من الجلوتين واللاكتوز)
  final double price; // السعر
  final String imageUrl; // صورة المنتج
  final String storeName; // اسم المتجر (مثال: غدائك دوائك)
  final String category; // التصنيف (مثال: خالي من الجلوتين)

  Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.imageUrl,
    required this.storeName,
    required this.category,
  });

  // دالة لتحويل البيانات من فايربيس إلى التطبيق
  factory Product.fromMap(Map<String, dynamic> map, String documentId) {
    return Product(
      id: documentId,
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      price: (map['price'] ?? 0.0).toDouble(),
      imageUrl: map['imageUrl'] ?? '',
      storeName: map['storeName'] ?? '',
      category: map['category'] ?? '',
    );
  }

  // دالة لتحويل بيانات التطبيق لفايربيس (لما نبو نرفعوا بضاعة جديدة)
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'description': description,
      'price': price,
      'imageUrl': imageUrl,
      'storeName': storeName,
      'category': category,
    };
  }
}