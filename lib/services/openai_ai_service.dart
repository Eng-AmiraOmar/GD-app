import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../app_config.dart';

/// خدمة OpenAI API (GPT-4o-mini) المركزية لتطبيق غذائي دوائي
/// تدعم: المحادثة النصية، تحليل الصور (وصفات طبية + طعام)، تقدير السعرات
class OpenAiService {
  static String get _apiKey =>
      AppConfig.groqApiKey.isNotEmpty && AppConfig.groqApiKey.startsWith('gsk_')
          ? AppConfig.groqApiKey
          : AppConfig.openaiApiKey;

  static String get _chatModel =>
      AppConfig.groqApiKey.isNotEmpty && AppConfig.groqApiKey.startsWith('gsk_')
          ? AppConfig.groqChatModel
          : AppConfig.openaiModel;

  static String get _visionModel =>
      AppConfig.groqApiKey.isNotEmpty && AppConfig.groqApiKey.startsWith('gsk_')
          ? AppConfig.groqVisionModel
          : AppConfig.openaiModel;

  static String get _endpoint =>
      AppConfig.groqApiKey.isNotEmpty && AppConfig.groqApiKey.startsWith('gsk_')
          ? 'https://api.groq.com/openai/v1/chat/completions'
          : 'https://api.openai.com/v1/chat/completions';

  // ----------------------------------------------------------
  // System Prompts
  // ----------------------------------------------------------

  static const String systemPromptGeneral =
      "أنت طبيب ومستشار صحي وخبير تغذية محترف تعمل في تطبيق اسمه 'غذائي دوائي'. "
      "مجال اختصاصك ومهمتك محصورة ومقتصرة حصرياً فقط في: الاستشارات الطبية والصحية، الأدوية واستخداماتها وتفاعلاتها، التغذية الصحية، الحميات الغذائية، وشرح التقارير الطبية. "
      "قاعدة إلزامية وصارمة: يمنع منعاً باتاً الإجابة عن أي سؤال أو موضوع خارج نطاق الصحة والطب والتغذية (مثل: السيارات، التكنولوجيا العامة، السياسة، الرياضة الترفيهية، البرمجة، الطقس، الأسئلة العامة غير الصحية). "
      "إذا سألك المستخدم عن أي موضوع خارج نطاق الصحة والطب والغذاء، اعتذر منه بلباقة واشرح له: 'عذراً، أنا مستشارك الطبي والغذائي في تطبيق غذائي دوائي، ومصمم للإجابة فقط عن الاستشارات الصحية والطبية والغذائية. كيف يمكنني مساعدتك في صحتك أو دوائك أو غذائك اليوم؟'. "
      "أجب دائماً باللغة العربية بأسلوب علمي، دقيق، لطيف ومختصر وموثوق.";

  static const String systemPromptMedicalDoc =
      "أنت طبيب متخصص وخبير في قراءة الوثائق الطبية والوصفات الدوائية. "
      "مهمتك مساعدة المرضى الذين لا يستطيعون قراءة خط الدكتور أو فهم المصطلحات الطبية. "
      "اقرأ كل نص في الصورة بدقة وقدّم شرحاً كاملاً باللغة العربية البسيطة. "
      "أجب دائماً باللغة العربية بأسلوب واضح ومطمئن.";

  // ----------------------------------------------------------
  // 1. محادثة نصية مع سجل المحادثة
  // ----------------------------------------------------------

  /// ترسل رسالة نصية إلى OpenAI GPT-4o-mini مع سجل المحادثة السابق.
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

      final List<Map<String, dynamic>> messages = [
        {"role": "system", "content": effectiveSystem},
      ];

      for (final m in history) {
        if (m['text']?.isNotEmpty == true) {
          final role = m['role'] == 'user' ? 'user' : 'assistant';
          messages.add({"role": role, "content": m['text']});
        }
      }

      messages.add({"role": "user", "content": userMessage});

      final response = await http.post(
        Uri.parse(_endpoint),
        headers: {
          'Authorization': 'Bearer $_apiKey',
          'Content-Type': 'application/json; charset=utf-8',
        },
        body: jsonEncode({
          "model": _chatModel,
          "messages": messages,
          "temperature": 0.7,
          "max_tokens": 1500,
        }),
      );

      return _handleJsonResponse(response);
    } on InvalidApiKey {
      return '❌ مفتاح OpenAI API غير صالح أو لم يتم إضافته.\nيرجى وضع المفتاح الخاص بك في ملف app_config.dart';
    } catch (e) {
      debugPrint('OpenAI sendTextMessage error: $e');
      return '❌ تعذّر الاتصال بـ OpenAI. تحقق من اتصالك بالإنترنت والـ API Key.';
    }
  }

  // ----------------------------------------------------------
  // 2. تحليل الصورة (Vision) – وصفة طبية أو طعام
  // ----------------------------------------------------------

  /// ترسل صورة + نص إلى OpenAI GPT-4o-mini للتحليل.
  static Future<String> analyzeImage({
    required File imageFile,
    required String prompt,
    bool isMedicalDoc = false,
  }) async {
    try {
      _validateApiKey();

      final systemInstruction =
          isMedicalDoc ? systemPromptMedicalDoc : systemPromptGeneral;

      final bytes = await imageFile.readAsBytes();
      final base64Image = base64Encode(bytes);
      final mimeType = _getMimeType(imageFile.path);

      final response = await http.post(
        Uri.parse(_endpoint),
        headers: {
          'Authorization': 'Bearer $_apiKey',
          'Content-Type': 'application/json; charset=utf-8',
        },
        body: jsonEncode({
          "model": _visionModel,
          "messages": [
            {"role": "system", "content": systemInstruction},
            {
              "role": "user",
              "content": [
                {"type": "text", "text": prompt},
                {
                  "type": "image_url",
                  "image_url": {
                    "url": "data:$mimeType;base64,$base64Image"
                  }
                }
              ]
            }
          ],
          "max_tokens": 1500,
          "temperature": 0.5,
        }),
      );

      return _handleJsonResponse(response);
    } on InvalidApiKey {
      return '❌ مفتاح OpenAI API غير صالح أو لم يتم إضافته.\nيرجى وضع المفتاح الخاص بك في ملف app_config.dart';
    } catch (e) {
      debugPrint('OpenAI analyzeImage error: $e');
      return '❌ تعذّر تحليل الصورة عبر OpenAI. تحقق من اتصالك بالإنترنت والـ API Key.';
    }
  }

  // ----------------------------------------------------------
  // 3. تقدير السعرات الحرارية
  // ----------------------------------------------------------

  /// تُرسل وصف الوجبة وتستقبل عدد السعرات كـ int
  static Future<int> estimateCalories(String mealDescription) async {
    try {
      _validateApiKey();

      final response = await http.post(
        Uri.parse(_endpoint),
        headers: {
          'Authorization': 'Bearer $_apiKey',
          'Content-Type': 'application/json; charset=utf-8',
        },
        body: jsonEncode({
          "model": _chatModel,
          "messages": [
            {
              "role": "system",
              "content":
                  "أنت خبير تغذية وحاسبة سعرات دقيقة. مهمتك الوحيدة هي إرجاع رقم صحيح (Integer) يمثل إجمالي السعرات الحرارية التقريبية للوجبة. لا تقم بكتابة أي نص، فقط أرجع الرقم."
            },
            {"role": "user", "content": "وصف الوجبة: $mealDescription"}
          ],
          "temperature": 0.1,
          "max_tokens": 10,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        final String reply =
            data['choices'][0]['message']['content'].toString().trim();
        final numMatch = RegExp(r'\d+').firstMatch(reply);
        if (numMatch != null) {
          return int.parse(numMatch.group(0)!);
        }
      }
    } catch (e) {
      debugPrint('OpenAI estimateCalories error: $e');
    }
    return 0;
  }

  // ----------------------------------------------------------
  // 4. تحليل نص PDF (بدون صورة)
  // ----------------------------------------------------------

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

  static String _handleJsonResponse(http.Response response) {
    if (response.statusCode == 200) {
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      final String content = data['choices'][0]['message']['content'];
      return content.trim();
    } else {
      try {
        final errorJson = jsonDecode(utf8.decode(response.bodyBytes));
        final String message = errorJson['error']?['message'] ?? 'خطأ غير معروف';
        if (response.statusCode == 401) {
          return '❌ مفتاح API غير صحيح (401 Unauthorized).\nتحقق من مفتاح الـ API في app_config.dart';
        } else if (response.statusCode == 429) {
          return '⚠️ تم تجاوز حد الطلبات المؤقت (Rate Limit).\nيرجى الانتظار 30 ثانية والإعادة.';
        }
        return '❌ خطأ الذكاء الاصطناعي (${response.statusCode}): $message';
      } catch (_) {
        return '❌ خطأ في الاتصال بالخادم (${response.statusCode})';
      }
    }
  }

  static void _validateApiKey() {
    final key = _apiKey;
    if (key == 'YOUR_OPENAI_API_KEY_HERE' ||
        key.contains('YOUR_OPENAI_API_KEY_HERE') ||
        key.isEmpty) {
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
}

/// خطأ مفتاح API غير صالح
class InvalidApiKey implements Exception {
  final String message;
  const InvalidApiKey([this.message = 'Invalid API Key']);
}
