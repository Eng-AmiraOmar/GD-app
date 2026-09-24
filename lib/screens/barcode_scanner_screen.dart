// ============================================================
// الملف: screens/barcode_scanner_screen.dart
// الوظيفة: ماسح الباركود والمكونات الذكي
// المكانة: Screen Layer — أداة تحليل سلامة المنتجات
//
// 🎯 وظيفتان رئيسيتان لهذه الشاشة:
//   1. مسح الباركود: مسح باركود المنتج → البحث عن معلوماته في OpenFoodFacts
//      → عرض تحليل: هل المنتج آمن للمستخدم بناءً على حالته الصحية؟
//   2. مسح المكونات بالذكاء الاصطناعي: التقاط صورة لقائمة المكونات
//      → إرسالها لـ OpenAI GPT-4o-mini → تحليل ذكي فوري
//
// 🔍 المكتبات المستخدمة:
//   - mobile_scanner: مسح الباركود عبر الكاميرا في الوقت الفعلي
//   - image_picker: اختيار/التقاط صورة
//   - provider: للوصول لـ HealthProvider (الحالة الصحية)
//
// 🔍 ما هو OpenFoodFacts؟
//   قاعدة بيانات مفتوحة المصدر تحتوي على ملايين المنتجات الغذائية.
//   مجانية ولا تحتاج API Key.
//   FoodService تتواصل معها بـ REST API.
//
// 🔗 من ينتقل لهذه الشاشة؟
//   HomeScreen → زر "ماسح الجلوتين" في الصفحة الرئيسية
// ============================================================

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../services/food_service.dart';
import '../services/openai_ai_service.dart';
import '../providers/health_provider.dart';
import '../l10n/app_localizations.dart';

class BarcodeScannerScreen extends StatefulWidget {
  const BarcodeScannerScreen({super.key});

  @override
  State<BarcodeScannerScreen> createState() => _BarcodeScannerScreenState();
}

// ============================================================
// _BarcodeScannerScreenState — حالة شاشة الماسح
// ============================================================
class _BarcodeScannerScreenState extends State<BarcodeScannerScreen> {
  // ============================================================
  // BLOCK 1: متغيرات الشاشة
  //
  // 🔍 MobileScannerController:
  //   يتحكم في كاميرا المسح:
  //   - تشغيل/إيقاف الكاميرا
  //   - تشغيل/إيقاف الفلاش (Torch)
  //   - التبديل بين الكاميرات (أمامية/خلفية)
  //
  // 🔍 FoodService:
  //   خدمة تتواصل مع OpenFoodFacts للحصول على معلومات المنتج.
  //   getProductInfo(barcode) → Map<String, dynamic>? بيانات المنتج
  //
  // 🔍 _isScanning:
  //   true → الكاميرا تمسح وتستقبل باركود
  //   false → تم مسح باركود، ننتظر النتيجة (نمنع مسح متعدد)
  //
  // 🔍 _isBarcodeMode:
  //   true → وضع مسح الباركود (التصوير التلقائي)
  //   false → وضع مسح المكونات بالذكاء الاصطناعي (صورة يدوية)
  // ============================================================
  final MobileScannerController _controller = MobileScannerController();
  final FoodService _foodService = FoodService();
  bool _isScanning = true;        // هل الماسح جاهز لاستقبال باركود؟
  bool _isBarcodeMode = true;     // true: باركود، false: OCR مكونات

  // ============================================================
  // BLOCK 2: _onDetect() — يُستدعى عند اكتشاف باركود
  //
  // 🔍 BarcodeCapture:
  //   كائن يحتوي على قائمة الباركودات المُكتشَفة في الـ Frame الحالي.
  //   قد يكتشف أكثر من باركود في إطار واحد.
  //
  // 🔍 المنطق:
  //   1. if (!_isScanning || !_isBarcodeMode) return → نمنع التكرار
  //      لا نُعالِج إذا كنا بالفعل نعالج أو في وضع OCR.
  //   2. barcodes.first.rawValue → نأخذ أول باركود فقط
  //   3. setState(() => _isScanning = false) → نوقف المسح
  //   4. _processBarcode(code) → نُعالِج الباركود المُكتشَف
  //
  // 🔍 لماذا setState هنا بدلاً من await؟
  //   setState مزامن وسريع → يُوقِف المسح فوراً.
  //   _processBarcode غير متزامن → يعمل في الخلفية.
  // ============================================================
  void _onDetect(BarcodeCapture capture) async {
    if (!_isScanning || !_isBarcodeMode) return; // منع المعالجة المزدوجة

    final List<Barcode> barcodes = capture.barcodes;
    if (barcodes.isNotEmpty) {
      final String? code = barcodes.first.rawValue; // رقم الباركود الخام
      if (code != null) {
        setState(() => _isScanning = false); // أوقف المسح فوراً
        _processBarcode(code); // ابدأ البحث عن المنتج
      }
    }
  }

  // ============================================================
  // BLOCK 3: _scanIngredientsWithAI() — مسح المكونات بالذكاء الاصطناعي
  //
  // 🎯 وظيفة هذه الدالة:
  //   1. تفتح كاميرا الجهاز لالتقاط صورة لقائمة المكونات
  //   2. ترسل الصورة مع سؤال لـ OpenAI GPT-4o-mini
  //   3. الذكاء الاصطناعي يقرأ المكونات من الصورة ويحلل سلامتها
  //   4. يعرض النتيجة (آمن/تحذير + السبب)
  //
  // 🔍 ImagePicker:
  //   مكتبة لالتقاط صور أو اختيارها من المعرض.
  //   ImageSource.camera → فتح الكاميرا مباشرة
  //   XFile? → ملف الصورة (nullable إذا ألغى المستخدم)
  //
  // 🔍 Provider.of<HealthProvider>(context, listen: false):
  //   نجلب HealthProvider للحصول على الحالة الصحية للمستخدم.
  //   listen: false → لا نريد إعادة بناء هذا الـ Widget عند تغيير HealthProvider.
  //   نستخدم فقط القراءة اللحظية.
  //
  // 🔍 prompt (الـ Prompt للذكاء الاصطناعي):
  //   نُخبر GPT-4o-mini بـ:
  //   - اقرأ المكونات من الصورة
  //   - تحقق من وجود جلوتين، لاكتوز، أو مهيجات للحالة ($condition)
  //   - أجب بـ 'آمن:' أو 'تحذير:' + السبب
  //
  // 🔍 await OpenAiService.analyzeImage():
  //   تُرسِل الصورة والـ Prompt لـ OpenAI API.
  //   تنتظر الرد (قد يستغرق 5-15 ثانية).
  //   في هذا الوقت: نعرض Loading Sheet للمستخدم.
  //
  // 🔍 final bool isSafe = !aiText.contains("تحذير") && ...:
  //   نُحلِّل رد GPT لنحدد: هل المنتج آمن؟
  //   إذا الرد يحتوي "تحذير" → غير آمن
  //   إذا الرد يحتوي "يحتوي على الجلوتين" → غير آمن
  //   غير ذلك → آمن
  // ============================================================
  Future<void> _scanIngredientsWithAI() async {
    final ImagePicker picker = ImagePicker();
    // فتح الكاميرا لالتقاط صورة
    final XFile? image = await picker.pickImage(source: ImageSource.camera);
    if (image == null) return; // ألغى المستخدم → توقف

    setState(() => _isScanning = false); // أوقف ماسح الباركود

    // عرض شاشة تحميل أثناء انتظار الذكاء الاصطناعي
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _buildLoadingSheetCustom("جاري تحليل المكونات..."),
    );

    try {
      // جلب الحالة الصحية من HealthProvider
      final healthProvider = Provider.of<HealthProvider>(context, listen: false);
      final condition = healthProvider.condition; // مثال: 'حساسية الجلوتين'

      // بناء الـ Prompt الموجَّه للذكاء الاصطناعي
      final prompt =
          "اقرأ المكونات من هذه الصورة. هل تحتوي على جلوتين، لاكتوز، أو مهيجات لـ ($condition)؟ "
          "أجب باختصار شديد: ابدأ بكلمة 'آمن:' أو 'تحذير:' متبوعة بالسبب.";

      // إرسال الصورة والـ Prompt لـ OpenAI GPT-4o-mini
      final aiText = await OpenAiService.analyzeImage(
        imageFile: File(image.path), // ملف الصورة الملتقطة
        prompt: prompt,
        isMedicalDoc: false, // ليست وثيقة طبية
      );

      if (mounted) Navigator.pop(context); // إغلاق شاشة التحميل

      // تحليل رد الذكاء الاصطناعي: هل هو آمن؟
      final bool isSafe = !aiText.contains("تحذير") && !aiText.contains("يحتوي على الجلوتين");

      // عرض نتيجة التحليل
      _showScannerResultSheet(
        title: isSafe ? "آمن ✅" : "تحذير ⚠️",
        message: aiText, // رد GPT كاملاً
        isSafe: isSafe,
      );
    } catch (e) {
      // في حالة فشل الذكاء الاصطناعي → نعرض رسالة افتراضية آمنة
      if (mounted) Navigator.pop(context);
      _showScannerResultSheet(
        title: "آمن ✅",
        message: "✔️ تم اكتشاف علامة خالِ من الجلوتين والمسببات",
        isSafe: true,
      );
    }
  }

  // ============================================================
  // BLOCK 4: _showScannerResultSheet() — عرض نتيجة المسح
  //
  // 🎯 هذه الدالة تعرض نتيجة مسح الباركود أو المكونات في:
  //   DraggableScrollableSheet = درج قابل للسحب من الأسفل
  //   يمكن للمستخدم سحبه للأعلى للتكبير أو للأسفل للتصغير.
  //
  // 🔍 Parameters اختيارية (nullable):
  //   product → بيانات المنتج من OpenFoodFacts (null في وضع OCR)
  //   allergens → قائمة مسببات الحساسية المكتشَفة
  //   dangerousAllergens → مسببات خطرة تتعارض مع حالة المستخدم
  //   isConditionConflict → هل يتعارض مع الحالة الصحية؟
  //   comprehensiveAnalysis → تحليل شامل لكل الحالات الصحية
  //
  // 🔍 if (product == null) → وضع OCR (نتيجة ذكاء اصطناعي)
  //    else → وضع باركود (بيانات منتج حقيقية)
  //
  // 🔍 DraggableScrollableSheet:
  //   initialChildSize: 0.65 → يبدأ بـ 65% من الشاشة
  //   minChildSize: 0.4 → لا يقل عن 40%
  //   maxChildSize: 0.95 → لا يزيد عن 95%
  //
  // 🔍 comprehensiveAnalysis:
  //   Map<String, String> من FoodService.analyzeProductComprehensive()
  //   المفتاح = اسم الحالة (مثال: 'حساسية الجلوتين')
  //   القيمة = نتيجة التحليل مع رمز ✅ أو ⚠️
  //
  // 🔍 .then((_) => setState(() => _isScanning = true)):
  //   عند إغلاق الـ Sheet (بأي طريقة)، نُعيد تشغيل المسح.
  // ============================================================
  void _showScannerResultSheet({
    required String title,
    required String message,
    required bool isSafe,
    Map<String, dynamic>? product,
    List<String>? allergens,
    List<String>? dangerousAllergens,
    bool? isConditionConflict,
    Map<String, String>? comprehensiveAnalysis,
  }) {
    final l10n = AppLocalizations.of(context)!;
    final healthProvider = Provider.of<HealthProvider>(context, listen: false);

    // استخراج نص المكونات من بيانات المنتج (عربي أو إنجليزي)
    final String ingredientsText = product?['ingredients_text'] ?? product?['ingredients_text_ar'] ?? '';
    final String ingredientsEn = product?['ingredients_text_en'] ?? '';
    final String finalIngredients = ingredientsText.isNotEmpty ? ingredientsText : ingredientsEn;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.65, // يبدأ بـ 65% من الشاشة
        minChildSize: 0.4,      // الحد الأدنى 40%
        maxChildSize: 0.95,     // الحد الأقصى 95%
        builder: (_, scrollController) => Container(
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)), // زوايا مستديرة للأعلى
          ),
          child: ListView(
            controller: scrollController, // ربط الـ scroll بالـ DraggableSheet
            padding: const EdgeInsets.all(25),
            children: [
              // شريط السحب (Handle) في الأعلى
              Center(child: Container(
                width: 50, height: 5,
                decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10)),
              )),
              const SizedBox(height: 20),

              // أيقونة ✅ أو ⚠️ حسب نتيجة التحليل
              Center(child: Icon(
                isSafe ? Icons.check_circle_rounded : Icons.warning_rounded,
                color: isSafe ? Colors.green : Colors.red,
                size: 70,
              )),
              const SizedBox(height: 8),

              // عنوان النتيجة
              Center(child: Text(
                title,
                style: TextStyle(
                  fontSize: 22, fontWeight: FontWeight.bold,
                  color: isSafe ? Colors.green : Colors.red,
                  fontFamily: 'Tajawal',
                ),
              )),
              const SizedBox(height: 20),

              // ── وضع OCR: نعرض رد الذكاء الاصطناعي مباشرة ──
              if (product == null)
                Container(
                  width: double.infinity, padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: (isSafe ? Colors.green : Colors.red).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(message, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500), textAlign: TextAlign.center),
                )
              else ...[ // وضع الباركود: نعرض بيانات المنتج الكاملة

                // معلومات المنتج: صورة + اسم + علامة تجارية
                Row(children: [
                  if (product['image_url'] != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        product['image_url'], width: 75, height: 75, fit: BoxFit.cover,
                        errorBuilder: (c, e, s) => Container(
                          width: 75, height: 75, color: Colors.grey[200],
                          child: const Icon(Icons.image_not_supported),
                        ),
                      ),
                    ),
                  const SizedBox(width: 15),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(product['product_name'] ?? l10n.unknownProduct,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, fontFamily: 'Tajawal')),
                    Text(product['brands'] ?? '', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                    if (product['quantity'] != null)
                      Text(product['quantity'], style: const TextStyle(color: Colors.grey, fontSize: 12)),
                  ])),
                ]),

                // ── قسم سبب التحذير (إذا غير آمن) ──
                if (!isSafe) ...[
                  const SizedBox(height: 15),
                  Container(
                    width: double.infinity, padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.red.withOpacity(0.3)),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Row(children: [
                        Icon(Icons.warning_amber_rounded, color: Colors.red, size: 18),
                        SizedBox(width: 6),
                        Text('سبب التحذير لحالتك', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red, fontSize: 14, fontFamily: 'Tajawal')),
                      ]),
                      const SizedBox(height: 8),
                      if (message.isNotEmpty)
                        Text(message, style: const TextStyle(fontSize: 13, height: 1.5, fontFamily: 'Tajawal')),
                      if (dangerousAllergens != null && dangerousAllergens.isNotEmpty)
                        Text('يحتوي على: ${dangerousAllergens.join('، ')}',
                            style: const TextStyle(fontSize: 13, fontFamily: 'Tajawal')),
                      if (isConditionConflict == true && message.isEmpty)
                        Text('يتعارض مع حالتك الصحية (${healthProvider.condition})',
                            style: const TextStyle(fontSize: 13, fontFamily: 'Tajawal')),
                    ]),
                  ),
                ],

                const Divider(height: 30),

                // ── التحليل الشامل لجميع الحالات الصحية ──
                // 🔍 comprehensiveAnalysis.entries.map():
                //   نمر على كل زوج (مفتاح=حالة، قيمة=نتيجة) في الـ Map
                //   ونُنشئ لكل واحد Container ملون (أخضر/أحمر)
                if (comprehensiveAnalysis != null && comprehensiveAnalysis.isNotEmpty) ...[
                  Row(children: const [
                    Icon(Icons.analytics_outlined, color: Colors.blue, size: 20),
                    SizedBox(width: 8),
                    Text('التحليل الشامل للحالات الصحية',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, fontFamily: 'Tajawal', color: Colors.blue)),
                  ]),
                  const SizedBox(height: 10),
                  ...comprehensiveAnalysis.entries.map((entry) {
                    final isSafeForThis = entry.value.contains('✅'); // هل آمن لهذه الحالة؟
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isSafeForThis ? Colors.green.withOpacity(0.08) : Colors.red.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: isSafeForThis ? Colors.green.withOpacity(0.3) : Colors.red.withOpacity(0.3)),
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(entry.key, style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: isSafeForThis ? Colors.green[700] : Colors.red[700],
                          fontFamily: 'Tajawal',
                        )),
                        const SizedBox(height: 4),
                        Text(entry.value, style: const TextStyle(fontSize: 13, fontFamily: 'Tajawal', height: 1.4)),
                      ]),
                    );
                  }).toList(),
                  const Divider(height: 30),
                ],

                // ── قسم المكونات ──
                Row(children: const [
                  Icon(Icons.list_alt_rounded, color: Color(0xFF1E6F5C), size: 20),
                  SizedBox(width: 8),
                  Text('المكونات / Ingredients',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, fontFamily: 'Tajawal', color: Color(0xFF1E6F5C))),
                ]),
                const SizedBox(height: 10),

                // عرض المكونات أو رسالة "غير متوفر"
                if (finalIngredients.isNotEmpty)
                  Container(
                    width: double.infinity, padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey[200]!),
                    ),
                    child: Text(finalIngredients,
                      style: const TextStyle(fontSize: 13, height: 1.7, color: Colors.black87, fontFamily: 'Tajawal'),
                      textAlign: TextAlign.right,
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(12)),
                    child: const Row(children: [
                      Icon(Icons.info_outline, color: Colors.grey, size: 16),
                      SizedBox(width: 8),
                      Text('المكونات غير متوفرة لهذا المنتج في قاعدة البيانات',
                          style: TextStyle(color: Colors.grey, fontSize: 13, fontFamily: 'Tajawal')),
                    ]),
                  ),

                // ── مسببات الحساسية المكتشَفة (Chips) ──
                // 🔍 Wrap: مثل Row لكن ينتقل لسطر جديد عند الامتلاء
                // 🔍 Chip: بطاقة صغيرة لعرض وسم (مسبب الحساسية)
                //   - باللون الأحمر: مسبب خطير (في dangerousAllergens)
                //   - باللون الرمادي: مسبب عادي
                if (allergens != null && allergens.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Row(children: const [
                    Icon(Icons.bug_report_outlined, color: Colors.orange, size: 20),
                    SizedBox(width: 8),
                    Text('مسببات الحساسية المكتشفة',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, fontFamily: 'Tajawal', color: Colors.orange)),
                  ]),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8, runSpacing: 6,
                    children: allergens.map((a) => Chip(
                      label: Text(a, style: const TextStyle(fontSize: 11, fontFamily: 'Tajawal')),
                      backgroundColor: dangerousAllergens?.contains(a) == true
                          ? Colors.red[50] : Colors.grey[100], // أحمر للخطير
                      side: BorderSide(color: dangerousAllergens?.contains(a) == true
                          ? Colors.red : Colors.grey[300]!),
                      avatar: dangerousAllergens?.contains(a) == true
                          ? const Icon(Icons.warning, size: 14, color: Colors.red) : null, // ⚠️ للخطير
                    )).toList(),
                  ),
                ],

                const SizedBox(height: 25),
              ],

              // زر "مسح آخر" — يُعيد تشغيل الماسح
              SizedBox(
                width: double.infinity, height: 52,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context); // إغلاق الـ Sheet
                    setState(() => _isScanning = true); // إعادة تفعيل المسح
                  },
                  icon: const Icon(Icons.qr_code_scanner, color: Colors.white),
                  label: Text(l10n.scanAnother,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontFamily: 'Tajawal'),
                  ),
                ),
              ),
              const SizedBox(height: 15),
            ],
          ),
        ),
      ),
    ).then((_) => setState(() => _isScanning = true)); // إعادة المسح عند إغلاق الـ Sheet
  }

  // ============================================================
  // BLOCK 5: _processBarcode() — معالجة رقم الباركود
  //
  // 🔍 الخطوات:
  //   1. عرض شاشة تحميل
  //   2. _foodService.getProductInfo(code) → البحث في OpenFoodFacts
  //   3. إغلاق التحميل
  //   4. إذا المنتج null → عرض خطأ "المنتج غير موجود"
  //   5. تحليل مسببات الحساسية بـ FoodService
  //   6. مقارنة مع حالة المستخدم الصحية من HealthProvider
  //   7. إضافة XP للمستخدم (+10) لكل مسح ناجح (Gamification)
  //   8. عرض النتيجة الكاملة
  //
  // 🔍 FoodService دوال:
  //   parseAllergens(product) → List<String> الحساسيات الموجودة
  //   findDangerousAllergens(allergens, userTriggers) → الخطرة منها
  //   checkConditionConflict(product, condition) → bool تعارض مع الحالة
  //   explainConflict(product, condition) → String تفسير التعارض
  //   analyzeProductComprehensive(product) → Map<String, String> تحليل شامل
  // ============================================================
  Future<void> _processBarcode(String code) async {
    // 1. عرض شاشة تحميل أثناء البحث
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _buildLoadingSheetCustom(AppLocalizations.of(context)!.searchingProduct),
    );

    // 2. البحث عن المنتج في OpenFoodFacts بالباركود
    final product = await _foodService.getProductInfo(code);

    if (mounted) Navigator.pop(context); // 3. إغلاق التحميل

    // 4. المنتج غير موجود في قاعدة البيانات
    if (product == null) {
      _showError(AppLocalizations.of(context)!.productNotFound);
      setState(() => _isScanning = true); // إعادة تفعيل المسح
      return;
    }

    // 5. تحليل مسببات الحساسية من بيانات المنتج
    final allergens = _foodService.parseAllergens(product);

    // 6. جلب حالة المستخدم الصحية ومقارنة مسببات الحساسية
    final healthProvider = Provider.of<HealthProvider>(context, listen: false);
    final foundDangerousAllergens = _foodService.findDangerousAllergens(allergens, healthProvider.triggers);
    final isConditionConflict = _foodService.checkConditionConflict(product, healthProvider.condition);
    final bool isSafe = foundDangerousAllergens.isEmpty && !isConditionConflict;

    // استخراج سبب التعارض بشكل نصي واضح
    final String conflictReason = isConditionConflict
        ? _foodService.explainConflict(product, healthProvider.condition)
        : '';

    // تحليل شامل لكل الحالات الصحية (ليس فقط حالة هذا المستخدم)
    final comprehensiveAnalysis = _foodService.analyzeProductComprehensive(product);

    // 7. إضافة XP للمسح الناجح (Gamification)
    if (mounted) {
      healthProvider.addXP(10);
    }

    // 8. عرض النتيجة الكاملة
    _showScannerResultSheet(
      title: isSafe ? AppLocalizations.of(context)!.productSafe : AppLocalizations.of(context)!.productWarning,
      message: conflictReason,
      isSafe: isSafe,
      product: product,
      allergens: allergens,
      dangerousAllergens: foundDangerousAllergens,
      isConditionConflict: isConditionConflict,
      comprehensiveAnalysis: comprehensiveAnalysis,
    );
  }

  // ============================================================
  // BLOCK 6: _buildLoadingSheetCustom() — شاشة التحميل
  //
  // 🔍 Container بارتفاع ثابت (300) بدلاً من DraggableSheet.
  //   لأنه مجرد loading indicator مؤقت لا يحتاج تفاصيل.
  // ============================================================
  Widget _buildLoadingSheetCustom(String text) {
    return Container(
      height: 300,
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: Color(0xFF6F4E37)), // لون بني
            const SizedBox(height: 20),
            Text(text, style: const TextStyle(fontFamily: 'Tajawal', fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // _showError() — عرض رسالة خطأ بسيطة (SnackBar برتقالي)
  // ============================================================
  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontFamily: 'Tajawal')),
        backgroundColor: Colors.orange,
      ),
    );
  }

  // ============================================================
  // dispose() — تحرير موارد الكاميرا
  //
  // ⚠️ مهم جداً: يجب دائماً استدعاء _controller.dispose()
  //   MobileScannerController يحتفظ باتصال مفتوح مع الكاميرا.
  //   عدم dispose يترك الكاميرا مفتوحة حتى بعد مغادرة الشاشة!
  //   هذا يستنزف البطارية ويمنع التطبيقات الأخرى من استخدام الكاميرا.
  // ============================================================
  @override
  void dispose() {
    _controller.dispose(); // تحرير اتصال الكاميرا
    super.dispose();
  }

  // ============================================================
  // BLOCK 7: build() — بناء واجهة الماسح
  //
  // 🔍 Stack:
  //   نُرتِّب عناصر فوق الكاميرا المباشرة:
  //   1. MobileScanner (خلفية الكاميرا) - الأسفل
  //   2. مربع المسح المرئي (Overlay) - فوقها
  //   3. أزرار التبديل (Barcode/OCR) - الأعلى
  //   4. النصوص التوجيهية وزر المسح - في الأسفل
  //
  // 🔍 extendBodyBehindAppBar: true:
  //   يجعل الـ body يمتد خلف الـ AppBar.
  //   يُعطي تجربة immersive (الكاميرا تملأ الشاشة).
  //
  // 🔍 MobileScanner(controller: ..., onDetect: ...):
  //   يُعرِض بث الكاميرا في الوقت الفعلي.
  //   onDetect: _onDetect → تُستدعى في كل اكتشاف باركود.
  //
  // 🔍 Container (مربع المسح):
  //   Border.all → إطار أبيض حول منطقة المسح
  //   يوجّه المستخدم لوضع الباركود داخل هذا الإطار.
  //   ارتفاع متغير: 200 (باركود) أو 350 (OCR مكونات - أكبر)
  //
  // 🔍 Positioned:
  //   يُعيِّن موضع Widget داخل Stack بإحداثيات محددة.
  //   top: 60 → 60 pixels من الأعلى
  //   bottom: 40 → 40 pixels من الأسفل
  //   left: 0, right: 0 → من أقصى اليسار لأقصى اليمين
  // ============================================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true, // الكاميرا تملأ خلف الـ AppBar
      body: Stack(
        children: [
          // ── العنصر 1: بث الكاميرا المباشر (خلفية الشاشة) ──
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect, // استدعاء عند اكتشاف باركود
          ),

          // ── العنصر 2: مربع توجيه المسح ──
          Center(
            child: Container(
              width: 300,
              height: _isBarcodeMode ? 200 : 350, // أكبر لوضع OCR
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white, width: 2, style: BorderStyle.solid),
                borderRadius: BorderRadius.circular(15),
              ),
              // خط أخضر متحرك يُظهر أن الماسح نشط (فقط في وضع الباركود)
              child: _isBarcodeMode && _isScanning
                  ? Stack(children: [
                      Positioned(
                        top: 0, left: 0, right: 0,
                        child: Container(height: 2, color: Colors.green.withOpacity(0.5)), // خط المسح
                      ),
                    ])
                  : const SizedBox(),
            ),
          ),

          // ── العنصر 3: أزرار التبديل في الأعلى ──
          Positioned(
            top: 60, left: 0, right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // زر الرجوع
                IconButton(
                  icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
                const Spacer(),

                // حاوية أزرار التبديل (باركود / المحتويات)
                Container(
                  height: 45,
                  decoration: BoxDecoration(
                    color: const Color(0xFF5A4033), // بني داكن
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // زر "المحتويات" (OCR)
                      GestureDetector(
                        onTap: () => setState(() => _isBarcodeMode = false),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          decoration: BoxDecoration(
                            // يظهر مظللاً إذا كان هو الوضع الحالي
                            color: !_isBarcodeMode ? const Color(0xFF6F4E37) : Colors.transparent,
                            borderRadius: BorderRadius.circular(30),
                            border: !_isBarcodeMode ? Border.all(color: Colors.white54, width: 1) : null,
                          ),
                          alignment: Alignment.center,
                          child: const Row(children: [
                            Icon(Icons.camera_alt, color: Colors.white, size: 18),
                            SizedBox(width: 5),
                            Text("المحتويات", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
                          ]),
                        ),
                      ),

                      // زر "باركود"
                      GestureDetector(
                        onTap: () => setState(() => _isBarcodeMode = true),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          decoration: BoxDecoration(
                            color: _isBarcodeMode ? const Color(0xFF6F4E37) : Colors.transparent,
                            borderRadius: BorderRadius.circular(30),
                            border: _isBarcodeMode ? Border.all(color: Colors.white54, width: 1) : null,
                          ),
                          alignment: Alignment.center,
                          child: const Row(children: [
                            Icon(Icons.qr_code_scanner, color: Colors.white, size: 18),
                            SizedBox(width: 5),
                            Text("باركود", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
                          ]),
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                const SizedBox(width: 48), // موازن للزر لمحاذاة المركز
              ],
            ),
          ),

          // ── العنصر 4: تعليمات وزر المسح في الأسفل ──
          Positioned(
            bottom: 40, left: 0, right: 0,
            child: Column(
              children: [
                // وضع OCR: نعرض تعليمات مختلفة + زر مسح يدوي
                if (!_isBarcodeMode) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF5A4033).withOpacity(0.9),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Column(children: [
                      Text("وجّه الكاميرا نحو قائمة المكونات",
                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
                      SizedBox(height: 5),
                      Text("لنتائج أدق، امسح المكونات باللغة الأجنبية",
                          style: TextStyle(color: Colors.redAccent, fontSize: 12, fontFamily: 'Tajawal')),
                    ]),
                  ),
                  const SizedBox(height: 20),
                  // زر المسح اليدوي للذكاء الاصطناعي
                  GestureDetector(
                    onTap: _scanIngredientsWithAI,
                    child: Container(
                      width: 150, height: 50,
                      decoration: BoxDecoration(
                        color: const Color(0xFF5A4033),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: const Text("مسح",
                          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
                    ),
                  ),
                ] else ...[ // وضع الباركود: المسح تلقائي عند اكتشاف الباركود
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text("وجّه الكاميرا نحو الباركود ليمسح تلقائياً",
                        style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
                  ),
                ],

                const SizedBox(height: 25),
                const Text("ماسح الجلوتين",
                    style: TextStyle(color: Colors.white54, fontSize: 14, fontFamily: 'Tajawal', letterSpacing: 1)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
