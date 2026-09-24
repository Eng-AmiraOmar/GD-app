// ============================================================
// : screens/cart_screen.dart
// :    
// : Screen Layer       
//
//      
//   1.      CartProvider.
//   2.     (/)   .
//   3.    .
//   4.       (CheckoutScreen).
//
//    :
//    ListView       Provider.
// ============================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/cart_provider.dart';
import 'checkout_screen.dart';
import '../widgets/custom_back_button.dart';
import 'package:flutter_animate/flutter_animate.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});


  @override
  Widget build(BuildContext context) {
    final cart = Provider.of<CartProvider>(context);
    const kPrimaryColor = Color(0xFF1E6F5C);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('سلة المشتريات 🛒', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Theme.of(context).cardColor,
        foregroundColor: kPrimaryColor,
        leading: const CustomBackButton(),
        elevation: 0,
        centerTitle: true,
      ),
      body: cart.items.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.remove_shopping_cart, size: 80, color: Colors.grey[300])
                      .animate(onPlay: (controller) => controller.repeat(reverse: true))
                      .moveY(begin: -8, end: 8, duration: 1500.ms, curve: Curves.easeInOut)
                      .shimmer(duration: 2000.ms, color: Colors.white54),
                  const SizedBox(height: 15),
                  const Text('سلتك ارغة حالياً.\nابدأ التسوق من المتاجر الصحية!', textAlign: TextAlign.center, style: TextStyle(fontSize: 18, color: Colors.grey)),
                ],
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(15),
                    itemCount: cart.items.length,
                    itemBuilder: (context, i) {
                      final cartItem = cart.items.values.toList()[i];
                      final productId = cart.items.keys.toList()[i];
                      
                      return Card(
                        margin: const EdgeInsets.only(bottom: 15),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                        elevation: 2,
                        child: Padding(
                          padding: const EdgeInsets.all(10.0),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.network(
                                  cartItem.product.imageUrl,
                                  width: 70,
                                  height: 70,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) => const Icon(Icons.image_not_supported, size: 40, color: Colors.grey),
                                ),
                              ),
                              const SizedBox(width: 15),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(cartItem.product.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16), maxLines: 1, overflow: TextOverflow.ellipsis),
                                    const SizedBox(height: 5),
                                    Text('${cartItem.product.price} د.ل', style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              ),
                              Row(
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.remove_circle_outline, color: Colors.red),
                                    onPressed: () => cart.removeSingleItem(productId),
                                  ),
                                  Text('${cartItem.quantity}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                                  IconButton(
                                    icon: const Icon(Icons.add_circle_outline, color: kPrimaryColor),
                                    onPressed: () => cart.addItem(cartItem.product,1),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                
                // 🌟 قسم مراجعة الطلب الذكي 🌟
                Container(
                  padding: const EdgeInsets.all(20),
                  margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                  decoration: BoxDecoration(
                    color: kPrimaryColor.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: kPrimaryColor.withValues(alpha: 0.1)),
                  ),
                  child: Column(
                    children: [
                      _buildReviewRow('عدد المنتجات:', '${cart.items.length}', Colors.grey[700]!),
                      _buildReviewRow('المجموع الرعي:', '${cart.totalAmount.toStringAsFixed(2)} د.ل', Colors.grey[700]!),
                      _buildReviewRow('التوصيل:', 'يحدد ي الخطوة التالية', Colors.blue),
                      const Divider(height: 20),
                      _buildReviewRow('الإجمالي النهائي:', '${cart.totalAmount.toStringAsFixed(2)} د.ل', kPrimaryColor, isBold: true),
                    ],
                  ),
                ),

                // 🌟 زر الانتقال للدع 🌟
                Padding(
                  padding: const EdgeInsets.fromLTRB(25, 0, 25, 25),
                  child: SafeArea(
                    child: SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: ElevatedButton(
                        onPressed: cart.items.isEmpty 
                          ? null 
                          : () => Navigator.push(context, MaterialPageRoute(builder: (context) => const CheckoutScreen())),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kPrimaryColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                          elevation: 5,
                        ),
                        child: const Text('مراجعة الدع والتوصيل ➔', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
                      ),
                    ),
                  ),
                )
              ],
            ),
    );
  }

  Widget _buildReviewRow(String label, String value, Color color, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontFamily: 'Tajawal', color: Colors.grey[600], fontSize: 14)),
          Text(value, style: TextStyle(fontFamily: 'Tajawal', fontWeight: isBold ? FontWeight.bold : FontWeight.normal, color: color, fontSize: isBold ? 16 : 14)),
        ],
      ),
    );
  }
}
