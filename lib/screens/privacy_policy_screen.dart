import 'package:flutter/material.dart';
import '../widgets/custom_back_button.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const kPrimaryColor = Color(0xFF1E6F5C);
    
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('سياسة الخصوصية', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        foregroundColor: Theme.of(context).textTheme.bodyLarge?.color,
        leading: const CustomBackButton(),
        centerTitle: true,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'مرحباً بك في تطبيق غذائي دوائي',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: kPrimaryColor, fontFamily: 'Tajawal'),
            ),
            const SizedBox(height: 15),
            _buildSection('1. جمع البيانات:', 'نقوم بجمع بياناتك الأساسية مثل الاسم والبريد الإلكتروني ومعلوماتك الصحية (كالحساسية والأمراض المزمنة) لتقديم توصيات غذائية دقيقة مخصصة لك.'),
            _buildSection('2. استخدام البيانات:', 'تستخدم بياناتك فقط داخل التطبيق لتحسين تجربتك، مثل عرض المنتجات الآمنة لك وتجنب المكونات التي تسبب لك الحساسية. لا يتم بيع بياناتك لأي جهة خارجية.'),
            _buildSection('3. حماية البيانات:', 'نحن نستخدم تقنيات التشفير القياسية المعتمدة لحماية بياناتك الشخصية من الوصول غير المصرح به.'),
            _buildSection('4. التحديثات:', 'قد نقوم بتحديث سياسة الخصوصية من وقت لآخر. سيتم إشعارك بأي تغييرات جوهرية تطرأ على سياستنا عبر إشعارات التطبيق.'),
            const SizedBox(height: 30),
            Center(
              child: Text(
                'آخر تحديث: 31 مايو 2026',
                style: TextStyle(color: Colors.grey[500], fontSize: 12, fontFamily: 'Tajawal'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, String content) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, fontFamily: 'Tajawal')),
          const SizedBox(height: 8),
          Text(content, style: const TextStyle(height: 1.6, fontSize: 14, fontFamily: 'Tajawal')),
        ],
      ),
    );
  }
}
