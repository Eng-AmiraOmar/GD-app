// ============================================================
// الملف: screens/checkout_screen.dart
// الوظيفة: إتمام عملية الدفع وتأكيد الطلب
// المكانة: Screen Layer — شاشة إتمام الطلب من سلة المشتريات
//
// 🎯 ما الذي يفعله هذا الملف؟
//   1. يجمع بيانات التوصيل من المستخدم (المدينة، الشارع، الهاتف).
//   2. يؤكد طريقة الدفع (كاش عند الاستلام فقط حالياً).
//   3. يراجع عناصر الطلب والإجمالي المأخوذ من CartProvider.
//   4. يحفظ الطلب في Firebase (جدول orders).
//   5. يحفظ عنوان التوصيل لاستخدامه في الطلبات القادمة (جدول shipping_addresses).
//   6. يرسل رسالة واتساب آلية للمتجر تحتوي على تفاصيل الطلب.
//
// 🔍 تصميم هذه الشاشة:
//   تستخدم عنصر Stepper لعرض الخطوات بشكل متسلسل (1. العنوان، 2. الدفع، 3. المراجعة).
// ============================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import '../providers/cart_provider.dart';
import '../models/app_order.dart';
import '../models/shipping_address.dart';
import '../services/firebase_service.dart';
import 'package:url_launcher/url_launcher.dart'; // لفتح تطبيق الواتساب
import '../widgets/custom_back_button.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  // ============================================================
  // BLOCK 1: المتغيرات
  //
  // 🔍 _currentStep: يتتبع الخطوة الحالية في ה-Stepper (0، 1، 2).
  // 🔍 _isProcessing: لمنع النقر المتعدد أثناء إرسال الطلب للخادم.
  // ============================================================
  int _currentStep = 0;
  String _paymentMethod = 'كاش عند الاستلام';
  bool _isProcessing = false;

  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _streetController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  final FirebaseService _firebaseService = FirebaseService();

  // ============================================================
  // BLOCK 2: التهيئة (initState)
  //
  // 🔍 يتم استدعاء _loadSavedAddress لجلب آخر عنوان استخدمه المستخدم
  //   لتسهيل العملية وعدم إجباره على إدخال البيانات في كل مرة.
  // ============================================================
  @override
  void initState() {
    super.initState();
    _loadSavedAddress();
  }

  // دالة لجلب العنوان المحفوظ مسبقاً وتعبئة الحقول به
  void _loadSavedAddress() async {
    final stream = _firebaseService.getShippingAddressesStream();
    final sub = stream.listen((addresses) {
      if (addresses.isNotEmpty && mounted) {
        setState(() {
          _cityController.text = addresses.first.city;
          _streetController.text = addresses.first.street;
          _phoneController.text = addresses.first.phone;
        });
      }
    });
    // ننتظر ثانيتين فقط لجلب أول بيانات ثم نلغي الاشتراك حتى لا تتحدث الحقول فجأة
    Future.delayed(const Duration(seconds: 2), () => sub.cancel());
  }

  // ============================================================
  // BLOCK 3: _completeOrder() — معالجة وتأكيد الطلب
  //
  // 🔍 الخطوات:
  //   1. التحقق من صحة البيانات (لا توجد حقول فارغة، الهاتف صحيح).
  //   2. حفظ العنوان الجديد في قاعدة البيانات.
  //   3. إنشاء كائن الطلب (AppOrder) وإرساله إلى Firebase.
  //   4. فتح تطبيق الواتساب لإرسال رسالة للمتجر (ميزة إضافية للتأكيد).
  //   5. إفراغ السلة (cart.clear()) وإظهار رسالة نجاح.
  // ============================================================
  void _completeOrder() async {
    setState(() => _isProcessing = true);
    
    // 1. التحقق من البيانات
    if (_cityController.text.trim().isEmpty || _streetController.text.trim().isEmpty || _phoneController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الرجاء إكمال بيانات التوصيل')));
      setState(() => _isProcessing = false);
      return;
    }

    final phone = _phoneController.text.trim();
    if (phone.length != 10 || !phone.startsWith('0')) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('رقم الهاتف يجب أن يتكون من 10 أرقام ويبدأ بـ 0 (مثلاً: 0912345678)')));
      setState(() => _isProcessing = false);
      return;
    }

    // 2. تجهيز وحفظ العنوان
    final address = ShippingAddress(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      city: _cityController.text.trim(),
      street: _streetController.text.trim(),
      phone: _phoneController.text.trim(),
      isDefault: true,
    );
    await _firebaseService.saveShippingAddress(address);

    final cart = Provider.of<CartProvider>(context, listen: false);
    final user = FirebaseAuth.instance.currentUser;

    // 3. تجهيز وإرسال الطلب لـ Firebase
    final order = AppOrder(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: user?.uid ?? 'guest', // في حال لم يكن مسجلاً
      items: cart.items.values.map((item) => item.toMap()).toList(),
      totalAmount: cart.totalAmount,
      shippingAddress: address,
      paymentMethod: _paymentMethod,
      timestamp: DateTime.now(),
    );
    await _firebaseService.placeOrder(order);
    
    if (mounted) {
      // 4. إعداد رسالة الواتساب وفتح التطبيق
      String message = "مرحباً متجر غذاؤك دواؤك 🌿\nتم طلب المنتجات التالية:\n\n";
      cart.items.forEach((key, item) {
        message += "▪️ ${item.product.name} (الكمية: ${item.quantity})\n";
      });
      message += "\n💰 الإجمالي: ${cart.totalAmount.toStringAsFixed(2)} د.ل";
      message += "\n📍 التوصيل: ${_cityController.text} - ${_streetController.text}";
      message += "\n📞 رقم الهاتف: ${_phoneController.text}";
      message += "\n💳 طريقة الدفع: $_paymentMethod\n\nالرجاء تأكيد الطلب، وشكراً.";

      final String encodedMessage = Uri.encodeComponent(message); // تشفير النص للرابط
      const String phone = "218931766525"; // رقم المتجر (ليبيا)
      final Uri whatsappUri = Uri.parse("https://wa.me/$phone?text=$encodedMessage");
      try {
        await launchUrl(whatsappUri, mode: LaunchMode.externalApplication); // محاولة فتح تطبيق واتساب
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('تم تسجيل الطلب في النظام، لكن تعذر فتح الواتساب تلقائياً.', style: TextStyle(fontFamily: 'Tajawal')),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 4),
            ),
          );
        }
      }

      // 5. إفراغ السلة وإنهاء المعالجة
      cart.clear();
      setState(() => _isProcessing = false);
      
      // إظهار رسالة النجاح المنبثقة (Dialog)
      showDialog(
        context: context,
        barrierDismissible: false, // لا يمكن إغلاقه بالنقر خارجه
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          content: Column(
            mainAxisSize: MainAxisSize.min, // لتجنب أخذ الشاشة بالكامل
            children: [
              const Icon(Icons.check_circle, color: Colors.green, size: 80),
              const SizedBox(height: 20),
              const Text('تم تأكيد الطلب بنجاح! 🎉', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
              const SizedBox(height: 10),
              const Text('جاري تجهيز طلبك وسيصلك في أسرع وقت.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontFamily: 'Tajawal')),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context); // إغلاق الـ Dialog
                  Navigator.pop(context); // العودة للشاشة السابقة (السلة)
                },
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E6F5C)),
                child: const Text('العودة للتسوق', style: TextStyle(color: Colors.white, fontFamily: 'Tajawal')),
              ),
            ],
          ),
        ),
      );
    }
  }

  // ============================================================
  // BLOCK 4: بناء واجهة المستخدم (build)
  //
  // 🔍 Stepper: يعرض واجهة مقسمة لخطوات متسلسلة.
  // ============================================================
  @override
  Widget build(BuildContext context) {
    const kPrimaryColor = Color(0xFF1E6F5C);
    final cart = Provider.of<CartProvider>(context);

    return Scaffold(
      appBar: AppBar(
        leading: const CustomBackButton(),
        title: const Text('إتمام الدفع', style: TextStyle(fontFamily: 'Tajawal')),
        backgroundColor: kPrimaryColor,
        foregroundColor: Colors.white,
      ),
      body: Stepper(
        currentStep: _currentStep,
        onStepContinue: () {
          // إذا لم نصل للخطوة الأخيرة، انتقل للخطوة التالية، وإلا أكمل الطلب
          if (_currentStep < 2) {
            setState(() => _currentStep += 1);
          } else {
            _completeOrder();
          }
        },
        onStepCancel: () {
          // للرجوع للخطوة السابقة أو الخروج
          if (_currentStep > 0) {
            setState(() => _currentStep -= 1);
          } else {
            Navigator.pop(context);
          }
        },
        // تعديل تصميم أزرار (التالي/رجوع) الخاصة بـ Stepper
        controlsBuilder: (context, details) {
          return Padding(
            padding: const EdgeInsets.only(top: 20),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isProcessing ? null : details.onStepContinue, // تعطيل الزر أثناء المعالجة
                    style: ElevatedButton.styleFrom(backgroundColor: kPrimaryColor),
                    child: _isProcessing && _currentStep == 2 
                        ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : Text(_currentStep == 2 ? 'تأكيد ودفع' : 'التالي', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
                  ),
                ),
                const SizedBox(width: 10),
                if (_currentStep > 0)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isProcessing ? null : details.onStepCancel,
                      child: const Text('رجوع', style: TextStyle(color: kPrimaryColor, fontFamily: 'Tajawal')),
                    ),
                  ),
              ],
            ),
          );
        },
        // الخطوات الثلاث للـ Stepper
        steps: [
          // الخطوة 1: العنوان
          Step(
            title: const Text('عنوان التوصيل', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
            content: Column(
              children: [
                TextField(controller: _cityController, decoration: InputDecoration(labelText: 'المدينة', border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)))),
                const SizedBox(height: 10),
                TextField(controller: _streetController, decoration: InputDecoration(labelText: 'الشارع / رقم المبنى', border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)))),
                const SizedBox(height: 10),
                TextField(
                  controller: _phoneController, 
                  keyboardType: TextInputType.phone, 
                  maxLength: 10,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly, // يسمح بالأرقام فقط
                    LengthLimitingTextInputFormatter(10), // أقصى حد 10 أرقام
                  ],
                  decoration: InputDecoration(
                    labelText: 'رقم الهاتف (مثل: 0912345678)', 
                    counterText: "", // يخفي العداد تحت الحقل (0/10)
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ],
            ),
            isActive: _currentStep >= 0,
          ),
          // الخطوة 2: الدفع (ثابت حالياً على الدفع عند الاستلام)
          Step(
            title: const Text('طريقة الدفع', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
            content: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF1E6F5C).withOpacity(0.05),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: const Color(0xFF1E6F5C).withOpacity(0.2)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.payments_outlined, color: Color(0xFF1E6F5C), size: 40),
                  const SizedBox(width: 15),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('الدفع عند الاستلام 💵', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, fontFamily: 'Tajawal')),
                        const SizedBox(height: 5),
                        Text('ستدفع للموصّل عند وصول طلبك بالدينار الليبي.', style: TextStyle(color: Colors.grey[600], fontSize: 13, fontFamily: 'Tajawal')),
                      ],
                    ),
                  ),
                  const Icon(Icons.check_circle, color: Color(0xFF1E6F5C)),
                ],
              ),
            ),
            isActive: _currentStep >= 1,
          ),
          // الخطوة 3: مراجعة الطلب
          Step(
            title: const Text('مراجعة الطلب', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('المجموع الإجمالي: ${cart.totalAmount.toStringAsFixed(2)} د.ل', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
                const SizedBox(height: 10),
                Text('طريقة الدفع: $_paymentMethod', style: const TextStyle(fontSize: 16, fontFamily: 'Tajawal')),
                const Divider(),
                const Text('العناصر:', style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
                // قائمة بالعناصر الموجودة في السلة
                ...cart.items.values.map((item) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${item.product.name} x${item.quantity}'),
                      Text('${(item.product.price * item.quantity).toStringAsFixed(2)} د.ل'), // سعر العنصر × كميته
                    ],
                  ),
                )),
              ],
            ),
            isActive: _currentStep >= 2,
          ),
        ],
      ),
    );
  }
}
