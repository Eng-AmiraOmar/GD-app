// ============================================================
// الملف: screens/my_orders_screen.dart
// الوظيفة: عرض سجل طلبات المستخدم
// المكانة: Screen Layer — شاشة عرض الطلبات السابقة والحالية للمستخدم
//
// 🎯 ما الذي يفعله هذا الملف؟
//   1. يتحقق مما إذا كان المستخدم مسجلاً للدخول. إذا لم يكن، يعرض رسالة تطلب منه تسجيل الدخول.
//   2. يستعلم في Firebase Firestore (جدول orders) عن جميع الطلبات الخاصة بـ userId الخاص بالمستخدم.
//   3. يعرض الطلبات في قائمة، مرتبة من الأحدث إلى الأقدم.
//   4. يعرض حالة كل طلب (مثلاً: جاري التجهيز ⏳ أو مكتمل ✅).
//   5. يعرض تفاصيل الطلب: التاريخ، المنتجات والكميات، عنوان التوصيل، طريقة الدفع، والمجموع الإجمالي.
//
// 🔍 تصميم هذه الشاشة:
//   تعتمد على StreamBuilder للاستماع لتحديثات قاعدة البيانات بشكل لحظي.
//   إذا قام المسؤول (Admin) بتغيير حالة الطلب إلى "مكتمل"، ستتحدث الشاشة هنا فوراً.
// ============================================================

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart'; // لتنسيق التاريخ والوقت
import '../widgets/custom_back_button.dart';

class MyOrdersScreen extends StatelessWidget {
  const MyOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const kPrimaryColor = Color(0xFF1E6F5C);
    
    // جلب بيانات المستخدم المسجل حالياً من Firebase Auth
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
      // ============================================================
      // BLOCK 1: التحقق من تسجيل الدخول وجلب البيانات
      //
      // 🔍 إذا لم يكن مسجلاً، نعرض واجهة تنبهه بذلك.
      // 🔍 إذا كان مسجلاً، نستخدم StreamBuilder للاتصال بـ Firestore.
      // ============================================================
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
              // الاستعلام: جلب جميع المستندات في مجموعة 'orders' حيث 'userId' يساوي المعرف الخاص بالمستخدم
              stream: FirebaseFirestore.instance
                  .collection('orders')
                  .where('userId', isEqualTo: user.uid)
                  .snapshots(), // snapshots تعني أننا سنستقبل أي تغيير فور حدوثه
              builder: (context, snapshot) {
                // حالة التحميل
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: kPrimaryColor));
                }

                // حالة الخطأ
                if (snapshot.hasError) {
                  return Center(child: Text('حدث خطأ: ${snapshot.error}', style: const TextStyle(fontFamily: 'Tajawal')));
                }

                // حالة عدم وجود بيانات (لا يوجد طلبات)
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

                // ============================================================
                // BLOCK 2: ترتيب الطلبات وعرضها
                //
                // 🔍 الترتيب: يتم فرز الطلبات بناءً على الوقت (timestamp) بحيث 
                // يظهر الأحدث أولاً (تنازلياً).
                // ============================================================
                final orders = snapshot.data!.docs.toList();
                orders.sort((a, b) {
                  final aData = a.data() as Map<String, dynamic>;
                  final bData = b.data() as Map<String, dynamic>;
                  final aTime = (aData['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now();
                  final bTime = (bData['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now();
                  return bTime.compareTo(aTime); // مقارنة تنازلية
                });

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: orders.length,
                  itemBuilder: (context, index) {
                    final data = orders[index].data() as Map<String, dynamic>;
                    
                    // استخراج بيانات الطلب
                    final timestamp = (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now();
                    final items = List<Map<String, dynamic>>.from(data['items'] ?? []);
                    final total = (data['totalAmount'] ?? 0.0).toDouble();
                    final payment = data['paymentMethod'] ?? 'كاش';
                    final city = data['shippingAddress']?['city'] ?? '';
                    final street = data['shippingAddress']?['street'] ?? '';
                    
                    // حالة الطلب، إذا لم تكن موجودة نفترض أنه 'جاري التجهيز'
                    final status = data['status'] ?? 'جاري التجهيز ⏳';
                    final isCompleted = status == 'مكتمل ✅';

                    return Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
                      ),
                      child: Column(
                        children: [
                          // ============================================================
                          // BLOCK 3: رأس البطاقة (التاريخ والحالة)
                          // ============================================================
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
                                      DateFormat('dd/MM/yyyy - hh:mm a').format(timestamp), // تنسيق الوقت
                                      style: TextStyle(color: Colors.grey[600], fontSize: 12, fontFamily: 'Tajawal'),
                                    ),
                                  ],
                                ),
                                // حاوية لعرض حالة الطلب بلون مختلف بناءً على الحالة
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: (isCompleted ? Colors.green : Colors.orange).withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    status, 
                                    style: TextStyle(
                                      color: isCompleted ? Colors.green : Colors.orange, 
                                      fontWeight: FontWeight.bold, 
                                      fontSize: 12, 
                                      fontFamily: 'Tajawal'
                                    )
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // ============================================================
                          // BLOCK 4: تفاصيل الطلب (العناصر، العنوان، الدفع)
                          // ============================================================
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // طباعة كل عنصر طلبه المستخدم مع الكمية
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

                                // عنوان التوصيل
                                if (city.isNotEmpty)
                                  Row(
                                    children: [
                                      const Icon(Icons.location_on_outlined, size: 16, color: Colors.redAccent),
                                      const SizedBox(width: 6),
                                      Text('$city - $street', style: const TextStyle(fontSize: 13, fontFamily: 'Tajawal', color: Colors.grey)),
                                    ],
                                  ),
                                const SizedBox(height: 8),

                                // طريقة الدفع + الإجمالي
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
