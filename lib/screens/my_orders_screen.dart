import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../widgets/custom_back_button.dart';

class MyOrdersScreen extends StatelessWidget {
  const MyOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const kPrimaryColor = Color(0xFF1E6F5C);
    final user = FirebaseAuth.instance.currentUser;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('طلباتي 📦', style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
        backgroundColor: kPrimaryColor,
        foregroundColor: Colors.white,
        leading: const CustomBackButton(),
        centerTitle: true,
      ),
      body: user == null
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.person_off_outlined, size: 80, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('يجب تسجيل الدخول لعرض طلباتك', style: TextStyle(color: Colors.grey, fontSize: 18, fontFamily: 'Tajawal')),
                ],
              ),
            )
          : StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('orders')
                  .where('userId', isEqualTo: user.uid)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: kPrimaryColor));
                }

                if (snapshot.hasError) {
                  return Center(child: Text('حدث خطأ: ${snapshot.error}', style: const TextStyle(fontFamily: 'Tajawal')));
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.shopping_bag_outlined, size: 90, color: Colors.grey[300]),
                        const SizedBox(height: 16),
                        const Text('لا توجد طلبات حتى الآن', style: TextStyle(color: Colors.grey, fontSize: 20, fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
                        const SizedBox(height: 8),
                        const Text('ابدأ بتسوق منتجاتك الصحية!', style: TextStyle(color: Colors.grey, fontSize: 14, fontFamily: 'Tajawal')),
                      ],
                    ),
                  );
                }

                final orders = snapshot.data!.docs.toList();
                orders.sort((a, b) {
                  final aData = a.data() as Map<String, dynamic>;
                  final bData = b.data() as Map<String, dynamic>;
                  final aTime = (aData['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now();
                  final bTime = (bData['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now();
                  return bTime.compareTo(aTime);
                });

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: orders.length,
                  itemBuilder: (context, index) {
                    final data = orders[index].data() as Map<String, dynamic>;
                    final timestamp = (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now();
                    final items = List<Map<String, dynamic>>.from(data['items'] ?? []);
                    final total = (data['totalAmount'] ?? 0.0).toDouble();
                    final payment = data['paymentMethod'] ?? 'كاش';
                    final city = data['shippingAddress']?['city'] ?? '';
                    final street = data['shippingAddress']?['street'] ?? '';

                    return Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
                      ),
                      child: Column(
                        children: [
                          // Header
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            decoration: BoxDecoration(
                              color: kPrimaryColor.withOpacity(0.08),
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      DateFormat('dd/MM/yyyy - hh:mm a').format(timestamp),
                                      style: TextStyle(color: Colors.grey[600], fontSize: 12, fontFamily: 'Tajawal'),
                                    ),
                                  ],
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: (data['status'] == 'مكتمل ✅' ? Colors.green : Colors.orange).withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(data['status'] ?? 'جاري التجهيز ⏳', style: TextStyle(color: data['status'] == 'مكتمل ✅' ? Colors.green : Colors.orange, fontWeight: FontWeight.bold, fontSize: 12, fontFamily: 'Tajawal')),
                                ),
                              ],
                            ),
                          ),

                          // Items list
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ...items.map((item) => Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 4),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            width: 8, height: 8,
                                            decoration: const BoxDecoration(color: kPrimaryColor, shape: BoxShape.circle),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(item['product']?['name'] ?? item['name'] ?? 'اسم غير معروف', style: const TextStyle(fontSize: 14, fontFamily: 'Tajawal')),
                                        ],
                                      ),
                                      Text('x${item['quantity']}', style: const TextStyle(color: Colors.grey, fontSize: 13)),
                                    ],
                                  ),
                                )),

                                const Divider(height: 20),

                                // Address
                                if (city.isNotEmpty)
                                  Row(
                                    children: [
                                      const Icon(Icons.location_on_outlined, size: 16, color: Colors.redAccent),
                                      const SizedBox(width: 6),
                                      Text('$city - $street', style: const TextStyle(fontSize: 13, fontFamily: 'Tajawal', color: Colors.grey)),
                                    ],
                                  ),
                                const SizedBox(height: 8),

                                // Payment + Total
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(Icons.payments_outlined, size: 16, color: kPrimaryColor),
                                        const SizedBox(width: 6),
                                        Text(payment, style: const TextStyle(fontSize: 13, fontFamily: 'Tajawal')),
                                      ],
                                    ),
                                    Text(
                                      '${total.toStringAsFixed(2)} د.ل',
                                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: kPrimaryColor, fontFamily: 'Tajawal'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
