import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import '../services/notification_service.dart';
import '../providers/health_provider.dart';

class NotificationSettingsDialog extends StatefulWidget {
  const NotificationSettingsDialog({super.key});

  static const kPrimaryColor = Color(0xFF1E6F5C);

  static void show(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => const NotificationSettingsDialog(),
    );
  }

  @override
  State<NotificationSettingsDialog> createState() => _NotificationSettingsDialogState();
}

class _NotificationSettingsDialogState extends State<NotificationSettingsDialog> {
  bool waterNotif = true;
  bool mealNotif = true;
  bool dailyNotif = true;
  bool healthNotif = true;
  
  String waterStart = "08:00";
  String waterEnd = "22:00";
  String lunchTime = "12:30";
  String dinnerTime = "19:30";
  String reportTime = "21:00";
  String reminderFreq = "كل ساعتين";
  
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      waterNotif = prefs.getBool('waterNotif') ?? true;
      mealNotif = prefs.getBool('mealNotif') ?? true;
      dailyNotif = prefs.getBool('dailyNotif') ?? true;
      healthNotif = prefs.getBool('healthNotif') ?? true;
      
      waterStart = prefs.getString('waterStart') ?? "08:00";
      waterEnd = prefs.getString('waterEnd') ?? "22:00";
      lunchTime = prefs.getString('lunchTime') ?? "12:30";
      dinnerTime = prefs.getString('dinnerTime') ?? "19:30";
      reportTime = prefs.getString('reportTime') ?? "21:00";
      reminderFreq = prefs.getString('reminderFreq') ?? "كل ساعتين";
      
      _isLoading = false;
    });
  }

  Future<void> _saveAndSchedule() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('waterNotif', waterNotif);
    await prefs.setBool('mealNotif', mealNotif);
    await prefs.setBool('dailyNotif', dailyNotif);
    await prefs.setBool('healthNotif', healthNotif);
    
    await prefs.setString('waterStart', waterStart);
    await prefs.setString('waterEnd', waterEnd);
    await prefs.setString('lunchTime', lunchTime);
    await prefs.setString('dinnerTime', dinnerTime);
    await prefs.setString('reportTime', reportTime);
    await prefs.setString('reminderFreq', reminderFreq);

    final notifService = NotificationService();
    final health = Provider.of<HealthProvider>(context, listen: false);

    // Cancel all first
    await notifService.cancelAll();

    // Schedule based on new settings
    if (waterNotif) {
      double interval = reminderFreq == 'كل ساعة' ? 1.0 : (reminderFreq == 'كل ساعتين' ? 2.0 : 3.0);
      await notifService.scheduleWaterReminders(
        intervalHours: interval,
        startHour: int.parse(waterStart.split(':')[0]),
        endHour: int.parse(waterEnd.split(':')[0]),
      );
    }
    
    if (mealNotif) {
      await notifService.scheduleMealReminders(
        lunchHour: int.parse(lunchTime.split(':')[0]),
        lunchMinute: int.parse(lunchTime.split(':')[1]),
        dinnerHour: int.parse(dinnerTime.split(':')[0]),
        dinnerMinute: int.parse(dinnerTime.split(':')[1]),
      );
    }

    if (dailyNotif) {
      await notifService.scheduleDailyReport(
        health.waterIntake, health.caloriesIntake, 
        health.targetWater, health.targetCalories,
        reportHour: int.parse(reportTime.split(':')[0]),
        reportMinute: int.parse(reportTime.split(':')[1]),
      );
    }

    if (healthNotif && health.isProfileSetup) {
      await notifService.schedulePersonalHealthAlert(health.condition);
      notifService.listenToGlobalNotifications(health.condition);
    }

    // إرسال إشعار تجريبي فوري للتأكد من عمل نظام الإشعارات
    await notifService.showInstantNotification(
      title: '🔔 إشعارات غذائي دوائي',
      body: 'تم حفظ وتفعيل التذكيرات الصحية بنجاح! 🎉',
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم حفظ وجدولة الإشعارات بنجاح!'), backgroundColor: NotificationSettingsDialog.kPrimaryColor)
      );
      Navigator.pop(context);
    }
  }

  Future<void> pickTime(String current, Function(String) onPicked) async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: int.parse(current.split(':')[0]),
        minute: int.parse(current.split(':')[1]),
      ),
    );
    if (time != null) {
      setState(() => onPicked("${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}"));
    }
  }

  Future<void> pickFrequency() async {
    final freq = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تكرار التذكير', textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Tajawal')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(title: const Text('كل ساعة'), onTap: () => Navigator.pop(context, 'كل ساعة')),
            ListTile(title: const Text('كل ساعتين'), onTap: () => Navigator.pop(context, 'كل ساعتين')),
            ListTile(title: const Text('كل 3 ساعات'), onTap: () => Navigator.pop(context, 'كل 3 ساعات')),
          ],
        ),
      ),
    );
    if (freq != null) {
      setState(() => reminderFreq = freq);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: NotificationSettingsDialog.kPrimaryColor));
    }

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      contentPadding: EdgeInsets.zero,
      content: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.8),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Icon(Icons.notifications_active_outlined, color: NotificationSettingsDialog.kPrimaryColor),
                  const Text('إعدادات الإشعارات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
                  IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
                ],
              ),
              const Divider(),
              _buildNotifToggle('تذكيرات الماء', Icons.water_drop_outlined, waterNotif, (v) => setState(() => waterNotif = v)),
              _buildTimeSetting('تكرار التذكير', reminderFreq, onTap: pickFrequency),
              Row(
                children: [
                  Expanded(child: _buildTimeSetting('من الساعة', waterStart, onTap: () => pickTime(waterStart, (v) => waterStart = v))),
                  const SizedBox(width: 10),
                  Expanded(child: _buildTimeSetting('حتى الساعة', waterEnd, onTap: () => pickTime(waterEnd, (v) => waterEnd = v))),
                ],
              ),
              const Divider(),
              _buildNotifToggle('تذكيرات الوجبات', Icons.restaurant_outlined, mealNotif, (v) => setState(() => mealNotif = v)),
              Row(
                children: [
                  Expanded(child: _buildTimeSetting('وقت الغداء', lunchTime, onTap: () => pickTime(lunchTime, (v) => lunchTime = v))),
                  const SizedBox(width: 10),
                  Expanded(child: _buildTimeSetting('وقت العشاء', dinnerTime, onTap: () => pickTime(dinnerTime, (v) => dinnerTime = v))),
                ],
              ),
              const Divider(),
              _buildNotifToggle('التقرير اليومي', Icons.bar_chart_outlined, dailyNotif, (v) => setState(() => dailyNotif = v)),
              _buildTimeSetting('وقت التقرير', reportTime, onTap: () => pickTime(reportTime, (v) => reportTime = v)),
              const Divider(),
              _buildNotifToggle('التنبيه الصحي الشخصي', Icons.warning_amber_rounded, healthNotif, (v) => setState(() => healthNotif = v)),
              const Text('يُرسل تلقائياً حسب حالتك في الملف الصحي', style: TextStyle(fontSize: 10, color: Colors.grey, fontFamily: 'Tajawal')),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _saveAndSchedule,
                      style: ElevatedButton.styleFrom(backgroundColor: NotificationSettingsDialog.kPrimaryColor, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
                      child: const Text('حفظ الإعدادات', style: TextStyle(color: Colors.white, fontFamily: 'Tajawal')),
                    ),
                  ),
                  TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء', style: TextStyle(fontFamily: 'Tajawal'))),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNotifToggle(String title, IconData icon, bool val, Function(bool) onChanged) {
    return SwitchListTile(
      title: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
      secondary: Icon(icon, color: NotificationSettingsDialog.kPrimaryColor, size: 20),
      value: val,
      onChanged: onChanged,
      activeColor: NotificationSettingsDialog.kPrimaryColor,
      contentPadding: EdgeInsets.zero,
    );
  }

  Widget _buildTimeSetting(String label, String time, {VoidCallback? onTap}) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 5),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.grey[100],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.withOpacity(0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey, fontFamily: 'Tajawal')),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Icon(Icons.access_time, size: 16, color: NotificationSettingsDialog.kPrimaryColor),
                  Text(time, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

