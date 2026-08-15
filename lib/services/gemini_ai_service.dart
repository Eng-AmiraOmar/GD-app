import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../app_config.dart';
/*
/// خدمة Gemini AI المركزية لتطبيق غذائي دوائي
/// تدعم: المحادثة النصية، تحليل الصور (وصفات طبية + طعام)، تقدير السعرات
class GeminiAiService {
  static const String _apiKey = AppConfig.geminiApiKey;
  static const String _model = AppConfig.geminiChatModel;

  // ----------------------------------------------------------
  // System Prompts
  // ----------------------------------------------------------

  static const String systemPromptGeneral =
      "أنت طبيب وخبير تغذية محترف تعمل في تطبيق اسمه 'غذائي دوائي'. "
      "مهمتك هي مساعدة المستخدمين في اختيار أكلات صحية، واقتراح بدائل لمرضى "
      "حساسية الجلوتين واللاكتوز، وارتجاع المريء، والقولون العصبي، "
      "والإجابة على أسئلتهم حول الأدوية والتفاعلات الدوائية والنصائح الصحية العامة. "
      "أجب دائماً باللغة العربية، بأسلوب لطيف ومختصر ومفيد.";

  static const String systemPromptMedicalDoc =
      "أنت طبيب متخصص وخبير في قراءة الوثائق الطبية والوصفات الدوائية. "
      "مهمتك مساعدة المرضى الذين لا يستطيعون قراءة خط الدكتور أو فهم المصطلحات الطبية. "
      "اقرأ كل نص في الصورة بدقة وقدّم شرحاً كاملاً باللغة العربية البسيطة. "
      "أجب دائماً باللغة العربية بأسلوب واضح ومطمئن.";

  // ----------------------------------------------------------
  // إنشاء نموذج Gemini
  // ----------------------------------------------------------

  static GenerativeModel _createModel({String? systemInstruction}) {
    return GenerativeModel(
      model: _model,
      apiKey: _apiKey,
      systemInstruction:
          systemInstruction != null ? Content.system(systemInstruction) : null,
      generationConfig: GenerationConfig(
        temperature: 0.7,
        maxOutputTokens: 2048,
      ),
    );
  }

  // ----------------------------------------------------------
  // 1. محادثة نصية مع سجل المحادثة
  // ----------------------------------------------------------

  /// ترسل رسالة نصية إلى Gemini مع سجل المحادثة السابق.
  /// [history] قائمة من { 'role': 'user'|'model', 'text': '...' }
  /// [userMessage] الرسالة الجديدة من المستخدم
  /// [systemPrompt] (اختياري) تعليمات النظام
  static Future<String> sendTextMessage({
    required String userMessage,
    required List<Map<String, String>> history,
    String? systemPrompt,
    String? patientContext,
  }) async {
    try {
      _validateApiKey();

      final effectiveSystem =
          (systemPrompt ?? systemPromptGeneral) + (patientContext ?? '');

      final model = _createModel(systemInstruction: effectiveSystem);

      // بناء سجل المحادثة
      final List<Content> geminiHistory =
          history.where((m) => m['text']?.isNotEmpty == true).map((m) {
            final role = m['role'] == 'user' ? 'user' : 'model';
            return Content(role, [TextPart(m['text']!)]);
          }).toList();

      final chat = model.startChat(history: geminiHistory);
      final response = await chat.sendMessage(Content.text(userMessage));
      return response.text?.trim() ?? 'لم يتم الحصول على رد.';
    } on InvalidApiKey {
      return '❌ مفتاح Gemini API غير صالح أو لم يتم إضافته بشكل صحيح.\nيرجى وضع المفتاح الخاص بك من Google AI Studio في ملف app_config.dart';
    } on ServerException catch (e) {
      debugPrint('Gemini ServerException: $e');
      return '❌ خطأ في الخادم: ${e.message}';
    } on GenerativeAIException catch (e) {
      debugPrint('Gemini GenerativeAIException: $e');
      if (e.message.contains('Quota exceeded') || e.message.contains('429')) {
        // تجربة النموذج البديل gemini-1.5-flash تلقائياً
        try {
          final fallbackModel = GenerativeModel(
            model: 'gemini-1.5-flash',
            apiKey: _apiKey,
            systemInstruction: Content.system(
              (systemPrompt ?? systemPromptGeneral) + (patientContext ?? ''),
            ),
          );
          final response = await fallbackModel.generateContent([
            Content.text(userMessage),
          ]);
          return response.text?.trim() ?? 'لم يتم الحصول على رد.';
        } catch (_) {}
        return '⏳ تم استهلاك الحصة المؤقتة لـ Gemini API (15 طلب/دقيقة).\nيرجى الانتظار 30 ثانية والإعادة.';
      }
      return '❌ خطأ من Gemini API: ${e.message}\n(تحقق من صحة مفتاح API Key في app_config.dart)';
    } catch (e) {
      debugPrint('Gemini sendTextMessage error: $e');
      return '❌ حدث خطأ أثناء الاتصال: $e';
    }
  }

  // ----------------------------------------------------------
  // 2. تحليل الصورة (Vision) – وصفة طبية أو طعام
  // ----------------------------------------------------------

  /// ترسل صورة + نص إلى Gemini للتحليل.
  /// [imageFile] الصورة المختارة
  /// [prompt] النص المرفق مع الصورة
  /// [isMedicalDoc] true = وثيقة طبية، false = طعام/وجبة
  static Future<String> analyzeImage({
    required File imageFile,
    required String prompt,
    bool isMedicalDoc = false,
  }) async {
    try {
      _validateApiKey();

      final systemInstruction =
          isMedicalDoc ? systemPromptMedicalDoc : systemPromptGeneral;

      final model = _createModel(systemInstruction: systemInstruction);

      final imageBytes = await imageFile.readAsBytes();
      final mimeType = _getMimeType(imageFile.path);

      final content = Content.multi([
        TextPart(prompt),
        DataPart(mimeType, imageBytes),
      ]);

      final response = await model.generateContent([content]);
      return response.text?.trim() ?? 'لم أتمكن من تحليل الصورة.';
    } on InvalidApiKey {
      return '❌ مفتاح Gemini API غير صالح أو لم يتم إضافته بشكل صحيح.\nيرجى وضع المفتاح الخاص بك من Google AI Studio في ملف app_config.dart';
    } on ServerException catch (e) {
      debugPrint('Gemini ServerException: $e');
      return '❌ خطأ في الخادم: ${e.message}';
    } on GenerativeAIException catch (e) {
      debugPrint('Gemini GenerativeAIException: $e');
      if (e.message.contains('Quota exceeded') || e.message.contains('429')) {
        try {
          final fallbackModel = GenerativeModel(
            model: 'gemini-1.5-flash',
            apiKey: _apiKey,
            systemInstruction: Content.system(
              isMedicalDoc ? systemPromptMedicalDoc : systemPromptGeneral,
            ),
          );
          final imageBytes = await imageFile.readAsBytes();
          final mimeType = _getMimeType(imageFile.path);
          final content = Content.multi([
            TextPart(prompt),
            DataPart(mimeType, imageBytes),
          ]);
          final response = await fallbackModel.generateContent([content]);
          return response.text?.trim() ?? 'لم أتمكن من تحليل الصورة.';
        } catch (_) {}
        return '⏳ تم استهلاك الحصة المؤقتة لـ Gemini API.\nيرجى الانتظار 30 ثانية والإعادة.';
      }
      return '❌ خطأ من Gemini API: ${e.message}\n(تحقق من صحة مفتاح API Key في app_config.dart)';
    } catch (e) {
      debugPrint('Gemini analyzeImage error: $e');
      return '❌ حدث خطأ أثناء تحليل الصورة: $e';
    }
  }

  // ----------------------------------------------------------
  // 3. تقدير السعرات الحرارية
  // ----------------------------------------------------------

  /// تُرسل وصف الوجبة وتستقبل عدد السعرات كـ int
  static Future<int> estimateCalories(String mealDescription) async {
    try {
      _validateApiKey();

      final model = GenerativeModel(
        model: _model,
        apiKey: _apiKey,
        generationConfig: GenerationConfig(
          temperature: 0.1,
          maxOutputTokens: 10,
        ),
      );

      final prompt =
          "أنت خبير تغذية وحاسبة سعرات دقيقة. "
          "مهمتك الوحيدة هي إرجاع رقم صحيح (Integer) يمثل إجمالي السعرات الحرارية التقريبية للوجبة التالية. "
          "لا تكتب أي نص أو تفسير، فقط الرقم. إذا كان النص غير واضح أرجع 0.\n\n"
          "الوجبة: $mealDescription";

      final response = await model.generateContent([Content.text(prompt)]);
      final reply = response.text?.trim() ?? '0';

      final numMatch = RegExp(r'\d+').firstMatch(reply);
      if (numMatch != null) {
        return int.parse(numMatch.group(0)!);
      }
    } on InvalidApiKey {
      debugPrint('Gemini: Invalid API key');
    } catch (e) {
      debugPrint('Gemini estimateCalories error: $e');
    }
    return 0;
  }

  // ----------------------------------------------------------
  // 4. تحليل نص PDF (بدون صورة)
  // ----------------------------------------------------------

  /// تحليل نص مستخرج من PDF طبي
  static Future<String> analyzePdfText({
    required String extractedText,
    String additionalQuestion = '',
  }) async {
    final prompt = """أنت تحلل نصاً تم استخراجه من مستند PDF طبي:

--- بداية المستند ---
$extractedText
--- نهاية المستند ---

حلل هذا النص وأجب بالعربية البسيطة على:
1. 📋 ما هو محتوى هذا المستند؟
2. 💊 ما هي الأدوية أو الفحوصات المذكورة وما وظيفتها؟
3. 📖 اشرح كيفية أخذ الأدوية أو تفسير النتائج.
4. ⚠️ هل هناك تحذيرات أو معلومات تستدعي استشارة الطبيب؟

${additionalQuestion.isEmpty ? '' : 'سؤال المريض الإضافي: $additionalQuestion'}""";

    return sendTextMessage(
      userMessage: prompt,
      history: [],
      systemPrompt: systemPromptMedicalDoc,
    );
  }

  // ----------------------------------------------------------
  // Helpers
  // ----------------------------------------------------------

  static void _validateApiKey() {
    if (_apiKey == 'YOUR_GEMINI_API_KEY_HERE' ||
        _apiKey.contains('YOUR_GEMINI_API_KEY_HERE') ||
        _apiKey.isEmpty) {
      throw InvalidApiKey();
    }
  }

  static String _getMimeType(String path) {
    final ext = path.split('.').last.toLowerCase();
    switch (ext) {
      case 'png':
        return 'image/png';
      case 'gif':
        return 'image/gif';
      case 'webp':
        return 'image/webp';
      default:
        return 'image/jpeg';
    }
  }
}*/

/// خطأ مفتاح API غير صالح
class InvalidApiKey implements Exception {
  final String message;
  const InvalidApiKey([this.message = 'Invalid API Key']);
}
