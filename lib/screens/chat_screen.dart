import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:provider/provider.dart';
import 'package:hive/hive.dart';
import '../providers/health_provider.dart';
import '../services/openai_ai_service.dart';
import '../app_config.dart';
import '../widgets/custom_back_button.dart';
import '../theme/app_theme.dart';


class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

// وضع الصورة: طعام أو وثيقة طبية
enum _ImageMode { food, medicalDoc }

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ImagePicker _picker = ImagePicker();
  File? _selectedImage;
  File? _selectedPdf;
  String? _pdfText;
  _ImageMode _imageMode = _ImageMode.food;

  // قائمة المحادثة الكاملة
  final List<Map<String, String>> _conversationHistory = [];

  // الرسائل المعروضة على الشاشة
  List<Map<String, dynamic>> _messages = [];

  bool _isLoading = false;

  // ===== Hive: مفاتيح حفظ المحادثات =====
  static const String _hiveBoxName = 'settings';
  static const String _hiveChatKey = 'chat_history_openai';

  static const String _welcomeMessage =
      "مرحباً بك في 'غذائي دوائي'! 🌿\n"
      "أنا مساعدك الطبي الذكي مدعوماً بـ Groq AI (Llama 3.3 70B).\n\n"
      "يمكنني مساعدتك في:\n"
      "💊 الاستشارات حول الأدوية والتفاعلات الدوائية\n"
      "🍽️ تحليل وجباتك وحساب السعرات الحرارية\n"
      "📄 قراءة روشيتا الدواء والتقارير الطبية بدقة عالية\n"
      "💬 الإجابة على أسئلتك الصحية العامة\n\n"
      "كيف يمكنني مساعدتك اليوم؟";

  @override
  void initState() {
    super.initState();
    _loadChatHistory();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // ================================================================
  // Hive: تحميل وحفظ المحادثات
  // ================================================================

  void _loadChatHistory() {
    try {
      final box = Hive.box(_hiveBoxName);
      final saved = box.get(_hiveChatKey);
      if (saved != null && saved is String && saved.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(saved);
        final loaded =
            decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        setState(() {
          _messages = loaded;
        });
      } else {
        _messages = [
          {"role": "ai", "text": _welcomeMessage}
        ];
      }
    } catch (_) {
      _messages = [
        {"role": "ai", "text": _welcomeMessage}
      ];
    }
  }

  void _saveChatHistory() {
    try {
      final toSave = _messages.length > 50
          ? _messages.sublist(_messages.length - 50)
          : _messages;
      final cleaned = toSave
          .map((m) => {
                'role': m['role'],
                'text': m['text'] ?? '',
              })
          .toList();
      Hive.box(_hiveBoxName).put(_hiveChatKey, jsonEncode(cleaned));
    } catch (_) {}
  }

  void _clearChatHistory() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('مسح المحادثة',
            style: TextStyle(
                fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
        content: const Text('هل تريد حذف كل سجل المحادثة؟',
            style: TextStyle(fontFamily: 'Tajawal')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء')),
          TextButton(
            onPressed: () {
              setState(() {
                _messages = [
                  {"role": "ai", "text": _welcomeMessage}
                ];
                _conversationHistory.clear();
              });
              Hive.box(_hiveBoxName).delete(_hiveChatKey);
              Navigator.pop(ctx);
            },
            child: const Text('مسح', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  // ================================================================
  // اختيار الصور والملفات
  // ================================================================

  Future<void> _pickImage(ImageSource source,
      {_ImageMode mode = _ImageMode.food}) async {
    try {
      final pickedFile =
          await _picker.pickImage(source: source, imageQuality: 85);
      if (pickedFile != null) {
        setState(() {
          _selectedImage = File(pickedFile.path);
          _selectedPdf = null;
          _pdfText = null;
          _imageMode = mode;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر فتح الكاميرا/المعرض: $e')),
        );
      }
    }
  }

  Future<void> _pickPdf() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (result != null && result.files.single.path != null) {
        setState(() {
          _isLoading = true;
        });

        final file = File(result.files.single.path!);
        final bytes = await file.readAsBytes();

        final PdfDocument document = PdfDocument(inputBytes: bytes);
        final PdfTextExtractor extractor = PdfTextExtractor(document);
        final String text = extractor.extractText();
        document.dispose();

        setState(() {
          _selectedPdf = file;
          _pdfText = text;
          _selectedImage = null;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر قراءة ملف PDF: $e')),
        );
      }
    }
  }

  // ================================================================
  // إرسال الرسالة إلى OpenAI
  // ================================================================

  Future<void> _sendMessage() async {
    final userText = _messageController.text.trim();
    if (userText.isEmpty &&
        _selectedImage == null &&
        _selectedPdf == null) return;

    // التحقق من مفتاح API
    if (AppConfig.openaiApiKey == 'YOUR_OPENAI_API_KEY_HERE' ||
        AppConfig.openaiApiKey.contains('YOUR_OPENAI_API_KEY_HERE') ||
        AppConfig.openaiApiKey.isEmpty) {
      setState(() {
        _messages.add({
          "role": "ai",
          "text":
              "⚠️ يرجى إضافة مفتاح OpenAI API أولاً!\n\n"
              "📋 خطوات الحصول على المفتاح:\n"
              "1. اذهب إلى: platform.openai.com/api-keys\n"
              "2. سجّل دخول أو أنشئ حساباً\n"
              "3. اضغط 'Create new secret key'\n"
              "4. انسخ المفتاح وضعه في app_config.dart في المتغير openaiApiKey"
        });
      });
      return;
    }

    final imageToUpload = _selectedImage;
    final pdfToUpload = _selectedPdf;
    final extractedPdfText = _pdfText;

    // حقن السياق الصحي للمستخدم
    final health = Provider.of<HealthProvider>(context, listen: false);
    String patientContext = '';
    if (health.isProfileSetup) {
      patientContext =
          "\n\nمعلومات المريض الحالية (استخدمها لتقديم نصيحة مخصصة ودقيقة):\n"
          "- الهدف: ${health.goal}\n"
          "- الحالة الرئيسية: ${health.condition}\n"
          "- أمراض أخرى: ${health.otherCondition}\n"
          "- الأعراض: ${health.symptoms.join('، ')}\n"
          "- مسببات الألم: ${health.triggers.join('، ')}\n"
          "- الأدوية: ${health.medications}\n";
    }

    // إضافة رسالة المستخدم للعرض
    setState(() {
      _messages.add({
        "role": "user",
        "text": pdfToUpload != null
            ? "📎 مرفق: ${pdfToUpload.path.split(RegExp(r'[/\\]')).last}\n$userText"
            : userText,
        "imagePath": imageToUpload?.path,
      });
      _isLoading = true;
      _selectedImage = null;
      _selectedPdf = null;
      _pdfText = null;
    });
    _messageController.clear();
    _scrollToBottom();

    try {
      String aiResponse;

      if (imageToUpload != null) {
        // ======= تحليل الصورة =======
        final isMedical = _imageMode == _ImageMode.medicalDoc;
        final String autoPrompt = isMedical
            ? """اقرأ هذه الوثيقة الطبية بعناية وأجب بالعربية البسيطة:

1. 📋 ما نوع هذه الوثيقة (روشيتا / تحليل / تقرير / أشعة)؟
2. 💊 اقرأ جميع أسماء الأدوية أو الفحوصات المذكورة بدقة.
3. 📖 اشرح كل دواء أو نتيجة بكلمات بسيطة يفهمها أي شخص:
   - ما وظيفة هذا الدواء؟
   - كيف يُؤخذ (الجرعة والوقت)؟
   - هل هناك تحذيرات مهمة؟
4. ⚠️ هل هناك أي شيء يستدعي الانتباه أو مراجعة الطبيب؟
5. 🤝 طمّن المريض وأخبره إن كانت الوصفة/النتائج طبيعية أم لا.
تذكر: استخدم لغة عربية بسيطة ومطمئنة."""
            : """حلل هذه الوجبة بدقة وأجب بالعربية:
1. 🍽️ ما هي هذه الوجبة ومكوناتها الرئيسية؟
2. 🔥 السعرات التقريبية لكل مكون منفصلاً؟
3. 📊 إجمالي السعرات للطبق كاملاً؟
4. 👍👎 هل تناسب وضعي الصحي المذكور؟""";

        aiResponse = await OpenAiService.analyzeImage(
          imageFile: imageToUpload,
          prompt: userText.isEmpty ? autoPrompt : userText,
          isMedicalDoc: isMedical,
        );

        _conversationHistory.add({
          'role': 'user',
          'text':
              '[${isMedical ? 'وثيقة طبية' : 'صورة طعام'}] $userText'.trim(),
        });
      } else if (extractedPdfText != null) {
        // ======= تحليل PDF =======
        if (extractedPdfText.trim().isEmpty) {
          if (mounted) {
            setState(() {
              _isLoading = false;
              _messages.add({
                "role": "ai",
                "text":
                    "📷 يبدو أن ملف PDF هذا يحتوي على صور مسحوقة (Scanned) وليس نصاً قابلاً للقراءة.\n\n"
                    "لحل هذا:\n📸 التقط صورة للوثيقة باستخدام زر '📎 إضافة مرفق' ثم 'وثيقة طبية' وسأقرأها لك!"
              });
            });
            _scrollToBottom();
          }
          return;
        }

        aiResponse = await OpenAiService.analyzePdfText(
          extractedText: extractedPdfText,
          additionalQuestion: userText,
        );

        _conversationHistory.add({
          'role': 'user',
          'text': '[وثيقة PDF] $userText'.trim(),
        });
      } else {
        // ======= رسالة نصية عادية =======
        aiResponse = await OpenAiService.sendTextMessage(
          userMessage: userText,
          history: _conversationHistory,
          patientContext: patientContext.isEmpty ? null : patientContext,
        );

        _conversationHistory.add({'role': 'user', 'text': userText});
      }

      // إضافة رد الذكاء الاصطناعي لسجل المحادثة
      _conversationHistory.add({'role': 'assistant', 'text': aiResponse});

      if (mounted) {
        setState(() {
          _isLoading = false;
          _messages.add({"role": "ai", "text": aiResponse});
        });
        _saveChatHistory();
        _scrollToBottom();
      }
    } catch (e) {
      _handleError('تعذّر الاتصال بالخادم. تحقق من اتصالك بالإنترنت.');
      debugPrint('OpenAI error: $e');
    }
  }

  void _handleError(String msg) {
    if (mounted) {
      setState(() {
        _isLoading = false;
        _messages.add({"role": "ai", "text": "❌ $msg"});
      });
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 150), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // ================================================================
  // Build
  // ================================================================

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        leading: const CustomBackButton(),
        title: const Row(
          children: [
            CircleAvatar(
              backgroundColor: Colors.white,
              radius: 18,
              child: Icon(Icons.auto_awesome_rounded,
                  color: AppColors.primary, size: 20),
            ),
            SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('المستشار الطبي',
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        fontFamily: 'Tajawal')),
                Text('ChatGPT (GPT-4o) • متصل الآن',
                    style: TextStyle(
                        fontSize: 11,
                        color: Colors.white70,
                        fontFamily: 'Tajawal')),
              ],
            ),
          ],
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 2,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded),
            tooltip: 'مسح المحادثة',
            onPressed: _clearChatHistory,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(15),
              itemCount: _messages.length + (_isLoading ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == _messages.length && _isLoading) {
                  return _buildLoadingBubble();
                }
                final msg = _messages[index];
                final isUser = msg["role"] == "user";
                return _buildChatBubble(
                    msg, isUser, AppColors.primary, isDark);
              },
            ),
          ),
          _buildInputBar(isDark),
        ],
      ),
    );
  }

  // ================================================================
  // Input Bar
  // ================================================================

  Widget _buildInputBar(bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 10,
              offset: const Offset(0, -5))
        ],
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_selectedImage != null || _selectedPdf != null)
              _buildAttachmentPreview(),
            Row(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: PopupMenuButton<String>(
                    icon: const Icon(Icons.attach_file_rounded,
                        color: AppColors.primary),
                    tooltip: 'إضافة مرفق (صورة أو وثيقة PDF)',
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15)),
                    onSelected: (value) {
                      if (value == 'camera') {
                        _pickImage(ImageSource.camera,
                            mode: _ImageMode.medicalDoc);
                      } else if (value == 'gallery') {
                        _pickImage(ImageSource.gallery,
                            mode: _ImageMode.medicalDoc);
                      } else if (value == 'food_camera') {
                        _pickImage(ImageSource.camera,
                            mode: _ImageMode.food);
                      } else if (value == 'food_gallery') {
                        _pickImage(ImageSource.gallery,
                            mode: _ImageMode.food);
                      } else if (value == 'pdf') {
                        _pickPdf();
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'camera',
                        child: Row(children: [
                          Icon(Icons.camera_alt_rounded,
                              color: AppColors.primary),
                          SizedBox(width: 10),
                          Text('التقاط وثيقة طبية',
                              style: TextStyle(fontFamily: 'Tajawal'))
                        ]),
                      ),
                      const PopupMenuItem(
                        value: 'gallery',
                        child: Row(children: [
                          Icon(Icons.photo_library_rounded,
                              color: AppColors.primary),
                          SizedBox(width: 10),
                          Text('وثيقة من المعرض',
                              style: TextStyle(fontFamily: 'Tajawal'))
                        ]),
                      ),
                      const PopupMenuItem(
                        value: 'food_camera',
                        child: Row(children: [
                          Icon(Icons.restaurant_rounded,
                              color: Colors.orange),
                          SizedBox(width: 10),
                          Text('التقاط صورة طعام',
                              style: TextStyle(fontFamily: 'Tajawal'))
                        ]),
                      ),
                      const PopupMenuItem(
                        value: 'food_gallery',
                        child: Row(children: [
                          Icon(Icons.fastfood_rounded,
                              color: Colors.orange),
                          SizedBox(width: 10),
                          Text('صورة طعام من المعرض',
                              style: TextStyle(fontFamily: 'Tajawal'))
                        ]),
                      ),
                      const PopupMenuItem(
                        value: 'pdf',
                        child: Row(children: [
                          Icon(Icons.picture_as_pdf_rounded,
                              color: Colors.red),
                          SizedBox(width: 10),
                          Text('مستند PDF',
                              style: TextStyle(fontFamily: 'Tajawal'))
                        ]),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    maxLines: null,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _sendMessage(),
                    decoration: InputDecoration(
                      hintText: 'اكتب سؤالك هنا...',
                      hintStyle:
                          TextStyle(color: Colors.grey[400], fontSize: 14),
                      filled: true,
                      fillColor: isDark
                          ? const Color(0xFF2A2A2A)
                          : Colors.grey[100],
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(30),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: _isLoading ? null : _sendMessage,
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color:
                          _isLoading ? Colors.grey : AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.send_rounded,
                        color: Colors.white, size: 22),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAttachmentPreview() {
    return Stack(
      children: [
        if (_selectedImage != null)
          Container(
            margin: const EdgeInsets.only(bottom: 10, right: 10),
            height: 100,
            width: 100,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              image: DecorationImage(
                image: FileImage(_selectedImage!),
                fit: BoxFit.cover,
              ),
            ),
            child: _imageMode == _ImageMode.medicalDoc
                ? Positioned(
                    bottom: 4,
                    left: 4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text('وثيقة طبية',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontFamily: 'Tajawal')),
                    ),
                  )
                : null,
          )
        else if (_selectedPdf != null)
          Container(
            margin: const EdgeInsets.only(bottom: 10, right: 10),
            padding:
                const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.1),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: Colors.red.withOpacity(0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.picture_as_pdf, color: Colors.red),
                const SizedBox(width: 8),
                Flexible(
                    child: Text(
                        _selectedPdf!.path
                            .split(RegExp(r'[/\\]'))
                            .last,
                        style: const TextStyle(
                            color: Colors.red,
                            fontFamily: 'Tajawal',
                            fontWeight: FontWeight.bold),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis)),
                const SizedBox(width: 25),
              ],
            ),
          ),
        Positioned(
          top: -5,
          left: _selectedImage != null ? 60 : 0,
          child: IconButton(
            icon:
                const Icon(Icons.cancel, color: Colors.red, size: 28),
            onPressed: () => setState(() {
              _selectedImage = null;
              _selectedPdf = null;
              _pdfText = null;
            }),
          ),
        ),
      ],
    );
  }

  Widget _buildChatBubble(Map<String, dynamic> msg, bool isUser,
      Color primaryColor, bool isDark) {
    final text = msg["text"] as String?;
    final imagePath = msg["imagePath"] as String?;

    return Align(
      alignment: isUser ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        margin: EdgeInsets.only(
            bottom: 12, left: isUser ? 50 : 0, right: isUser ? 0 : 50),
        padding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: isUser
              ? primaryColor
              : (isDark ? const Color(0xFF2A2A2A) : Colors.white),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: isUser
                ? const Radius.circular(0)
                : const Radius.circular(18),
            bottomRight: isUser
                ? const Radius.circular(18)
                : const Radius.circular(0),
          ),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.07),
                blurRadius: 6,
                offset: const Offset(0, 3))
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (imagePath != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.file(File(imagePath),
                      width: 180, height: 180, fit: BoxFit.cover),
                ),
              ),
            if (text != null && text.isNotEmpty)
              Text(
                text,
                style: TextStyle(
                  color: isUser
                      ? Colors.white
                      : (isDark ? Colors.white : Colors.black87),
                  fontSize: 15,
                  height: 1.6,
                  fontFamily: 'Tajawal',
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingBubble() {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12, right: 50),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(18),
            bottomRight: Radius.circular(18),
          ),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: AppColors.primary)),
            SizedBox(width: 10),
            Text("ChatGPT يفكر...",
                style: TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                    fontFamily: 'Tajawal')),
          ],
        ),
      ),
    );
  }
}