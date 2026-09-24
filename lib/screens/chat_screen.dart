import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:provider/provider.dart';
import '../providers/health_provider.dart';
import '../services/openai_ai_service.dart';
import '../services/chat_history_service.dart';
import '../models/chat_session.dart';
import '../widgets/custom_back_button.dart';
import '../theme/app_theme.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

enum _ImageMode { food, medicalDoc }

class _ChatScreenState extends State<ChatScreen> with TickerProviderStateMixin {
  final TextEditingController _messageController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ImagePicker _picker = ImagePicker();

  File? _selectedImage;
  File? _selectedPdf;
  String? _pdfText;
  _ImageMode _imageMode = _ImageMode.food;

  bool _isLoading = false;
  bool _isSavedToHive = false;
  String _searchQuery = '';

  late ChatSession _currentSession;
  List<ChatSession> _allSessions = [];
  List<ChatSession> _filteredSessions = [];

  // 💬 رسالة الترحيب الرئيسية
  static const String _welcomeMessage =
      "مرحباً بك في 'غذائي دوائي'! 🌿\n"
      "أنا مساعدك الطبي والغذائي الذكي.\n\n"
      "يمكنني مساعدتك في:\n"
      "💊 الاستشارات حول الأدوية والتفاعلات الدوائية\n"
      "🍽️ تحليل وجباتك وحساب السعرات الحرارية\n"
      "📄 قراءة روشيتا الدواء والتقارير الطبية بدقة عالية\n"
      "💬 الإجابة على استفساراتك الصحية والغذائية\n\n"
      "⚠️ ملاحظة: أنا مخصص فقط للموضوعات الطبية والصحية والغذائية.\n\n"
      "كيف يمكنني مساعدتك اليوم؟";

  @override
  void initState() {
    super.initState();
    _startNewSession();
    _loadAllSessions();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _messageController.dispose();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // ================================================================
  // إدارة المحادثات والجلسات (Sessions Management)
  // ================================================================

  /// بدء محادثة جديدة خالية
  void _startNewSession() {
    setState(() {
      _currentSession = ChatSession.createNew(welcomeMessage: _welcomeMessage);
      _isSavedToHive = false;
      _selectedImage = null;
      _selectedPdf = null;
      _pdfText = null;
    });
  }

  /// تحميل كل المحادثات المحفوظة من Hive
  Future<void> _loadAllSessions() async {
    final sessions = await ChatHistoryService.getAllSessions();
    if (mounted) {
      setState(() {
        _allSessions = sessions;
        _filteredSessions = sessions;
      });
    }
  }

  /// معالجة تغيير نص البحث
  void _onSearchChanged() {
    final query = _searchController.text.trim();
    setState(() {
      _searchQuery = query;
      if (query.isEmpty) {
        _filteredSessions = _allSessions;
      } else {
        final lower = query.toLowerCase();
        _filteredSessions = _allSessions.where((s) {
          return s.title.toLowerCase().contains(lower) ||
              s.lastMessagePreview.toLowerCase().contains(lower) ||
              s.tags.any((t) => t.toLowerCase().contains(lower));
        }).toList();
      }
    });
  }

  /// اختيار محادثة قديمة من القائمة الجانبية
  void _selectSession(ChatSession session) {
    setState(() {
      _currentSession = session;
      _isSavedToHive = true;
      _selectedImage = null;
      _selectedPdf = null;
      _pdfText = null;
    });
    Navigator.pop(context);
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
  }

  /// تثبيت/إلغاء تثبيت محادثة
  Future<void> _togglePin(ChatSession session) async {
    await ChatHistoryService.togglePin(session.id);
    await _loadAllSessions();
  }

  /// حذف محادثة معينة
  Future<void> _deleteSession(ChatSession session) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('حذف المحادثة',
            style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
        content: Text('هل أنت متأكد من حذف "${session.title}"؟',
            style: const TextStyle(fontFamily: 'Tajawal')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء', style: TextStyle(fontFamily: 'Tajawal'))),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف', style: TextStyle(color: Colors.red, fontFamily: 'Tajawal')),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await ChatHistoryService.deleteSession(session.id);
      if (session.id == _currentSession.id) _startNewSession();
      await _loadAllSessions();
    }
  }

  /// مسح كافة المحادثات
  Future<void> _clearAllSessions() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('مسح السجل',
            style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
        content: const Text(
            'هل تريد حذف جميع المحادثات؟\nستبقى المحادثات المثبتة 📌',
            style: TextStyle(fontFamily: 'Tajawal')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء', style: TextStyle(fontFamily: 'Tajawal'))),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('مسح', style: TextStyle(color: Colors.red, fontFamily: 'Tajawal')),
          ),
        ],
      ),
    );

    if (confirm == true) {
      // 🔒 الاحتفاظ بالمحادثات المثبتة عند المسح
      await ChatHistoryService.clearAllSessions(keepPinned: true);
      _startNewSession();
      await _loadAllSessions();
      if (mounted && Navigator.canPop(context)) Navigator.pop(context);
    }
  }

  /// تصدير المحادثة الحالية كنص
  Future<void> _exportCurrentSession() async {
    if (_currentSession.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('لا توجد رسائل للتصدير', style: TextStyle(fontFamily: 'Tajawal')),
        ),
      );
      return;
    }
    final text = ChatHistoryService.exportSessionAsText(_currentSession);
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ تم نسخ المحادثة إلى الحافظة', style: TextStyle(fontFamily: 'Tajawal')),
          backgroundColor: AppColors.primary,
        ),
      );
    }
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
          SnackBar(content: Text('تعذر فتح الكاميرا/المعرض: $e',
              style: const TextStyle(fontFamily: 'Tajawal'))),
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
        setState(() => _isLoading = true);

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
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر قراءة ملف PDF: $e',
              style: const TextStyle(fontFamily: 'Tajawal'))),
        );
      }
    }
  }

  // ================================================================
  // إرسال الرسالة إلى Groq AI
  // ================================================================

  Future<void> _sendMessage() async {
    final userText = _messageController.text.trim();
    if (userText.isEmpty && _selectedImage == null && _selectedPdf == null) return;

    final imageToUpload = _selectedImage;
    final pdfToUpload = _selectedPdf;
    final extractedPdfText = _pdfText;

    // 🏷️ توليد العنوان من أول رسالة
    if (!_isSavedToHive) {
      String promptTitle = userText;
      if (promptTitle.isEmpty) {
        if (imageToUpload != null) {
          promptTitle = _imageMode == _ImageMode.medicalDoc
              ? 'تحليل وثيقة طبية'
              : 'تحليل وجبة طعام';
        } else if (pdfToUpload != null) {
          promptTitle = 'تحليل مستند PDF';
        }
      }
      _currentSession.updateTitleFromFirstUserMessage(promptTitle);
      _isSavedToHive = true;
    }

    // 📊 تحديث نوع الجلسة
    _currentSession.updateSessionType(
      hasImage: imageToUpload != null,
      hasPdf: pdfToUpload != null,
    );

    // 🩺 حقن السياق الصحي للمستخدم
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

    // ➕ إضافة رسالة المستخدم للعرض
    setState(() {
      _currentSession.messages.add({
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
        // ======= 🖼️ تحليل الصورة =======
        final isMedical = _imageMode == _ImageMode.medicalDoc;
        final String autoPrompt = isMedical
            ? """اقرأ هذه الوثيقة الطبية بعناية وأجب بالعربية البسيطة:

1. 📋 ما نوع هذه الوثيقة (روشيتا / تحليل / تقرير / أشعة)؟
2. 💊 اقرأ جميع أسماء الأدوية أو الفحوصات المذكورة بدقة.
3. 📖 اشرح كل دواء أو نتيجة بكلمات بسيطة:
   - ما وظيفة هذا الدواء؟
   - كيف يُؤخذ (الجرعة والوقت)؟
   - هل هناك تحذيرات مهمة؟
4. ⚠️ هل هناك أي شيء يستدعي الانتباه؟
5. 🤝 طمّن المريض وأخبره إن كانت النتائج طبيعية.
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

        _currentSession.conversationHistory.add({
          'role': 'user',
          'text': '[${isMedical ? 'وثيقة طبية' : 'صورة طعام'}] $userText'.trim(),
        });
      } else if (extractedPdfText != null) {
        // ======= 📄 تحليل PDF =======
        if (extractedPdfText.trim().isEmpty) {
          if (mounted) {
            setState(() {
              _isLoading = false;
              _currentSession.messages.add({
                "role": "ai",
                "text": "📷 يبدو أن ملف PDF يحتوي على صور مسحوقة (Scanned) وليس نصاً قابلاً للقراءة.\n\n"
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

        _currentSession.conversationHistory.add({
          'role': 'user',
          'text': '[وثيقة PDF] $userText'.trim(),
        });
      } else {
        // ======= 💬 رسالة نصية عادية =======
        aiResponse = await OpenAiService.sendTextMessage(
          userMessage: userText,
          history: _currentSession.conversationHistory,
          patientContext: patientContext.isEmpty ? null : patientContext,
        );

        _currentSession.conversationHistory
            .add({'role': 'user', 'text': userText});
      }

      // ✅ إضافة رد الذكاء الاصطناعي وتحديث المعاينة
      _currentSession.conversationHistory
          .add({'role': 'assistant', 'text': aiResponse});

      if (mounted) {
        setState(() {
          _isLoading = false;
          _currentSession.messages.add({"role": "ai", "text": aiResponse});
          _currentSession.updatedAt = DateTime.now();
          // 📝 تحديث معاينة آخر رسالة للقائمة الجانبية
          _currentSession.updateLastMessagePreview(aiResponse);
        });

        await ChatHistoryService.saveSession(_currentSession);
        await _loadAllSessions();
        _scrollToBottom();
      }
    } catch (e) {
      _handleError(
        'تعذّر الاتصال بالخادم. تحقق من اتصالك بالإنترنت.',
        retryAction: _sendMessage,
      );
      debugPrint('Groq AI error: $e');
    }
  }

  void _handleError(String msg, {VoidCallback? retryAction}) {
    if (mounted) {
      setState(() {
        _isLoading = false;
        _currentSession.messages.add({
          "role": "ai",
          "text": "❌ $msg",
          "isError": true,
          if (retryAction != null) "hasRetry": true,
        });
      });
      _scrollToBottom();

      // ⚡ عرض SnackBar مع زر Retry
      if (retryAction != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg,
                style: const TextStyle(fontFamily: 'Tajawal', fontSize: 13)),
            backgroundColor: Colors.red[700],
            duration: const Duration(seconds: 6),
            action: SnackBarAction(
              label: '🔄 إعادة المحاولة',
              textColor: Colors.white,
              onPressed: () {
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
                retryAction();
              },
            ),
          ),
        );
      }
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

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final sessionDate = DateTime(dt.year, dt.month, dt.day);

    final hour = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
    final period = dt.hour >= 12 ? 'م' : 'ص';
    final timeStr =
        '${hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')} $period';

    if (sessionDate == today) {
      return 'اليوم $timeStr';
    } else if (sessionDate == today.subtract(const Duration(days: 1))) {
      return 'الأمس $timeStr';
    } else {
      return '${dt.day}/${dt.month}/${dt.year} $timeStr';
    }
  }

  /// أيقونة نوع الجلسة
  IconData _sessionTypeIcon(SessionType type) {
    switch (type) {
      case SessionType.image:
        return Icons.image_rounded;
      case SessionType.pdf:
        return Icons.picture_as_pdf_rounded;
      case SessionType.mixed:
        return Icons.auto_awesome_rounded;
      case SessionType.text:
        return Icons.chat_bubble_outline_rounded;
    }
  }

  // ================================================================
  // Build & Layout
  // ================================================================

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      drawer: _buildHistoryDrawer(context, isDark),
      appBar: AppBar(
        leading: const CustomBackButton(),
        titleSpacing: 0,
        title: const Row(
          children: [
            CircleAvatar(
              backgroundColor: Colors.white,
              radius: 16,
              child: Icon(Icons.auto_awesome_rounded,
                  color: AppColors.primary, size: 18),
            ),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'المستشار الطبي',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                  fontFamily: 'Tajawal',
                ),
              ),
            ),
          ],
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 2,
        actions: [
          // زر تصدير المحادثة
          IconButton(
            icon: const Icon(Icons.share_outlined),
            tooltip: 'تصدير المحادثة',
            onPressed: _exportCurrentSession,
          ),
          IconButton(
            icon: const Icon(Icons.add_comment_outlined),
            tooltip: 'محادثة جديدة',
            onPressed: _startNewSession,
          ),
          Builder(
            builder: (ctx) => IconButton(
              icon: _buildTwoLinesIcon(),
              tooltip: 'محادثاتك القديمة',
              onPressed: () => Scaffold.of(ctx).openDrawer(),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(15),
              itemCount:
                  _currentSession.messages.length + (_isLoading ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == _currentSession.messages.length && _isLoading) {
                  return _buildLoadingBubble();
                }
                final msg = _currentSession.messages[index];
                final isUser = msg["role"] == "user";
                return _buildChatBubble(msg, isUser, AppColors.primary, isDark);
              },
            ),
          ),
          if (_currentSession.messages.length <= 1)
            _buildFloatingSuggestedQuestions(isDark),
          _buildInputBar(isDark),
        ],
      ),
    );
  }

  /// أيقونة خطين (خط طويل فوقه وخط قصير تحته) لمحادثاتك القديمة
  Widget _buildTwoLinesIcon({Color color = Colors.white}) {
    return SizedBox(
      width: 24,
      height: 24,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 18,
            height: 2.5,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 4.5),
          Container(
            width: 12,
            height: 2.5,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }

  // أسئلة مقترحة عائمة يميناً ويساراً تطفو فوق حقل الكتابة
  final List<Map<String, String>> _suggestedQuestions = const [
    {
      'icon': '💊',
      'question': 'هل هناك تداخل بين البندول والمضادات الحيوية؟'
    },
    {
      'icon': '🍽️',
      'question': 'أعطني خطة وجبات صحية لمرضى السكري'
    },
    {
      'icon': '🩺',
      'question': 'ما هي الأطعمة المناسبة لتهدئة القولون العصبي؟'
    },
    {
      'icon': '📄',
      'question': 'كيف يمكنني قراءة الروشتة أو التقرير الطبي بدقة؟'
    },
    {
      'icon': '🍏',
      'question': 'ما هي أفضل البدائل الصحية للسكر والزيوت المهدرجة؟'
    },
    {
      'icon': '💧',
      'question': 'كم كمية الماء اليومية المناسبة لجسمي؟'
    },
    {
      'icon': '🩸',
      'question': 'ما هي أهم النصائح لخفض ضغط الدم المرتفع؟'
    },
  ];

  Widget _buildFloatingSuggestedQuestions(bool isDark) {
    return Container(
      height: 42,
      margin: const EdgeInsets.only(bottom: 6),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        itemCount: _suggestedQuestions.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final item = _suggestedQuestions[index];
          return Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                _messageController.text = item['question']!;
                _sendMessage();
              },
              borderRadius: BorderRadius.circular(24),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF232D29) : Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.35),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color:
                          Colors.black.withValues(alpha: isDark ? 0.3 : 0.06),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      item['icon']!,
                      style: const TextStyle(fontSize: 14),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      item['question']!,
                      style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white : const Color(0xFF1E2E28),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      Icons.arrow_upward_rounded,
                      size: 14,
                      color: isDark ? Colors.white70 : AppColors.primary,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ================================================================
  // Drawer (القائمة الجانبية لسجل المحادثات)
  // ================================================================

  Widget _buildHistoryDrawer(BuildContext context, bool isDark) {
    return Drawer(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      child: Column(
        children: [
          // --- Header ---
          DrawerHeader(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.primary, Color(0xFF007A5E)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
            ),
            child: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: Colors.white,
                        radius: 20,
                        child: Icon(Icons.auto_awesome_rounded,
                            color: AppColors.primary, size: 24),
                      ),
                      SizedBox(width: 12),
                      Text(
                        'سجل المحادثات',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Tajawal',
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _startNewSession();
                      },
                      icon: const Icon(Icons.add_rounded, color: AppColors.primary),
                      label: const Text(
                        'محادثة جديدة',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Tajawal',
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // --- شريط البحث ---
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
            child: TextField(
              controller: _searchController,
              style: const TextStyle(fontFamily: 'Tajawal', fontSize: 14),
              decoration: InputDecoration(
                hintText: 'بحث في المحادثات...',
                hintStyle: TextStyle(
                    color: Colors.grey[400],
                    fontFamily: 'Tajawal',
                    fontSize: 13),
                prefixIcon:
                    const Icon(Icons.search_rounded, color: AppColors.primary),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        onPressed: () {
                          _searchController.clear();
                        },
                      )
                    : null,
                filled: true,
                fillColor: isDark
                    ? const Color(0xFF2A2A2A)
                    : Colors.grey[100],
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          // --- إحصائيات وزر المسح ---
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _searchQuery.isNotEmpty
                      ? 'نتائج: ${_filteredSessions.length}'
                      : 'المحادثات (${_allSessions.length})',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.grey[400] : Colors.grey[700],
                    fontFamily: 'Tajawal',
                  ),
                ),
                if (_allSessions.isNotEmpty)
                  TextButton(
                    onPressed: _clearAllSessions,
                    child: const Text(
                      'مسح الكل',
                      style: TextStyle(
                          fontSize: 12,
                          color: Colors.redAccent,
                          fontFamily: 'Tajawal'),
                    ),
                  ),
              ],
            ),
          ),
          const Divider(height: 1),

          // --- قائمة المحادثات ---
          Expanded(
            child: _filteredSessions.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _searchQuery.isNotEmpty
                              ? Icons.search_off_rounded
                              : Icons.chat_bubble_outline_rounded,
                          size: 48,
                          color: isDark ? Colors.grey[700] : Colors.grey[300],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _searchQuery.isNotEmpty
                              ? 'لا توجد نتائج للبحث'
                              : 'لا توجد محادثات محفوظة',
                          style: TextStyle(
                            color: isDark ? Colors.grey[500] : Colors.grey[600],
                            fontFamily: 'Tajawal',
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: _filteredSessions.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1, indent: 16, endIndent: 16),
                    itemBuilder: (context, index) {
                      final session = _filteredSessions[index];
                      final isSelected = session.id == _currentSession.id;

                      return Container(
                        margin: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 2),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primary.withOpacity(0.12)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 2),
                          leading: CircleAvatar(
                            backgroundColor: isSelected
                                ? AppColors.primary
                                : session.isPinned
                                    ? AppColors.primary.withOpacity(0.15)
                                    : (isDark
                                        ? const Color(0xFF2A2A2A)
                                        : Colors.grey[200]),
                            radius: 18,
                            child: Icon(
                              _sessionTypeIcon(session.sessionType),
                              color: isSelected
                                  ? Colors.white
                                  : session.isPinned
                                      ? AppColors.primary
                                      : (isDark
                                          ? Colors.grey[300]
                                          : Colors.grey[700]),
                              size: 16,
                            ),
                          ),
                          title: Row(
                            children: [
                              if (session.isPinned)
                                const Padding(
                                  padding: EdgeInsets.only(left: 4),
                                  child: Icon(Icons.push_pin_rounded,
                                      size: 12, color: AppColors.primary),
                                ),
                              Expanded(
                                child: Text(
                                  session.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'Tajawal',
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                    fontSize: 13,
                                    color: isDark ? Colors.white : Colors.black87,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (session.lastMessagePreview.isNotEmpty)
                                Text(
                                  session.lastMessagePreview,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'Tajawal',
                                    fontSize: 11,
                                    color: isDark
                                        ? Colors.grey[500]
                                        : Colors.grey[500],
                                  ),
                                ),
                              Text(
                                '${_formatDate(session.updatedAt)} • ${session.messageCount} رسالة',
                                style: TextStyle(
                                  fontFamily: 'Tajawal',
                                  fontSize: 10,
                                  color: isDark
                                      ? Colors.grey[600]
                                      : Colors.grey[500],
                                ),
                              ),
                            ],
                          ),
                          trailing: PopupMenuButton<String>(
                            icon: const Icon(Icons.more_vert_rounded,
                                size: 18, color: Colors.grey),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                            onSelected: (value) {
                              if (value == 'pin') {
                                _togglePin(session);
                              } else if (value == 'delete') {
                                _deleteSession(session);
                              }
                            },
                            itemBuilder: (_) => [
                              PopupMenuItem(
                                value: 'pin',
                                child: Row(children: [
                                  Icon(
                                    session.isPinned
                                        ? Icons.push_pin_outlined
                                        : Icons.push_pin_rounded,
                                    size: 18,
                                    color: AppColors.primary,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    session.isPinned
                                        ? 'إلغاء التثبيت'
                                        : 'تثبيت',
                                    style: const TextStyle(fontFamily: 'Tajawal'),
                                  ),
                                ]),
                              ),
                              const PopupMenuItem(
                                value: 'delete',
                                child: Row(children: [
                                  Icon(Icons.delete_outline_rounded,
                                      size: 18, color: Colors.redAccent),
                                  SizedBox(width: 8),
                                  Text('حذف',
                                      style: TextStyle(
                                          fontFamily: 'Tajawal',
                                          color: Colors.redAccent)),
                                ]),
                              ),
                            ],
                          ),
                          onTap: () => _selectSession(session),
                        ),
                      );
                    },
                  ),
          ),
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
                // زر إضافة مرفق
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
                        _pickImage(ImageSource.camera, mode: _ImageMode.food);
                      } else if (value == 'food_gallery') {
                        _pickImage(ImageSource.gallery, mode: _ImageMode.food);
                      } else if (value == 'pdf') {
                        _pickPdf();
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'camera',
                        child: Row(children: [
                          Icon(Icons.camera_alt_rounded, color: AppColors.primary),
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
                          Icon(Icons.restaurant_rounded, color: Colors.orange),
                          SizedBox(width: 10),
                          Text('التقاط صورة طعام',
                              style: TextStyle(fontFamily: 'Tajawal'))
                        ]),
                      ),
                      const PopupMenuItem(
                        value: 'food_gallery',
                        child: Row(children: [
                          Icon(Icons.fastfood_rounded, color: Colors.orange),
                          SizedBox(width: 10),
                          Text('صورة طعام من المعرض',
                              style: TextStyle(fontFamily: 'Tajawal'))
                        ]),
                      ),
                      const PopupMenuItem(
                        value: 'pdf',
                        child: Row(children: [
                          Icon(Icons.picture_as_pdf_rounded, color: Colors.red),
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
                    style: const TextStyle(fontFamily: 'Tajawal', fontSize: 15),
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
                      color: _isLoading ? Colors.grey : AppColors.primary,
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
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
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
                    _selectedPdf!.path.split(RegExp(r'[/\\]')).last,
                    style: const TextStyle(
                        color: Colors.red,
                        fontFamily: 'Tajawal',
                        fontWeight: FontWeight.bold),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 25),
              ],
            ),
          ),
        Positioned(
          top: -5,
          left: _selectedImage != null ? 60 : 0,
          child: IconButton(
            icon: const Icon(Icons.cancel, color: Colors.red, size: 28),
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
      // ✅ تصحيح: RTL — رسائل المستخدم على اليمين، الـ AI على اليسار
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        // نسخ نص الرسالة عند الضغط المطوّل
        onLongPress: () {
          if (text != null && text.isNotEmpty) {
            Clipboard.setData(ClipboardData(text: text));
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('تم نسخ الرسالة 📋',
                    style: TextStyle(fontFamily: 'Tajawal')),
                duration: Duration(seconds: 1),
                backgroundColor: AppColors.primary,
              ),
            );
          }
        },
        child: Container(
          margin: EdgeInsets.only(
              bottom: 12,
              right: isUser ? 0 : 50,
              left: isUser ? 50 : 0),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          decoration: BoxDecoration(
            color: isUser
                ? primaryColor
                : (isDark ? const Color(0xFF2A2A2A) : Colors.white),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: isUser
                  ? const Radius.circular(18)
                  : const Radius.circular(0),
              bottomRight: isUser
                  ? const Radius.circular(0)
                  : const Radius.circular(18),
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
      ),
    );
  }

  Widget _buildLoadingBubble() {
    return Align(
      // ✅ رسائل AI على اليسار (RTL)
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12, right: 50),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? const Color(0xFF2A2A2A)
              : Colors.white,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(18),
            bottomRight: Radius.circular(18),
          ),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.07),
                blurRadius: 6,
                offset: const Offset(0, 3))
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 🔵 مؤشر Typing بثلاث نقاط متحركة
            const _TypingDotsIndicator(),
            const SizedBox(width: 10),
            Text(
              'Groq AI يفكر...',
              style: TextStyle(
                color: Colors.grey[500],
                fontSize: 12,
                fontFamily: 'Tajawal',
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ====================================================================
// 🔵 TypingDotsIndicator — مؤشر النقاط المتحركة (Typing Animation)
// ====================================================================
class _TypingDotsIndicator extends StatefulWidget {
  const _TypingDotsIndicator();

  @override
  State<_TypingDotsIndicator> createState() => _TypingDotsIndicatorState();
}

class _TypingDotsIndicatorState extends State<_TypingDotsIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            // كل نقطة لها تأخير مختلف لإحداث موجة
            final delay = i / 3.0;
            final phase = (_controller.value - delay) % 1.0;
            // حساب الارتفاع باستخدام دالة sin
            final offset = math.sin(phase * 2 * math.pi).clamp(0.0, 1.0);
            return Padding(
              padding: EdgeInsets.only(right: i < 2 ? 4 : 0),
              child: Transform.translate(
                offset: Offset(0, -5 * offset),
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.5 + 0.5 * offset),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}