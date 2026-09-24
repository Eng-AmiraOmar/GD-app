import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../widgets/custom_back_button.dart';

class HealthyAlternativesScreen extends StatelessWidget {
  const HealthyAlternativesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const kPrimaryColor = Color(0xFF1E6F5C);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('البدائل الصحية 🌿',
            style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
        backgroundColor: kPrimaryColor,
        foregroundColor: Colors.white,
        leading: const CustomBackButton(),
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot>(
        // عرض جميع البدائل المضافة سابقاً والمعتمدة، مع استثناء ما هو قيد المراجعة أو مرفوض
        stream: FirebaseFirestore.instance
            .collection('healthy_alternatives')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
                child: CircularProgressIndicator(color: kPrimaryColor));
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.swap_horiz_rounded, size: 80, color: Colors.grey[300]),
                  const SizedBox(height: 15),
                  const Text('لا توجد بدائل صحية حالياً.',
                      style: TextStyle(
                          color: Colors.grey,
                          fontSize: 18,
                          fontFamily: 'Tajawal')),
                  const SizedBox(height: 8),
                  Text('سيتم إضافة محتوى قريباً 🌱',
                      style: TextStyle(
                          color: Colors.grey[400],
                          fontSize: 14,
                          fontFamily: 'Tajawal')),
                ],
              ),
            );
          }

          final itemsList = snapshot.data!.docs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final status = data['status'];
            // يظهر كل ما تم إضافته سابقاً أو تم اعتماده، ويُستثنى فقط ما هو قيد المراجعة أو مرفوض
            return status != 'pending' && status != 'rejected';
          }).map((doc) => doc.data() as Map<String, dynamic>).toList();

          return ListView.builder(
            padding: const EdgeInsets.all(15),
            itemCount: itemsList.length,
            itemBuilder: (context, index) {
              final d = itemsList[index];
              final originalFood = d['originalFood'] ?? '';
              final alternativeFood = d['alternativeFood'] ?? '';
              final reason = d['reason'] ?? '';
              final originalImage = d['originalImage'] ?? '';
              final alternativeImage = d['alternativeImage'] ?? '';

              return Card(
                elevation: 3,
                color: Theme.of(context).cardColor,
                margin: const EdgeInsets.only(bottom: 20),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                child: Padding(
                  padding: const EdgeInsets.all(15.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // الأصلي (ابتعد عنه)
                          Expanded(
                            child: Column(
                              children: [
                                Text('ابتعد عن',
                                    style: TextStyle(
                                        color: Colors.red[400],
                                        fontWeight: FontWeight.bold,
                                        fontFamily: 'Tajawal')),
                                const SizedBox(height: 5),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: originalImage.isNotEmpty
                                      ? Image.network(
                                          originalImage,
                                          height: 80,
                                          width: double.infinity,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) => Container(
                                              height: 80,
                                              color: Colors.red[100],
                                              child: const Icon(Icons.fastfood, color: Colors.red)),
                                        )
                                      : Container(
                                          height: 80,
                                          color: Colors.red[100],
                                          child: const Icon(Icons.fastfood, color: Colors.red)),
                                ),
                                const SizedBox(height: 5),
                                Text(originalFood,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: isDark ? Colors.white70 : Colors.black87,
                                        fontFamily: 'Tajawal')),
                              ],
                            ),
                          ),

                          // أيقونة الاستبدال
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 10),
                            child: Icon(Icons.swap_horiz_rounded,
                                color: kPrimaryColor, size: 30),
                          ),

                          // البديل الصحي
                          Expanded(
                            child: Column(
                              children: [
                                Text('استبدله بـ',
                                    style: TextStyle(
                                        color: Colors.green[600],
                                        fontWeight: FontWeight.bold,
                                        fontFamily: 'Tajawal')),
                                const SizedBox(height: 5),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: alternativeImage.isNotEmpty
                                      ? Image.network(
                                          alternativeImage,
                                          height: 80,
                                          width: double.infinity,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) => Container(
                                              height: 80,
                                              color: Colors.green[100],
                                              child: const Icon(Icons.spa, color: Colors.green)),
                                        )
                                      : Container(
                                          height: 80,
                                          color: Colors.green[100],
                                          child: const Icon(Icons.spa, color: Colors.green)),
                                ),
                                const SizedBox(height: 5),
                                Text(alternativeFood,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: isDark ? Colors.white : Colors.black,
                                        fontFamily: 'Tajawal')),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (reason.isNotEmpty) ...[
                        const Divider(height: 25),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.info_outline, color: kPrimaryColor, size: 20),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(reason,
                                  style: TextStyle(
                                      fontSize: 13,
                                      color: isDark ? Colors.white60 : Colors.grey[700],
                                      height: 1.5,
                                      fontFamily: 'Tajawal')),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
