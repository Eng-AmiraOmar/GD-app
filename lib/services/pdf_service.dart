import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart' as intl;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../providers/health_provider.dart';
import '../models/symptom.dart';

class PdfService {
  Future<void> generateDoctorReport(HealthProvider health) async {
    final pdf = pw.Document();
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // 1. جلب سجل الأعراض (آخر 10 سجلات)
    final symptomDocs = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('symptoms')
        .orderBy('timestamp', descending: true)
        .limit(10)
        .get();
    
    final symptomHistory = symptomDocs.docs
        .map((doc) => Symptom.fromMap(doc.data(), doc.id))
        .toList();

    // 2. جلب إحصائيات الأسبوع (السعرات والماء)
    final weekAgo = DateTime.now().subtract(const Duration(days: 7));
    
    final waterDocs = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('water_logs')
        .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(weekAgo))
        .get();
    
    final calorieDocs = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('calorie_logs')
        .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(weekAgo))
        .get();

    double avgWater = 0;
    double avgCalories = 0;

    if (waterDocs.docs.isNotEmpty) {
      int totalWater = waterDocs.docs.fold(0, (sum, doc) => sum + (doc.data()['amount'] as int));
      avgWater = totalWater / 7;
    }
    
    if (calorieDocs.docs.isNotEmpty) {
      int totalCalories = calorieDocs.docs.fold(0, (sum, doc) => sum + (doc.data()['amount'] as int));
      avgCalories = totalCalories / 7;
    }

    // تحميل الخطوط
    final font = await PdfGoogleFonts.tajawalRegular();
    final boldFont = await PdfGoogleFonts.tajawalBold();

    pdf.addPage(
      pw.MultiPage( // استخدام MultiPage للسماح بالتقارير الطويلة
        pageFormat: PdfPageFormat.a4,
        theme: pw.ThemeData.withFont(base: font, bold: boldFont),
        build: (pw.Context context) {
          return [
            pw.Directionality(
              textDirection: pw.TextDirection.rtl,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Header(
                    level: 0,
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text('تقرير صحي أسبوعي - تطبيق دوائي', 
                          style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold, font: boldFont)),
                        pw.Text(intl.DateFormat('yyyy/MM/dd').format(DateTime.now()), style: pw.TextStyle(font: font)),
                      ],
                    ),
                  ),
                  pw.SizedBox(height: 15),
                  
                  _buildSectionTitle('1. المعلومات الشخصية والهدف:', boldFont),
                  _buildInfoRow('الحالة الأساسية:', health.condition == 'أخرى' ? health.otherCondition : health.condition, font, boldFont),
                  _buildInfoRow('الوزن الحالي:', '${health.weight} كجم', font, boldFont),
                  _buildInfoRow('الهدف الصحي:', health.goal, font, boldFont),
                  
                  pw.SizedBox(height: 20),
                  _buildSectionTitle('2. ملخص الاستهلاك (متوسط آخر 7 أيام):', boldFont),
                  pw.Container(
                    padding: const pw.EdgeInsets.all(10),
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(color: PdfColors.grey300),
                      borderRadius: pw.BorderRadius.circular(10),
                    ),
                    child: pw.Column(
                      children: [
                        _buildInfoRow('متوسط السعرات اليومي:', '${avgCalories.toInt()} سعرة', font, boldFont),
                        _buildInfoRow('متوسط شرب الماء اليومي:', '${avgWater.toInt()} مل', font, boldFont),
                      ],
                    ),
                  ),

                  pw.SizedBox(height: 20),
                  _buildSectionTitle('3. سجل الأعراض الأخير (آخر 10 ملاحظات):', boldFont),
                  if (symptomHistory.isEmpty)
                    pw.Text('لا توجد أعراض مسجلة مؤخراً.', style: pw.TextStyle(font: font, color: PdfColors.grey))
                  else
                    pw.Table(
                      border: pw.TableBorder.all(color: PdfColors.grey300),
                      columnWidths: {
                        0: const pw.FlexColumnWidth(2),
                        1: const pw.FlexColumnWidth(3),
                        2: const pw.FlexColumnWidth(1),
                        3: const pw.FlexColumnWidth(2),
                      },
                      children: [
                        pw.TableRow(
                          decoration: const pw.BoxDecoration(color: PdfColors.grey100),
                          children: [
                            _buildTableCell('التاريخ', boldFont, isHeader: true),
                            _buildTableCell('الأعراض', boldFont, isHeader: true),
                            _buildTableCell('الشدة', boldFont, isHeader: true),
                            _buildTableCell('الملاحظات', boldFont, isHeader: true),
                          ],
                        ),
                        ...symptomHistory.map((s) => pw.TableRow(
                          children: [
                            _buildTableCell(intl.DateFormat('MM/dd HH:mm').format(s.timestamp), font),
                            _buildTableCell(s.symptoms.join('، '), font),
                            _buildTableCell(s.severity, font),
                            _buildTableCell(s.note.isEmpty ? '-' : s.note, font),
                          ],
                        )),
                      ],
                    ),

                  pw.SizedBox(height: 25),
                  _buildSectionTitle('4. التفاصيل الطبية الدائمة:', boldFont),
                  _buildInfoRow('الأعراض العامة:', health.symptoms.join('، '), font, boldFont),
                  _buildInfoRow('المحفزات المعروفة:', health.triggers.join('، '), font, boldFont),
                  _buildInfoRow('الأدوية الحالية:', health.medications.isNotEmpty ? health.medications : 'لا يوجد', font, boldFont),

                  pw.SizedBox(height: 30),
                  pw.Divider(),
                  pw.Align(
                    alignment: pw.Alignment.center,
                    child: pw.Text('هذا التقرير تم إنشاؤه بواسطة تطبيق دوائي كملخص أسبوعي لمساعدة الطبيب في المتابعة.',
                      style: pw.TextStyle(fontSize: 9, color: PdfColors.grey600, font: font)),
                  ),
                ],
              ),
            ),
          ];
        },
      ),
    );

    await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => pdf.save());
  }

  pw.Widget _buildTableCell(String text, pw.Font font, {bool isHeader = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(5),
      child: pw.Text(text, 
        style: pw.TextStyle(
          font: font, 
          fontSize: isHeader ? 10 : 9,
          fontWeight: isHeader ? pw.FontWeight.bold : pw.FontWeight.normal
        ),
        textAlign: pw.TextAlign.center,
      ),
    );
  }

  pw.Widget _buildSectionTitle(String title, pw.Font boldFont) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 10),
      child: pw.Text(title, style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: PdfColors.teal, font: boldFont)),
    );
  }

  pw.Widget _buildInfoRow(String label, String value, pw.Font font, pw.Font boldFont) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 4),
      child: pw.Row(
        children: [
          pw.Text('$label ', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, font: boldFont)),
          pw.Text(value, style: pw.TextStyle(font: font)),
        ],
      ),
    );
  }
}
