// ============================================================
// : screens/product_details_screen.dart
// :     
// : Screen Layer         
//
//      
//   1.        .
//   2.    (     )   .
//   3.       .
//   4.       .
//   5.         (CartProvider).
//   6.     (ReviewsSection).
//
//    :
//    CustomScrollView  SliverAppBar         (Positioned)   .
// ============================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/product.dart';
import '../providers/cart_provider.dart';
import 'cart_screen.dart';
import '../widgets/reviews_section.dart';

class ProductDetailsScreen extends StatefulWidget {
  final Product product;
  const ProductDetailsScreen({super.key, required this.product});

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen>
    with SingleTickerProviderStateMixin {
  int _quantity = 1;
  bool _isFavorite = false;
  late AnimationController _addController;
  late Animation<double> _addScale;

  static const kPrimaryColor = Color(0xFF1E6F5C);
  static const kAccentColor = Color(0xFF29A073);

  @override
  void initState() {
    super.initState();
    _addController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _addScale = Tween<double>(begin: 1.0, end: 0.93).animate(
      CurvedAnimation(parent: _addController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _addController.dispose();
    super.dispose();
  }

  void _addToCart() async {
    await _addController.forward();
    await _addController.reverse();
    if (!mounted) return;
    Provider.of<CartProvider>(context, listen: false).addItem(widget.product, _quantity);
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('تمت إضاة $_quantity قطعة للسلة 🛒',
          style: const TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
        backgroundColor: kPrimaryColor,
        duration: const Duration(seconds: 3),
        action: SnackBarAction(
          label: 'عرض السلة',
          textColor: Colors.amber,
          onPressed: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const CartScreen())),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final product = widget.product;

    // ميزات صحية بناءً على الوص
    final features = _extractFeatures(product.description);

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F0F0F) : const Color(0xFFF4F6F8),
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              // ─── صورة المنتج ───
              SliverAppBar(
                expandedHeight: 320,
                pinned: true,
                stretch: true,
                backgroundColor: isDark ? const Color(0xFF1A1A1A) : Colors.white,
                elevation: 0,
                leading: Padding(
                  padding: const EdgeInsets.all(8),
                  child: _circleButton(
                    icon: Icons.arrow_back_ios_new_rounded,
                    onTap: () => Navigator.pop(context),
                    isDark: isDark,
                  ),
                ),
                actions: [
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: _circleButton(
                      icon: _isFavorite ? Icons.favorite_rounded : Icons.favorite_outline_rounded,
                      color: _isFavorite ? Colors.redAccent : null,
                      onTap: () => setState(() => _isFavorite = !_isFavorite),
                      isDark: isDark,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 8, top: 8, bottom: 8),
                    child: _circleButton(
                      icon: Icons.share_rounded,
                      onTap: () => Share.share(
                        'اكتش ${product.name} بـ ${product.price} د.ل على تطبيق غذائي دوائي!'),
                      isDark: isDark,
                    ),
                  ),
                  const SizedBox(width: 4),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  stretchModes: const [StretchMode.zoomBackground],
                  background: Hero(
                    tag: 'store_${product.id}',
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.network(
                          product.imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            color: isDark ? const Color(0xFF1A1A1A) : Colors.grey[100],
                            child: const Icon(Icons.shopping_bag_outlined, size: 80, color: Colors.grey),
                          ),
                        ),
                        // تدرج ي الأسل
                        Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  (isDark ? const Color(0xFF0F0F0F) : const Color(0xFFF4F6F8)).withOpacity(0.7),
                                ],
                                stops: const [0.5, 1.0],
                              ),
                            ),
                          ),
                        ),
                        // شارة "مناسب"
                        Positioned(
                          top: 16,
                          right: 16,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: kPrimaryColor,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [BoxShadow(color: kPrimaryColor.withOpacity(0.4), blurRadius: 8)],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: const [
                                Icon(Icons.verified_rounded, color: Colors.white, size: 14),
                                SizedBox(width: 5),
                                Text('مناسب للحالة الصحية',
                                  style: TextStyle(color: Colors.white, fontSize: 11,
                                    fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // ─── المحتوى ───
              SliverToBoxAdapter(
                child: Container(
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF0F0F0F) : const Color(0xFFF4F6F8),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 120),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // اسم + المتجر + السعر
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: kPrimaryColor.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(product.storeName,
                                      style: const TextStyle(color: kPrimaryColor, fontSize: 11,
                                        fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(product.name,
                                    style: TextStyle(
                                      fontSize: 22, fontWeight: FontWeight.bold,
                                      fontFamily: 'Tajawal',
                                      color: isDark ? Colors.white : const Color(0xFF111827)),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text('${product.price} د.ل',
                                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold,
                                    color: Colors.orange, fontFamily: 'Tajawal')),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: Colors.orange.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(product.category,
                                    style: const TextStyle(color: Colors.orange, fontSize: 10,
                                      fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
                                ),
                              ],
                            ),
                          ],
                        ),

                        const SizedBox(height: 24),

                        // ─── ميزات المنتج ───
                        if (features.isNotEmpty) ...[
                          Row(
                            children: features.map((f) => Expanded(
                              child: _featureChip(f.$1, f.$2, isDark),
                            )).toList(),
                          ),
                          const SizedBox(height: 24),
                        ],

                        // ─── الوص ───
                        Text('الوص',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold,
                            fontFamily: 'Tajawal',
                            color: isDark ? Colors.white : const Color(0xFF111827))),
                        const SizedBox(height: 10),
                        Text(product.description,
                          style: TextStyle(fontSize: 14, height: 1.7,
                            fontFamily: 'Tajawal',
                            color: isDark ? Colors.white60 : Colors.grey[600])),

                        const SizedBox(height: 24),

                        // ─── نصيحة صحية ───
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [kPrimaryColor, kAccentColor],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(color: kPrimaryColor.withOpacity(0.3),
                                blurRadius: 12, offset: const Offset(0, 5)),
                            ],
                          ),
                          child: Row(
                            children: [
                              const Text('🩺', style: TextStyle(fontSize: 28)),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('نصيحة غذاؤك دواؤك',
                                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold,
                                        fontSize: 14, fontFamily: 'Tajawal')),
                                    const SizedBox(height: 5),
                                    Text(
                                      product.description.contains('خالي من')
                                        ? 'هذا المنتج مثالي لحالتك الصحية ويمنع تهيج المعدة.'
                                        : 'منتج حص وصنّ صحياً آمناً. استخدمه باعتدال.',
                                      style: const TextStyle(color: Colors.white70, fontSize: 12,
                                        height: 1.5, fontFamily: 'Tajawal'),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 28),

                        // ─── التقييمات ───
                        Text('تقييمات المستخدمين',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold,
                            fontFamily: 'Tajawal',
                            color: isDark ? Colors.white : const Color(0xFF111827))),
                        const SizedBox(height: 12),
                        ReviewsSection(targetId: product.id, targetType: 'product'),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),

          // ─── شريط الإضاة السلي ───
          Positioned(
            bottom: 0, left: 0, right: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.12),
                    blurRadius: 20, offset: const Offset(0, -5)),
                ],
              ),
              child: Row(
                children: [
                  // ── التحكم ي الكمية ──
                  Container(
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF4F6F8),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        _qtyButton(Icons.remove_rounded, () {
                          if (_quantity > 1) setState(() => _quantity--);
                        }),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Text('$_quantity',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17,
                              color: isDark ? Colors.white : Colors.black87,
                              fontFamily: 'Tajawal')),
                        ),
                        _qtyButton(Icons.add_rounded, () => setState(() => _quantity++)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  // ── زر الإضاة ──
                  Expanded(
                    child: ScaleTransition(
                      scale: _addScale,
                      child: ElevatedButton.icon(
                        onPressed: _addToCart,
                        icon: const Icon(Icons.shopping_cart_rounded, color: Colors.white, size: 20),
                        label: Text('أض إلى السلة • ${(product.price * _quantity).toStringAsFixed(1)} د.ل',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold,
                            fontFamily: 'Tajawal', fontSize: 13)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kPrimaryColor,
                          minimumSize: const Size(double.infinity, 52),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          elevation: 0,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _circleButton({required IconData icon, required VoidCallback onTap,
      required bool isDark, Color? color}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40, height: 40,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF2A2A2A) : Colors.white,
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8)],
        ),
        child: Icon(icon, size: 18, color: color ?? (isDark ? Colors.white : Colors.black87)),
      ),
    );
  }

  Widget _featureChip(String emoji, String label, bool isDark) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)],
      ),
      child: Column(children: [
        Text(emoji, style: const TextStyle(fontSize: 24)),
        const SizedBox(height: 6),
        Text(label, textAlign: TextAlign.center,
          style: TextStyle(fontSize: 10, fontFamily: 'Tajawal',
            fontWeight: FontWeight.w600,
            color: isDark ? Colors.white70 : Colors.grey[700])),
      ]),
    );
  }

  Widget _qtyButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        child: Icon(icon, size: 20, color: kPrimaryColor),
      ),
    );
  }

  List<(String, String)> _extractFeatures(String desc) {
    final List<(String, String)> features = [];
    if (desc.contains('خالي من الجلوتين') || desc.contains('gluten')) {
      features.add(('🌾', 'خال من\nالجلوتين'));
    }
    if (desc.contains('أليا') || desc.contains('fiber')) {
      features.add(('🥦', 'غني\nبالأليا'));
    }
    if (desc.contains('معدة') || desc.contains('هضم') || desc.contains('القولون')) {
      features.add(('', 'لطي على\nالمعدة'));
    }
    if (desc.contains('طبيعي') || desc.contains('عضوي') || desc.contains('natural')) {
      features.add(('🌿', 'مكونات\nطبيعية'));
    }
    if (desc.contains('بروتين') || desc.contains('protein')) {
      features.add(('💪', 'غني\nبالبروتين'));
    }
    // إذا لم يجد شيئاً، أض ميزات اتراضية
    if (features.isEmpty) {
      features.addAll([
        ('✅', 'تم\nحصه'),
        ('🌿', 'مكونات\nطبيعية'),
        ('💊', 'مكملات\n100%'),
      ]);
    }
    return features.take(3).toList();
  }
}
