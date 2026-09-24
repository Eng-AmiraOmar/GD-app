// ============================================================
// الملف: providers/cart_provider.dart
// الوظيفة: إدارة عربة التسوق (السلة) في المتجر الإلكتروني
// المكانة: State Management Layer
//
// 🎯 ما الذي يديره CartProvider؟
//   - قائمة المنتجات في السلة مع كمياتها
//   - إضافة وإزالة المنتجات
//   - حساب المبلغ الإجمالي
//   - مزامنة السلة مع Firebase (لو المستخدم غيّر جهازه)
//
// 🔗 من يستمع لـ CartProvider؟
//   - HomeScreen → عدد المنتجات في السلة (الشارة)
//   - CartScreen → قائمة المنتجات والإجمالي
//   - ProductDetailsScreen → زر "أضف للسلة"
// ============================================================

import 'package:flutter/material.dart';
import '../models/product.dart';
import '../services/firebase_service.dart';

// ============================================================
// BLOCK 1: class CartItem — هيكل عنصر واحد في السلة
//
// 🔍 لماذا CartItem وليس Product مباشرة؟
//   Product يحتوي على معلومات المنتج فقط (اسم، سعر، صورة).
//   CartItem يُضيف إليه الكمية (quantity).
//   نفس المنتج قد يكون بكميات مختلفة في السلة.
// ============================================================
class CartItem {
  // المنتج نفسه (بياناته)
  final Product product;

  // الكمية — ليست final لأنها تتغير (زيادة/إنقاص)
  int quantity;

  // عند إنشاء CartItem، الكمية الافتراضية = 1
  CartItem({required this.product, this.quantity = 1});

  // تحويل لـ Map للحفظ في Firebase
  Map<String, dynamic> toMap() {
    return {
      'product': product.toMap(), // بيانات المنتج كـ Map
      'productId': product.id,    // ID منفصل للوصول السريع
      'quantity': quantity,
    };
  }

  // استرجاع CartItem من Firebase Map
  factory CartItem.fromMap(Map<String, dynamic> map) {
    return CartItem(
      product: Product.fromMap(map['product'], map['productId']),
      quantity: map['quantity'] ?? 1,
    );
  }
}

// ============================================================
// BLOCK 2: class CartProvider — Provider إدارة السلة
//
// 🔍 لماذا Map<String, CartItem> وليس List<CartItem>؟
//   نستخدم Map (مفتاح = product.id، قيمة = CartItem) لأن:
//   - البحث سريع O(1): _items['abc123'] بدلاً من البحث في قائمة
//   - التحقق من وجود المنتج سهل: _items.containsKey(id)
//   - تحديث كمية المنتج مباشر: _items[id]!.quantity += 1
//
// ⚠️ هذا يعني: لا يمكن وضع نفس المنتج مرتين كعناصر مستقلة
//   بل نزيد الكمية فقط.
// ============================================================
class CartProvider with ChangeNotifier {
  // _items: الـ Map الرئيسية للسلة
  // مفتاح = product.id، قيمة = CartItem (المنتج + الكمية)
  Map<String, CartItem> _items = {};

  // خدمة Firebase للمزامنة السحابية
  final FirebaseService _firebaseService = FirebaseService();

  // ============================================================
  // BLOCK 3: Constructor — تحميل السلة من Firebase عند البدء
  //
  // 🔍 لماذا لا نكتفي بـ Hive هنا؟
  //   السلة تحتاج مزامنة سحابية لأن المستخدم قد:
  //   - يفتح نفس الحساب على جهاز آخر
  //   - يضيف منتجات من الحاسوب ثم يتمم الطلب من الهاتف
  //
  // 🔍 لماذا نستدعي دالة في Constructor بدون await؟
  //   لأن Constructor لا يمكنه أن يكون async في Dart.
  //   نستدعي الدالة async ونتركها تعمل في الخلفية.
  //   بينما تعمل في الخلفية، _items = {} (فارغة مؤقتاً).
  //   عند انتهائها، تستدعي notifyListeners() فيتحدث الـ UI.
  // ============================================================
  CartProvider() {
    _loadCloudCart(); // تحميل السلة من Firebase في الخلفية
  }

  // ============================================================
  // BLOCK 4: _loadCloudCart() — جلب السلة من Firebase
  //
  // 🔍 الخطوات:
  //   1. نطلب السلة من Firebase (_firebaseService.getCloudCart())
  //   2. نُحوِّل كل عنصر من Map إلى CartItem
  //   3. نضعه في _items باستخدام product.id كمفتاح
  //   4. notifyListeners() → يُحدِّث الـ UI
  // ============================================================
  Future<void> _loadCloudCart() async {
    // جلب قائمة Maps من Firebase
    final cloudItems = await _firebaseService.getCloudCart();
    if (cloudItems.isNotEmpty) {
      _items.clear(); // مسح السلة الفارغة
      for (var item in cloudItems) {
        final cartItem = CartItem.fromMap(item); // تحويل Map → CartItem
        _items[cartItem.product.id] = cartItem;  // إضافة للـ Map
      }
      notifyListeners(); // تحديث الـ UI بعد تحميل السلة
    }
  }

  // ============================================================
  // BLOCK 5: _syncWithCloud() — مزامنة السلة مع Firebase
  //
  // 🔍 متى تُستدعى؟
  //   بعد كل تغيير في السلة (إضافة، إزالة، تفريغ).
  //
  // 🔍 لماذا بدون await في addItem؟
  //   المزامنة تحدث في الخلفية — لا نريد أن ننتظرها.
  //   المستخدم يرى التغيير فوراً (Optimistic UI).
  // ============================================================
  void _syncWithCloud() {
    // تحويل كل CartItems لـ List<Map> ثم مزامنتها مع Firebase
    final itemsList = _items.values.map((item) => item.toMap()).toList();
    _firebaseService.syncCloudCart(itemsList); // بدون await — تعمل في الخلفية
  }

  // ============================================================
  // BLOCK 6: Getters — القراءة الآمنة للبيانات
  // ============================================================

  // جلب كل العناصر كـ Map (تُستخدم في CartScreen لعرض القائمة)
  Map<String, CartItem> get items => _items;

  // عدد المنتجات المختلفة (ليس الكمية الإجمالية)
  // يُستخدم لعرض الشارة (Badge) على أيقونة السلة
  int get itemCount => _items.length;

  // ============================================================
  // totalAmount — getter محسوب لحساب المجموع الإجمالي
  //
  // 🔍 forEach vs for loop:
  //   _items.forEach((key, cartItem) { ... })
  //   تتجوّل على كل زوج (مفتاح، قيمة) في الـ Map.
  //   total += price × quantity لكل عنصر.
  // ============================================================
  double get totalAmount {
    double total = 0.0;
    _items.forEach((key, cartItem) {
      total += cartItem.product.price * cartItem.quantity;
    });
    return total;
  }

  // ============================================================
  // BLOCK 7: addItem() — إضافة منتج للسلة
  //
  // 🔍 المنطق:
  //   إذا المنتج موجود مسبقاً (_items.containsKey) → زد الكمية
  //   إذا المنتج جديد → أضفه كـ CartItem جديد
  //
  // 
  // ============================================================
  void addItem(Product product, param1, [double? price]) {
    if (_items.containsKey(product.id)) {
      // المنتج موجود في السلة → زد الكمية
      _items[product.id]!.quantity += 1;
    } else {
      // منتج جديد → أضفه بكمية 1
      _items[product.id] = CartItem(product: product);
    }
    _syncWithCloud(); // مزامنة في الخلفية
    notifyListeners(); // 🌟 السطر السحري — يُخبر كل الـ Widgets بالتحديث
  }

  // ============================================================
  // BLOCK 8: دوال إزالة المنتجات
  //
  // removeSingleItem: تنقص الكمية بمقدار 1
  //   إذا وصلت الكمية لـ 0 → تحذف المنتج من السلة
  //
  // removeItem: تحذف المنتج كلياً بغض النظر عن الكمية
  //
  // clear: تُفرِّغ السلة بالكامل (بعد إتمام الطلب مثلاً)
  // ============================================================

  // إنقاص الكمية بمقدار 1 أو حذف المنتج إذا وصل لـ 0
  void removeSingleItem(String productId) {
    if (!_items.containsKey(productId)) return; // المنتج غير موجود → توقف
    
    if (_items[productId]!.quantity > 1) {
      _items[productId]!.quantity -= 1; // إنقاص الكمية
    } else {
      _items.remove(productId); // حذف المنتج من السلة (كمية وصلت لـ 0)
    }
    _syncWithCloud();
    notifyListeners();
  }

  // حذف منتج كلياً من السلة
  void removeItem(String productId) {
    _items.remove(productId);
    _syncWithCloud();
    notifyListeners();
  }

  // تفريغ السلة بالكامل (بعد إتمام الطلب)
  void clear() {
    _items.clear();
    _syncWithCloud();
    notifyListeners();
  }
}
