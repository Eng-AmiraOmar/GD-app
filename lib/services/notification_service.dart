import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';

// دالة معالجة الرسائل في الخلفية (يجب أن تكون خارج أي كلاس)
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint("Handling a background message: ${message.messageId}");
}

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  // ===== معرّفات الإشعارات =====
  static const int _waterReminderId = 1;
  static const int _lunchReminderId = 2;
  static const int _dinnerReminderId = 3;
  static const int _dailyReportId = 4;
  static const int _healthAlertId = 5;
  static const int _achievementId = 6;
  static const int _streakId = 7;

  // منع تكرار Firestore Listener
  bool _isListeningToGlobal = false;

  // ===== تهيئة الخدمة =====
  Future<void> init() async {
    if (kIsWeb) return; // 🌐 منع التشغيل على الويب لتجنب الشاشة البيضاء
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Africa/Tripoli'));

    // 1. تهيئة الإشعارات المحلية
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings settings =
        InitializationSettings(android: androidSettings);

    await _plugin.initialize(
      settings,
      onDidReceiveNotificationResponse: (details) {
        // التعامل مع الضغط على الإشعار هنا
        debugPrint("Notification clicked: ${details.payload}");
      },
    );

    // 2. تهيئة Firebase Messaging
    await _initFCM();

    // طلب صلاحية الإشعارات (Android 13+)
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  Future<void> _initFCM() async {
    FirebaseMessaging messaging = FirebaseMessaging.instance;

    // تعيين معالج الرسائل في الخلفية
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // طلب الصلاحيات (خاص بـ iOS ولكن لا يضر في Android)
    await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // الحصول على Token الجهاز (مفيد للإرسال من السيرفر)
    String? token = await messaging.getToken();
    debugPrint("FCM Token: $token");

    // التعامل مع الرسائل في المقدمة (Foreground)
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      RemoteNotification? notification = message.notification;
      AndroidNotification? android = message.notification?.android;

      if (notification != null && android != null) {
        _plugin.show(
          notification.hashCode,
          notification.title,
          notification.body,
          NotificationDetails(
            android: AndroidNotificationDetails(
              _defaultAndroidDetails.channelId,
              _defaultAndroidDetails.channelName,
              channelDescription: _defaultAndroidDetails.channelDescription,
              importance: _defaultAndroidDetails.importance,
              priority: _defaultAndroidDetails.priority,
              icon: '@mipmap/ic_launcher',
            ),
          ),
        );
      }
    });
  }

  // ===== إعدادات القناة =====
  static const AndroidNotificationDetails _defaultAndroidDetails =
      AndroidNotificationDetails(
    'dawaey_channel',
    'غذائي دوائي',
    channelDescription: 'تذكيرات صحية يومية',
    importance: Importance.high,
    priority: Priority.high,
    icon: '@mipmap/ic_launcher',
    playSound: true,
  );

  static const NotificationDetails _defaultDetails =
      NotificationDetails(android: _defaultAndroidDetails);

  // ============================================================
  // 🔔 إرسال إشعار فوري للتأكيد
  // ============================================================
  Future<void> showInstantNotification({
    int id = 99,
    required String title,
    required String body,
  }) async {
    if (kIsWeb) return;
    await _plugin.show(
      id,
      title,
      body,
      _defaultDetails,
    );
  }

  // ============================================================
  // 💧 1. جدولة تذكيرات الماء (بفترة مخصصة)
  // ============================================================
  Future<void> scheduleWaterReminders({
    double intervalHours = 2.0, // يدعم 0.5 = نصف ساعة
    int startHour = 8,
    int endHour = 22,
  }) async {
    if (kIsWeb) return;
    // إلغاء القديمة (نخصص 30 خانة كحد أقصى)
    for (int i = _waterReminderId; i < _waterReminderId + 30; i++) {
      await _plugin.cancel(i);
    }

    final now = tz.TZDateTime.now(tz.local);
    final intervalMinutes = (intervalHours * 60).round();
    
    // حساب كل الأوقات بين startHour و endHour بالفترة المحددة
    final List<int> minuteOffsets = [];
    for (int offset = startHour * 60; offset <= endHour * 60; offset += intervalMinutes) {
      minuteOffsets.add(offset);
    }

    for (int i = 0; i < minuteOffsets.length; i++) {
      final h = minuteOffsets[i] ~/ 60;
      final m = minuteOffsets[i] % 60;
      var scheduledTime = tz.TZDateTime(tz.local, now.year, now.month, now.day, h, m);
      if (scheduledTime.isBefore(now)) {
        scheduledTime = scheduledTime.add(const Duration(days: 1));
      }

      await _plugin.zonedSchedule(
        _waterReminderId + i,
        '💧 تذكير شرب الماء',
        'حان وقت شرب كوب ماء! جسمك يشكرك 🙏',
        scheduledTime,
        _defaultDetails,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }
  }

  // ============================================================
  // 🍽️ 2. تذكيرات الوجبات
  // ============================================================
  Future<void> scheduleMealReminders({
    int lunchHour = 12, int lunchMinute = 30,
    int dinnerHour = 19, int dinnerMinute = 30,
  }) async {
    if (kIsWeb) return;
    await _plugin.cancel(_lunchReminderId);
    await _plugin.cancel(_dinnerReminderId);

    final now = tz.TZDateTime.now(tz.local);

    var lunch = tz.TZDateTime(tz.local, now.year, now.month, now.day, lunchHour, lunchMinute);
    if (lunch.isBefore(now)) lunch = lunch.add(const Duration(days: 1));

    await _plugin.zonedSchedule(
      _lunchReminderId,
      '🥗 وقت الغداء',
      'تذكر تناول وجبتك الصحية الآن. لا تتأخر كثيراً!',
      lunch,
      _defaultDetails,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );

    var dinner = tz.TZDateTime(tz.local, now.year, now.month, now.day, dinnerHour, dinnerMinute);
    if (dinner.isBefore(now)) dinner = dinner.add(const Duration(days: 1));

    await _plugin.zonedSchedule(
      _dinnerReminderId,
      '🚶 تذكير بعد العشاء',
      'لا تستلقِ مباشرة بعد الأكل. تمشَ 10 دقائق لراحة معدتك!',
      dinner,
      _defaultDetails,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  // ============================================================
  // 📊 3. التقرير اليومي (9:00 مساءً)
  // ============================================================
  Future<void> scheduleDailyReport(
    int waterMl, int calories, int targetWater, int targetCalories, {
    int reportHour = 21, int reportMinute = 0,
  }) async {
    if (kIsWeb) return;
    await _plugin.cancel(_dailyReportId);

    final now = tz.TZDateTime.now(tz.local);
    var reportTime = tz.TZDateTime(tz.local, now.year, now.month, now.day, reportHour, reportMinute);
    if (reportTime.isBefore(now)) reportTime = reportTime.add(const Duration(days: 1));

    final waterL = (waterMl / 1000).toStringAsFixed(1);
    final targetL = (targetWater / 1000).toStringAsFixed(1);
    final waterStatus = waterMl >= targetWater ? '✅' : '⚠️';
    final calStatus = calories >= targetCalories ? '✅' : '⚠️';

    await _plugin.zonedSchedule(
      _dailyReportId,
      '📊 ملخص يومك الصحي',
      '$waterStatus ماء: ${waterL}L / ${targetL}L  $calStatus سعرات: $calories / $targetCalories',
      reportTime,
      _defaultDetails,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  // ============================================================
  // ⚠️ 4. التنبيهات الصحية الشخصية (حسب الملف الصحي)
  // ============================================================
  Future<void> schedulePersonalHealthAlert(String condition) async {
    if (kIsWeb) return;
    await _plugin.cancel(_healthAlertId);

    String title = '';
    String body = '';
    int hour = 20; // 8 مساءً افتراضي

    switch (condition) {
      case 'ارتجاع المريء (GERD)':
        title = '⚠️ تنبيه الارتجاع';
        body = 'تجنب الاستلقاء بعد العشاء مباشرة. انتظر ساعتين على الأقل لراحة معدتك.';
        hour = 20;
        break;
      case 'القولون العصبي (IBS)':
        title = '🌾 تذكير القولون الصحي';
        body = 'تذكر تناول كميات كافية من الألياف اليوم: خضروات، شوفان، وماء وفير!';
        hour = 9;
        break;
      case 'حساسية الجلوتين':
        title = '🔍 تحقق من مكونات طعامك';
        body = 'تذكر دائماً التحقق من مكونات المنتج قبل الأكل. تجنب القمح والشعير والجاودار.';
        hour = 12;
        break;
      case 'حساسية اللاكتوز':
        title = '🥛 تنبيه اللاكتوز';
        body = 'تجنب منتجات الألبان كاملة الدسم. استخدم حليب اللوز أو الشوفان كبديل!';
        hour = 8;
        break;
      case 'قرحة المعدة':
        title = '⚠️ عناية بالمعدة';
        body = 'تجنب الأطعمة الحارة والحامضة. تناول وجباتك في أوقات منتظمة.';
        hour = 7;
        break;
      default:
        return; // لا يوجد تنبيه خاص
    }

    if (title.isEmpty) return;

    final now = tz.TZDateTime.now(tz.local);
    var alertTime = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, 0);
    if (alertTime.isBefore(now)) alertTime = alertTime.add(const Duration(days: 1));

    await _plugin.zonedSchedule(
      _healthAlertId,
      title,
      body,
      alertTime,
      _defaultDetails,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  // ============================================================
  // 🏆 5. إشعار الإنجاز الفوري
  // ============================================================
  Future<void> showAchievementNotification(String type) async {
    if (kIsWeb) return;
    await _plugin.show(
      _achievementId,
      '🏆 تهانينا! هدف مكتمل',
      'أكملت هدفك اليومي من $type. أنت رائع! استمر 💪',
      _defaultDetails,
    );

    // فحص السلسلة المتتالية (3 أيام)
    await _checkAndNotifyStreak();
  }

  // ============================================================
  // 🌟 6. إشعار السلسلة (3 أيام متتالية)
  // ============================================================
  Future<void> _checkAndNotifyStreak() async {
    if (kIsWeb) return;
    final prefs = await SharedPreferences.getInstance();
    final lastCompletedDay = prefs.getString('lastCompletedDay') ?? '';
    int streakCount = prefs.getInt('streakCount') ?? 0;

    final today = DateTime.now().toIso8601String().substring(0, 10);
    final yesterday = DateTime.now()
        .subtract(const Duration(days: 1))
        .toIso8601String()
        .substring(0, 10);

    if (lastCompletedDay == yesterday) {
      streakCount++;
    } else if (lastCompletedDay != today) {
      streakCount = 1;
    }

    await prefs.setString('lastCompletedDay', today);
    await prefs.setInt('streakCount', streakCount);

    if (streakCount >= 3 && streakCount % 3 == 0) {
      await _plugin.show(
        _streakId,
        '🌟 $streakCount أيام متتالية!',
        'أنت ملتزم بصحتك منذ $streakCount أيام. إنجاز رائع جداً، استمر! 🎉',
        _defaultDetails,
      );
    }
  }

  // ============================================================
  // 🔕 إلغاء كل الإشعارات
  // ============================================================
  Future<void> cancelAll() async {
    if (kIsWeb) return;
    await _plugin.cancelAll();
  }

  // ============================================================
  // 🌍 7. الاستماع للتنبيهات العالمية الذكية من الإدارة
  // ============================================================
  void listenToGlobalNotifications(String userCondition) {
    if (kIsWeb) return;
    if (_isListeningToGlobal) return; // منع إنشاء Listener متعدد
    _isListeningToGlobal = true;
    
    FirebaseFirestore.instance
        .collection('global_notifications')
        .orderBy('createdAt', descending: true)
        .limit(1)
        .snapshots()
        .listen((snapshot) async {
      if (snapshot.docs.isEmpty) return;

      final doc = snapshot.docs.first;
      final data = doc.data();
      final String notifId = doc.id;
      final String target = data['targetAudience'] ?? 'الكل';
      final String title = data['title'] ?? 'تنبيه جديد';
      final String body = data['body'] ?? '';

      // 1. التأكد من أن التنبيه لم يظهر من قبل
      final prefs = await SharedPreferences.getInstance();
      final lastId = prefs.getString('lastGlobalNotifId') ?? '';
      if (lastId == notifId) return;

      // 2. التحقق من الاستهداف (Targeting)
      bool shouldShow = false;
      if (target == 'الكل') {
        shouldShow = true;
      } else {
        // مطابقة الفئة (تبسيط المسميات للمطابقة)
        if (userCondition.contains('القولون') && target == 'مرضى القولون') shouldShow = true;
        if (userCondition.contains('جلوتين') && target == 'حساسية الجلوتين') shouldShow = true;
        if (userCondition.contains('لاكتوز') && target == 'حساسية اللاكتوز') shouldShow = true;
        if (userCondition.contains('سكري') && target == 'مرضى السكري') shouldShow = true;
        if (userCondition.contains('حموضة') && target == 'حموضة المعدة') shouldShow = true;
      }

      if (shouldShow) {
        await _plugin.show(
          notifId.hashCode,
          '📢 $title',
          body,
          _defaultDetails,
        );
        await prefs.setString('lastGlobalNotifId', notifId);
      }
    });
  }

  // ============================================================
  // 💊 8. تذكيرات الأدوية الذكية
  // ============================================================
  Future<void> scheduleMedicationReminders(List<dynamic> medications) async {
    if (kIsWeb) return;
    
    // إلغاء تذكيرات الأدوية السابقة (نفترض من ID 100 إلى 200)
    for (int i = 100; i < 200; i++) {
      await _plugin.cancel(i);
    }

    final now = tz.TZDateTime.now(tz.local);
    int notificationId = 100;

    for (var med in medications) {
      if (med['time'] != null && med['name'] != null) {
        final timeParts = med['time'].toString().split(':');
        if (timeParts.length == 2) {
          final h = int.tryParse(timeParts[0]) ?? 8;
          final m = int.tryParse(timeParts[1]) ?? 0;
          
          var scheduledTime = tz.TZDateTime(tz.local, now.year, now.month, now.day, h, m);
          if (scheduledTime.isBefore(now)) {
            scheduledTime = scheduledTime.add(const Duration(days: 1));
          }

          final String doseStr = med['dose'] != null && med['dose'].toString().isNotEmpty 
              ? ' (الجرعة: ${med['dose']})' : '';

          await _plugin.zonedSchedule(
            notificationId++,
            'حان وقت دوائك 💊',
            'دواء: ${med['name']}$doseStr',
            scheduledTime,
            _defaultDetails,
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
            matchDateTimeComponents: DateTimeComponents.time, // يومياً
          );
        }
      }
    }
  }

  // ============================================================
  // 🔄 جدولة كل الإشعارات دفعة واحدة بعد إعداد الملف الصحي
  // ============================================================
  Future<void> scheduleAll({
    required String condition,
    required int waterMl,
    required int calories,
    required int targetWater,
    required int targetCalories,
    List<dynamic>? medicationSchedules,
  }) async {
    if (kIsWeb) return;
    await scheduleWaterReminders();
    await scheduleMealReminders();
    await scheduleDailyReport(waterMl, calories, targetWater, targetCalories);
    await schedulePersonalHealthAlert(condition);
    listenToGlobalNotifications(condition); // تشغيل المستمع الذكي
    if (medicationSchedules != null && medicationSchedules.isNotEmpty) {
      await scheduleMedicationReminders(medicationSchedules);
    }
  }
}
