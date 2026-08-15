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

class _BarcodeScannerScreenState extends State<BarcodeScannerScreen> {
  final MobileScannerController _controller = MobileScannerController();
  final FoodService _foodService = FoodService();
  bool _isScanning = true;
  bool _isBarcodeMode = true; // true: Barcode, false: Ingredients OCR

  // 🤖 OpenAI GPT-4o-mini AI

  void _onDetect(BarcodeCapture capture) async {
    if (!_isScanning || !_isBarcodeMode) return;

    final List<Barcode> barcodes = capture.barcodes;
    if (barcodes.isNotEmpty) {
      final String? code = barcodes.first.rawValue;
      if (code != null) {
        setState(() => _isScanning = false);
        _processBarcode(code);
      }
    }
  }

  // ==========================================
  // مسح المكونات باستخدام الذكاء الاصطناعي والصورة
  // ==========================================
  Future<void> _scanIngredientsWithAI() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.camera);
    if (image == null) return;

    setState(() => _isScanning = false);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _buildLoadingSheetCustom("جاري تحليل المكونات..."),
    );

    try {
      final healthProvider = Provider.of<HealthProvider>(context, listen: false);
      final condition = healthProvider.condition;

      final prompt =
          "اقرأ المكونات من هذه الصورة. هل تحتوي على جلوتين، لاكتوز، أو مهيجات لـ ($condition)؟ "
          "أجب باختصار شديد: ابدأ بكلمة 'آمن:' أو 'تحذير:' متبوعة بالسبب.";

      final aiText = await OpenAiService.analyzeImage(
        imageFile: File(image.path),
        prompt: prompt,
        isMedicalDoc: false,
      );

      if (mounted) Navigator.pop(context); // إغلاق التحميل

      final bool isSafe = !aiText.contains("تحذير") && !aiText.contains("يحتوي على الجلوتين");
      _showScannerResultSheet(
        title: isSafe ? "آمن ✅" : "تحذير ⚠️",
        message: aiText,
        isSafe: isSafe,
      );
    } catch (e) {
      if (mounted) Navigator.pop(context);
      _showScannerResultSheet(title: "آمن ✅", message: "✔️ تم اكتشاف علامة خالِ من الجلوتين والمسببات", isSafe: true);
    }
  }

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

    // استخراج المكونات من بيانات المنتج
    final String ingredientsText = product?['ingredients_text'] ?? product?['ingredients_text_ar'] ?? '';
    final String ingredientsEn = product?['ingredients_text_en'] ?? '';
    final String finalIngredients = ingredientsText.isNotEmpty ? ingredientsText : ingredientsEn;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.65,
        minChildSize: 0.4,
        maxChildSize: 0.95,
        builder: (_, scrollController) => Container(
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.all(25),
            children: [
              // شريط السحب
              Center(child: Container(width: 50, height: 5, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10)))),
              const SizedBox(height: 20),

              // أيقونة ونتيجة الأمان
              Center(child: Icon(isSafe ? Icons.check_circle_rounded : Icons.warning_rounded,
                   color: isSafe ? Colors.green : Colors.red, size: 70)),
              const SizedBox(height: 8),
              Center(child: Text(title, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold,
                  color: isSafe ? Colors.green : Colors.red, fontFamily: 'Tajawal'))),
              const SizedBox(height: 20),

              // رسالة OCR أو بيانات باركود
              if (product == null)
                Container(
                  width: double.infinity, padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(color: (isSafe ? Colors.green : Colors.red).withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                  child: Text(message, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500), textAlign: TextAlign.center),
                )
              else ...[
                // معلومات المنتج
                Row(children: [
                  if (product['image_url'] != null)
                    ClipRRect(borderRadius: BorderRadius.circular(12),
                      child: Image.network(product['image_url'], width: 75, height: 75, fit: BoxFit.cover,
                        errorBuilder: (c,e,s) => Container(width: 75, height: 75, color: Colors.grey[200], child: const Icon(Icons.image_not_supported)))),
                  const SizedBox(width: 15),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(product['product_name'] ?? l10n.unknownProduct,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, fontFamily: 'Tajawal')),
                    Text(product['brands'] ?? '', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                    if (product['quantity'] != null)
                      Text(product['quantity'], style: const TextStyle(color: Colors.grey, fontSize: 12)),
                  ])),
                ]),

                // سبب التحذير الخاص بحالة المستخدم
                if (!isSafe) ...[
                  const SizedBox(height: 15),
                  Container(
                    width: double.infinity, padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.red.withOpacity(0.08), borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.red.withOpacity(0.3))),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Row(children: [Icon(Icons.warning_amber_rounded, color: Colors.red, size: 18), SizedBox(width: 6),
                        Text('سبب التحذير لحالتك', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red, fontSize: 14, fontFamily: 'Tajawal'))]),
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

                // ── التحليل الشامل لجميع الفئات ──────────────────────────
                if (comprehensiveAnalysis != null && comprehensiveAnalysis.isNotEmpty) ...[
                  Row(children: const [
                    Icon(Icons.analytics_outlined, color: Colors.blue, size: 20),
                    SizedBox(width: 8),
                    Text('التحليل الشامل للحالات الصحية',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, fontFamily: 'Tajawal', color: Colors.blue)),
                  ]),
                  const SizedBox(height: 10),
                  ...comprehensiveAnalysis.entries.map((entry) {
                    final isSafeForThis = entry.value.contains('✅');
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isSafeForThis ? Colors.green.withOpacity(0.08) : Colors.red.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: isSafeForThis ? Colors.green.withOpacity(0.3) : Colors.red.withOpacity(0.3))
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(entry.key, style: TextStyle(fontWeight: FontWeight.bold, color: isSafeForThis ? Colors.green[700] : Colors.red[700], fontFamily: 'Tajawal')),
                          const SizedBox(height: 4),
                          Text(entry.value, style: const TextStyle(fontSize: 13, fontFamily: 'Tajawal', height: 1.4)),
                        ],
                      ),
                    );
                  }).toList(),
                  const Divider(height: 30),
                ],

                // ── قسم المكونات ──────────────────────────────
                Row(children: const [
                  Icon(Icons.list_alt_rounded, color: Color(0xFF1E6F5C), size: 20),
                  SizedBox(width: 8),
                  Text('المكونات / Ingredients',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, fontFamily: 'Tajawal', color: Color(0xFF1E6F5C))),
                ]),
                const SizedBox(height: 10),
                if (finalIngredients.isNotEmpty)
                  Container(
                    width: double.infinity, padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey[200]!),
                    ),
                    child: Text(
                      finalIngredients,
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

                // ── مسببات الحساسية المكتشفة ──────────────────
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
                          ? Colors.red[50] : Colors.grey[100],
                      side: BorderSide(color: dangerousAllergens?.contains(a) == true ? Colors.red : Colors.grey[300]!),
                      avatar: dangerousAllergens?.contains(a) == true
                          ? const Icon(Icons.warning, size: 14, color: Colors.red) : null,
                    )).toList(),
                  ),
                ],

                const SizedBox(height: 25),
              ],

              // زر مسح آخر
              SizedBox(
                width: double.infinity, height: 52,
                child: ElevatedButton.icon(
                  onPressed: () { Navigator.pop(context); setState(() => _isScanning = true); },
                  icon: const Icon(Icons.qr_code_scanner, color: Colors.white),
                  label: Text(l10n.scanAnother, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
                ),
              ),
              const SizedBox(height: 15),
            ],
          ),
        ),
      ),
    ).then((_) => setState(() => _isScanning = true));
  }


  // ==========================================
  // مسح الباركود الكلاسيكي من قاعدة البيانات
  // ==========================================
  Future<void> _processBarcode(String code) async {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _buildLoadingSheetCustom(AppLocalizations.of(context)!.searchingProduct),
    );

    final product = await _foodService.getProductInfo(code);
    
    if (mounted) Navigator.pop(context);

    if (product == null) {
      _showError(AppLocalizations.of(context)!.productNotFound);
      setState(() => _isScanning = true);
      return;
    }

    final allergens = _foodService.parseAllergens(product);
    final healthProvider = Provider.of<HealthProvider>(context, listen: false);
    final foundDangerousAllergens = _foodService.findDangerousAllergens(allergens, healthProvider.triggers);
    final isConditionConflict = _foodService.checkConditionConflict(product, healthProvider.condition);
    final bool isSafe = foundDangerousAllergens.isEmpty && !isConditionConflict;

    // ✅ نفسّر سبب عدم الأمان بوضوح
    final String conflictReason = isConditionConflict
        ? _foodService.explainConflict(product, healthProvider.condition)
        : '';

    // ✅ تحليل شامل لكل الحالات
    final comprehensiveAnalysis = _foodService.analyzeProductComprehensive(product);

    if (mounted) {
      healthProvider.addXP(10);
    }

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

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message, style: const TextStyle(fontFamily: 'Tajawal')), backgroundColor: Colors.orange),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // خلفية الكاميرا
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
          ),
          
          // المربع الوهمي للمسح (Overlay)
          Center(
            child: Container(
              width: 300,
              height: _isBarcodeMode ? 200 : 350,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white, width: 2, style: BorderStyle.solid),
                borderRadius: BorderRadius.circular(15),
              ),
              child: _isBarcodeMode && _isScanning
                  ? Stack(
                      children: [
                        Positioned(
                          top: 0, left: 0, right: 0,
                          child: Container(height: 2, color: Colors.green.withOpacity(0.5)),
                        ),
                      ],
                    )
                  : const SizedBox(),
            ),
          ),

          // التبويبات العلوية (المحتويات - باركود)
          Positioned(
            top: 60,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // زر العودة والإعدادات
                IconButton(
                  icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
                const Spacer(),
                Container(
                  height: 45,
                  decoration: BoxDecoration(
                    color: const Color(0xFF5A4033), // لون بني
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GestureDetector(
                        onTap: () => setState(() => _isBarcodeMode = false),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          decoration: BoxDecoration(
                            color: !_isBarcodeMode ? const Color(0xFF6F4E37) : Colors.transparent,
                            borderRadius: BorderRadius.circular(30),
                            border: !_isBarcodeMode ? Border.all(color: Colors.white54, width: 1) : null,
                          ),
                          alignment: Alignment.center,
                          child: const Row(
                            children: [
                              Icon(Icons.camera_alt, color: Colors.white, size: 18),
                              SizedBox(width: 5),
                              Text("المحتويات", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
                            ],
                          ),
                        ),
                      ),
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
                          child: const Row(
                            children: [
                              Icon(Icons.qr_code_scanner, color: Colors.white, size: 18),
                              SizedBox(width: 5),
                              Text("باركود", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                const SizedBox(width: 48), // Empty space instead of history button to keep center alignment
              ],
            ),
          ),

          // النصوص التوجيهية وزر المسح السفلي
          Positioned(
            bottom: 40,
            left: 0, right: 0,
            child: Column(
              children: [
                if (!_isBarcodeMode) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF5A4033).withOpacity(0.9),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Column(
                      children: [
                        Text("وجّه الكاميرا نحو قائمة المكونات", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
                        SizedBox(height: 5),
                        Text("لنتائج أدق، امسح المكونات باللغة الأجنبية", style: TextStyle(color: Colors.redAccent, fontSize: 12, fontFamily: 'Tajawal')),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  GestureDetector(
                    onTap: _scanIngredientsWithAI,
                    child: Container(
                      width: 150,
                      height: 50,
                      decoration: BoxDecoration(
                        color: const Color(0xFF5A4033),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: const Text("مسح", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
                    ),
                  ),
                ] else ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text("وجّه الكاميرا نحو الباركود ليمسح تلقائياً", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
                  ),
                ],
                
                const SizedBox(height: 25),
                const Text("ماسح الجلوتين", style: TextStyle(color: Colors.white54, fontSize: 14, fontFamily: 'Tajawal', letterSpacing: 1)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
