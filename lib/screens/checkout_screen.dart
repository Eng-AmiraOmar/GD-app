import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import '../providers/cart_provider.dart';
import '../models/app_order.dart';
import '../models/shipping_address.dart';
import '../services/firebase_service.dart';
import 'package:url_launcher/url_launcher.dart';
import '../widgets/custom_back_button.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  int _currentStep = 0;
  String _paymentMethod = 'كاش عند الاستلام';
  bool _isProcessing = false;

  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _streetController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  final FirebaseService _firebaseService = FirebaseService();

  @override
  void initState() {
    super.initState();
    _loadSavedAddress();
  }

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
    // Just get the first event and cancel
    Future.delayed(const Duration(seconds: 2), () => sub.cancel());
  }

  void _completeOrder() async {
    setState(() => _isProcessing = true);
    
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

    // تجهيز العنوان
    final address = ShippingAddress(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      city: _cityController.text.trim(),
      street: _streetController.text.trim(),
      phone: _phoneController.text.trim(),
      isDefault: true,
    );

    // حفظ العنوان للمستقبل
    await _firebaseService.saveShippingAddress(address);

    final cart = Provider.of<CartProvider>(context, listen: false);
    final user = FirebaseAuth.instance.currentUser;

    // تجهيز الطلب
    final order = AppOrder(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: user?.uid ?? 'guest',
      items: cart.items.values.map((item) => item.toMap()).toList(),
      totalAmount: cart.totalAmount,
      shippingAddress: address,
      paymentMethod: _paymentMethod,
      timestamp: DateTime.now(),
    );

    // إرسال الطلب لقاعدة البيانات
    await _firebaseService.placeOrder(order);
    
    if (mounted) {
      // إرسال عبر الواتساب
      String message = "مرحباً متجر غذاؤك دواؤك 🌿\nتم طلب المنتجات التالية:\n\n";
      cart.items.forEach((key, item) {
        message += "▪️ ${item.product.name} (الكمية: ${item.quantity})\n";
      });
      message += "\n💰 الإجمالي: ${cart.totalAmount.toStringAsFixed(2)} د.ل";
      message += "\n📍 التوصيل: ${_cityController.text} - ${_streetController.text}";
      message += "\n📞 رقم الهاتف: ${_phoneController.text}";
      message += "\n💳 طريقة الدفع: $_paymentMethod\n\nالرجاء تأكيد الطلب، وشكراً.";

      final String encodedMessage = Uri.encodeComponent(message);
      const String phone = "218931766525"; 
      final Uri whatsappUri = Uri.parse("https://wa.me/$phone?text=$encodedMessage");
      try {
        await launchUrl(whatsappUri, mode: LaunchMode.externalApplication);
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

      cart.clear();
      setState(() => _isProcessing = false);
      
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_circle, color: Colors.green, size: 80),
              const SizedBox(height: 20),
              const Text('تم تأكيد الطلب بنجاح! 🎉', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
              const SizedBox(height: 10),
              const Text('جاري تجهيز طلبك وسيصلك في أسرع وقت.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontFamily: 'Tajawal')),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context); // Close dialog
                  Navigator.pop(context); // Close checkout screen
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
          if (_currentStep < 2) {
            setState(() => _currentStep += 1);
          } else {
            _completeOrder();
          }
        },
        onStepCancel: () {
          if (_currentStep > 0) {
            setState(() => _currentStep -= 1);
          } else {
            Navigator.pop(context);
          }
        },
        controlsBuilder: (context, details) {
          return Padding(
            padding: const EdgeInsets.only(top: 20),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isProcessing ? null : details.onStepContinue,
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
        steps: [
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
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                  decoration: InputDecoration(
                    labelText: 'رقم الهاتف (مثل: 0912345678)', 
                    counterText: "", // يخفي العداد تحت الحقل
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ],
            ),
            isActive: _currentStep >= 0,
          ),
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
                ...cart.items.values.map((item) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${item.product.name} x${item.quantity}'),
                      Text('${(item.product.price * item.quantity).toStringAsFixed(2)} د.ل'),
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
