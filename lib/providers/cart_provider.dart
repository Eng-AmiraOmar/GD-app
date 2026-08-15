import 'package:flutter/material.dart';
import '../models/product.dart';
import '../services/firebase_service.dart';

// 1. هيكل عنصر السلة (المنتج + الكمية)
class CartItem {
  final Product product;
  int quantity;

  CartItem({required this.product, this.quantity = 1});

  Map<String, dynamic> toMap() {
    return {
      'product': product.toMap(),
      'productId': product.id,
      'quantity': quantity,
    };
  }

  factory CartItem.fromMap(Map<String, dynamic> map) {
    return CartItem(
      product: Product.fromMap(map['product'], map['productId']),
      quantity: map['quantity'] ?? 1,
    );
  }
}

class CartProvider with ChangeNotifier {
  Map<String, CartItem> _items = {};
  final FirebaseService _firebaseService = FirebaseService();

  CartProvider() {
    _loadCloudCart();
  }

  // جلب السلة من السحابة عند البداية
  Future<void> _loadCloudCart() async {
    final cloudItems = await _firebaseService.getCloudCart();
    if (cloudItems.isNotEmpty) {
      _items.clear();
      for (var item in cloudItems) {
        final cartItem = CartItem.fromMap(item);
        _items[cartItem.product.id] = cartItem;
      }
      notifyListeners();
    }
  }

  // تحديث السحابة
  void _syncWithCloud() {
    final itemsList = _items.values.map((item) => item.toMap()).toList();
    _firebaseService.syncCloudCart(itemsList);
  }

  // جلب العناصر
  Map<String, CartItem> get items => _items;

  // جلب عدد المنتجات (لعرضها فوق الأيقونة)
  int get itemCount => _items.length;

  // حساب الإجمالي
  double get totalAmount {
    double total = 0.0;
    _items.forEach((key, cartItem) {
      total += cartItem.product.price * cartItem.quantity;
    });
    return total;
  }

  // دالة إضافة منتج للسلة
  void addItem(Product product, param1, [double? price]) {
    if (_items.containsKey(product.id)) {
      // لو المنتج موجود مسبقاً، نزيدوا الكمية فقط
      _items[product.id]!.quantity += 1;
    } else {
      // لو مش موجود، نضيفوه كمنتج جديد بـ كمية 1
      _items[product.id] = CartItem(product: product);
    }
    _syncWithCloud();
    notifyListeners(); // 🌟 هذا السطر السحري هو اللي يبلغ التطبيق كله بالتحديث الفوري!
  }

  // دالة إنقاص الكمية
  void removeSingleItem(String productId) {
    if (!_items.containsKey(productId)) return;
    
    if (_items[productId]!.quantity > 1) {
      _items[productId]!.quantity -= 1;
    } else {
      _items.remove(productId);
    }
    _syncWithCloud();
    notifyListeners();
  }

  void removeItem(String productId) {
    _items.remove(productId);
    _syncWithCloud();
    notifyListeners();
  }

  // دالة تفريغ السلة (بعد الدفع)
  void clear() {
    _items.clear();
    _syncWithCloud();
    notifyListeners();
  }
}
