import './openai_ai_service.dart';

/// خدمة تقدير السعرات بالذكاء الاصطناعي
/// تستخدم OpenAI (GPT-4o-mini) عبر OpenAiService
class AICalorieService {
  /// تقوم هذه الدالة بإرسال وصف الوجبة للذكاء الاصطناعي وتستقبل عدد السعرات التقريبي
  static const String _groqApiKey = 'YOUR_GROQ_API_KEY_HERE';
  static Future<int> estimateCalories(String mealDescription) {
    return OpenAiService.estimateCalories(mealDescription);
  }
}
