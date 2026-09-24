// ============================================================
// الملف: screens/health_dashboard_screen.dart
// الوظيفة: لوحة متابعة للإحصائيات الصحية (السعرات والماء)
// المكانة: Screen Layer — قسم الإحصائيات الصحية
//
// 🎯 ما الذي يفعله هذا الملف؟
//   1. يعرض أهداف المستخدم الصحية (السعرات المستهدفة، الماء المستهدف).
//   2. يعرض ملخص لحالة اليوم (كم استهلك من سعرات وماء، عدد الأدوية).
//   3. يعرض رسوماً بيانية (Charts) لاستهلاك الماء والسعرات خلال آخر 7 أيام.
//   4. يعتمد على Firebase لجلب بيانات الاستهلاك التاريخية (Logs).
//
// 🔍 تصميم هذه الشاشة:
//   تستخدم مكتبة fl_chart لرسم المخططات البيانية الاحترافية.
//   تستخدم BackdropFilter لتطبيق تأثير الزجاج (Glassmorphism) على البطاقات العلوية.
//   تستخدم AnimatedSwitcher لتبديل العرض بين مخطط الماء ومخطط السعرات بشكل سلس.
// ============================================================

import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart'; // مكتبة المخططات البيانية
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'dart:ui'; // مطلوب لتأثيرات الـ Blur (Glassmorphism)
import '../services/firebase_service.dart';
import '../providers/health_provider.dart';
import '../widgets/custom_back_button.dart';

class HealthDashboardScreen extends StatefulWidget {
  const HealthDashboardScreen({super.key});

  @override
  State<HealthDashboardScreen> createState() => _HealthDashboardScreenState();
}

class _HealthDashboardScreenState extends State<HealthDashboardScreen> {
  // ============================================================
  // BLOCK 1: المتغيرات الأساسية
  // ============================================================
  final FirebaseService _firebaseService = FirebaseService();
  int _selectedChart = 0; // حالة المخطط: 0 للماء، 1 للسعرات الحرارية

  @override
  Widget build(BuildContext context) {
    const kPrimaryColor = Color(0xFF1E6F5C);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    // جلب البيانات الصحية الحالية (الأهداف والاستهلاك اليومي)
    final healthProvider = Provider.of<HealthProvider>(context);

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F0F0F) : const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text('المخططات الصحية 📊', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
        backgroundColor: kPrimaryColor,
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 0, // إزالة الظل لدمج الـ AppBar مع الحاوية السفلية بسلاسة
        leading: const CustomBackButton(),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ============================================================
            // BLOCK 2: الرأس (Header) - يعرض الأهداف الصحية
            //
            // 🔍 يحتوي على تأثير Glassmorphism عبر _buildSummaryCard
            // ============================================================
            Container(
              width: double.infinity,
              padding: const EdgeInsets.only(left: 20, right: 20, bottom: 20, top: 10),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [kPrimaryColor, kPrimaryColor.withOpacity(0.8)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(30), bottomRight: Radius.circular(30)),
                boxShadow: [BoxShadow(color: kPrimaryColor.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 10))],
              ),
              child: Column(
                children: [
                  const Text('متابعة أهدافك الصحية والتزامك اليومي', style: TextStyle(color: Colors.white70, fontFamily: 'Tajawal', fontSize: 14)),
                  const SizedBox(height: 25),
                  Row(
                    children: [
                      // بطاقة هدف السعرات
                      _buildSummaryCard('هدف السعرات', '${healthProvider.targetCalories}', 'kcal', Icons.local_fire_department_rounded, Colors.orangeAccent),
                      const SizedBox(width: 15),
                      // بطاقة هدف الماء
                      _buildSummaryCard('هدف الماء', '${healthProvider.targetWater}', 'ml', Icons.water_drop_rounded, Colors.lightBlueAccent),
                    ],
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 25),
            
            // ============================================================
            // BLOCK 3: حالة اليوم (Daily Status)
            // ============================================================
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _buildDailyStatusCard(healthProvider, isDark),
            ),
            
            const SizedBox(height: 25),
            
            // ============================================================
            // BLOCK 4: مبدل المخططات (Tab Switcher) - لاختيار الماء أو السعرات
            //
            // 🔍 يعتمد على _selectedChart لتغيير لون الخلفية والأيقونات بـ Animation
            // ============================================================
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: isDark ? Colors.grey[900] : Colors.grey[200],
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Row(
                  children: [
                    // زر الماء
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedChart = 0),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: _selectedChart == 0 ? Colors.white : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: _selectedChart == 0 ? [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5)] : [],
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.water_drop_rounded, size: 18, color: _selectedChart == 0 ? Colors.blue : Colors.grey),
                              const SizedBox(width: 6),
                              Text('الماء', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold, color: _selectedChart == 0 ? Colors.blue : Colors.grey)),
                            ],
                          ),
                        ),
                      ),
                    ),
                    // زر السعرات
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedChart = 1),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: _selectedChart == 1 ? Colors.white : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: _selectedChart == 1 ? [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5)] : [],
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.local_fire_department_rounded, size: 18, color: _selectedChart == 1 ? Colors.orange : Colors.grey),
                              const SizedBox(width: 6),
                              Text('السعرات', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold, color: _selectedChart == 1 ? Colors.orange : Colors.grey)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 25),

            // ============================================================
            // BLOCK 5: عرض المخطط البياني (Chart Display)
            //
            // 🔍 AnimatedSwitcher يُعطي تأثيراً جميلاً عند التبديل بين المخططين
            // ============================================================
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: _selectedChart == 0 
                ? _buildWaterSection(healthProvider.targetWater.toDouble(), isDark)
                : _buildCaloriesSection(healthProvider.targetCalories.toDouble(), isDark),
            ),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // BLOCK 6: وظائف بناء المخططات البيانية (Streams & Charts)
  //
  // 🔍 StreamBuilder:
  //   يستمع للتغييرات في قاعدة بيانات Firebase مباشرة.
  //   كلما أضاف المستخدم ماءً أو سعرات، سيتحدث المخطط فوراً.
  // ============================================================
  
  // مخطط الماء
  Widget _buildWaterSection(double target, bool isDark) {
    return Column(
      key: const ValueKey('water'),
      children: [
        StreamBuilder<List<Map<String, dynamic>>>(
          stream: _firebaseService.getWaterLogsStream(), // جلب سجلات الماء من Firestore
          builder: (context, snapshot) {
            // أثناء الانتظار نعرض مؤشر تحميل
            if (snapshot.connectionState == ConnectionState.waiting) return const SizedBox(height: 250, child: Center(child: CircularProgressIndicator()));
            final logs = snapshot.data ?? []; // إذا لم تكن هناك بيانات نجعلها قائمة فارغة
            // رسم المخطط البياني
            return _buildChart(context, logs, Colors.blueAccent, 'ml', target, isDark);
          },
        ),
      ],
    );
  }

  // مخطط السعرات
  Widget _buildCaloriesSection(double target, bool isDark) {
    return Column(
      key: const ValueKey('calories'),
      children: [
        StreamBuilder<List<Map<String, dynamic>>>(
          stream: _firebaseService.getCalorieLogsStream(), // جلب سجلات السعرات من Firestore
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) return const SizedBox(height: 250, child: Center(child: CircularProgressIndicator()));
            final logs = snapshot.data ?? [];
            // رسم المخطط البياني
            return _buildChart(context, logs, Colors.orangeAccent, 'kcal', target, isDark);
          },
        ),
      ],
    );
  }

  // ============================================================
  // BLOCK 7: الوظائف المساعدة لرسم واجهة المستخدم
  // ============================================================

  // بطاقة ملخص الأهداف العلوية (بتأثير Glassmorphism)
  Widget _buildSummaryCard(String title, String value, String unit, IconData icon, Color color) {
    return Expanded(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: BackdropFilter( // تأثير التمويه (Blur) لخلفية البطاقة
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: Colors.white.withOpacity(0.2), width: 1.5),
            ),
            child: Column(
              children: [
                Icon(icon, color: color, size: 28),
                const SizedBox(height: 8),
                Text(title, style: const TextStyle(color: Colors.white70, fontFamily: 'Tajawal', fontSize: 12, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20)),
                    const SizedBox(width: 4),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2.0),
                      child: Text(unit, style: const TextStyle(color: Colors.white70, fontSize: 11)),
                    ),
                  ],
                )
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // BLOCK 8: بناء المخطط البياني (LineChart) من fl_chart
  //
  // 🔍 كيف يعمل المخطط؟
  //   1. يجمع البيانات (التي تم جلبها من Firebase) حسب اليوم (آخر 7 أيام).
  //   2. يحولها إلى نقاط (FlSpot) (X يمثل اليوم، Y يمثل الكمية).
  //   3. يرسم خطاً أفقياً يمثل "الهدف" لمقارنة الأداء بالهدف المطلوب.
  // ============================================================
  Widget _buildChart(BuildContext context, List<Map<String, dynamic>> logs, Color chartColor, String unit, double target, bool isDark) {
    // إذا لم توجد بيانات نعرض رسالة خطأ بسيطة بدلاً من رسم المخطط
    if (logs.isEmpty) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        height: 250,
        decoration: BoxDecoration(
          color: isDark ? Colors.grey[900] : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.grey.withOpacity(0.2)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10)],
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.bar_chart_rounded, size: 60, color: Colors.grey.withOpacity(0.3)),
              const SizedBox(height: 15),
              Text('لا توجد بيانات كافية لعرض المخطط', style: TextStyle(color: Colors.grey.withOpacity(0.8), fontFamily: 'Tajawal')),
            ],
          ),
        ),
      );
    }

    // تجميع البيانات حسب اليوم (لآخر 7 أيام)
    Map<int, double> dailyTotals = {for (var i = 0; i < 7; i++) i: 0.0};
    
    final now = DateTime.now();
    for (var log in logs) {
      if (log['timestamp'] == null) continue; // تخطي البيانات التالفة
      DateTime date = (log['timestamp'] as Timestamp).toDate();
      final difference = now.difference(date).inDays;
      if (difference < 7) { // إذا كانت البيانات ضمن آخر أسبوع
        dailyTotals[difference] = (dailyTotals[difference] ?? 0) + (log['amount'] as num).toDouble();
      }
    }

    // تحويل البيانات المجمعة إلى نقاط للرسم (X, Y)
    List<FlSpot> spots = [];
    double maxY = target > 0 ? target * 1.5 : 2000; // تحديد أقصى قيمة لمحور Y (لتجنب خروج الخط عن الشاشة)

    // نبدأ من 6 (أقدم يوم) إلى 0 (اليوم)
    for (int i = 6; i >= 0; i--) {
      final value = dailyTotals[i] ?? 0;
      if (value > maxY) maxY = value; // تحديث أقصى قيمة إذا لزم الأمر
      spots.add(FlSpot((6 - i).toDouble(), value));
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      height: 260,
      padding: const EdgeInsets.only(top: 35, right: 20, left: 15, bottom: 15),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: isDark ? Colors.transparent : Colors.grey.withOpacity(0.1)),
        boxShadow: [BoxShadow(color: chartColor.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, 10))],
      ),
      child: LineChart(
        LineChartData(
          // إعدادات الشبكة الخلفية للمخطط
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (value) => FlLine(color: Colors.grey.withOpacity(0.15), strokeWidth: 1, dashArray: [5, 5]),
          ),
          // إعدادات النصوص والأرقام على المحاور (X, Y)
          titlesData: FlTitlesData(
            show: true,
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (double value, TitleMeta meta) {
                  int daysAgo = 6 - value.toInt();
                  if (daysAgo == 0) return const Padding(padding: EdgeInsets.only(top: 10.0), child: Text('اليوم', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)));
                  if (daysAgo == 1) return const Padding(padding: EdgeInsets.only(top: 10.0), child: Text('أمس', style: TextStyle(fontSize: 11)));
                  
                  // تحويل الأيام الأقدم لأسماء أيام الأسبوع مثل 'سبت' 'أحد'
                  final date = now.subtract(Duration(days: daysAgo));
                  return Padding(padding: const EdgeInsets.only(top: 10.0), child: Text(DateFormat('E', 'ar').format(date), style: const TextStyle(fontSize: 11)));
                },
              ),
            ),
            // إخفاء العناوين الجانبية والعلوية
            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          borderData: FlBorderData(show: false), // إخفاء إطار المخطط الخارجي
          minX: 0,
          maxX: 6,
          minY: 0,
          maxY: maxY,
          // إعدادات خط الرسم الرئيسي
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true, // جعل الخط منحنياً بدلاً من حاد
              curveSmoothness: 0.35,
              color: chartColor,
              barWidth: 4, // سمك الخط
              isStrokeCapRound: true,
              dotData: FlDotData(
                show: true, // إظهار النقاط على الخط
                getDotPainter: (spot, percent, barData, index) {
                  return FlDotCirclePainter(radius: 5, color: isDark ? const Color(0xFF1E1E1E) : Colors.white, strokeWidth: 3, strokeColor: chartColor);
                },
              ),
              // تعبئة المنطقة تحت الخط بالتدرج اللوني
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  colors: [chartColor.withOpacity(0.5), chartColor.withOpacity(0.0)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ],
          // إعدادات التفاعل (عند النقر على نقطة)
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipItems: (touchedSpots) {
                return touchedSpots.map((LineBarSpot touchedSpot) {
                  return LineTooltipItem(
                    '${touchedSpot.y.toInt()} $unit', // إظهار القيمة بوحدتها
                    const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontFamily: 'Tajawal', fontSize: 14),
                  );
                }).toList();
              },
            ),
          ),
          // خط الهدف الإضافي (الأخضر المتقطع)
          extraLinesData: ExtraLinesData(
            horizontalLines: target > 0 ? [
              HorizontalLine(
                y: target,
                color: Colors.greenAccent.withOpacity(0.8),
                strokeWidth: 2,
                dashArray: [8, 4], // خط متقطع
                label: HorizontalLineLabel(
                  show: true,
                  alignment: Alignment.topRight,
                  padding: const EdgeInsets.only(right: 5, bottom: 5),
                  style: const TextStyle(color: Colors.green, fontSize: 11, fontWeight: FontWeight.bold, fontFamily: 'Tajawal'),
                  labelResolver: (line) => 'الهدف',
                ),
              ),
            ] : [],
          ),
        ),
        duration: const Duration(milliseconds: 800), // أنيميشن ظهور المخطط
        curve: Curves.easeOutCubic,
      ),
    );
  }

  // بطاقة حالة اليوم الوسطى
  Widget _buildDailyStatusCard(HealthProvider health, bool isDark) {
    const kPrimaryColor = Color(0xFF1E6F5C);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 3))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.today_rounded, color: kPrimaryColor, size: 20),
              SizedBox(width: 8),
              Text('حالتي اليوم', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
            ],
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              _dailyItemCard('السعرات', '${health.caloriesIntake} / ${health.targetCalories}', Icons.local_fire_department_rounded, Colors.orange, isDark),
              const SizedBox(width: 10),
              _dailyItemCard('الماء', '${health.waterIntake} / ${health.targetWater} مل', Icons.water_drop_rounded, Colors.blue, isDark),
              const SizedBox(width: 10),
              _dailyItemCard('الأدوية', '${health.medicationSchedules.length} دواء', Icons.medication_rounded, Colors.redAccent, isDark),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dailyItemCard(String title, String value, IconData icon, Color color, bool isDark) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 8),
            Text(value, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, fontFamily: 'Tajawal', color: isDark ? Colors.white : Colors.black87), maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 2),
            Text(title, style: TextStyle(fontSize: 10, color: color, fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}
