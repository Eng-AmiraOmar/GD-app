// ============================================================
// الملف: widgets/reviews_section.dart
// الوظيفة: Widget قابل لإعادة الاستخدام لعرض وإضافة التقييمات
// المكانة: Widget Layer — مكوّن UI مستقل
//
// 🎯 ما الذي يفعله هذا الـ Widget؟
//   - يعرض قائمة تقييمات منتج أو وصفة من Firebase
//   - يُتيح للمستخدم إضافة تقييم جديد (1-5 نجوم + تعليق)
//   - يتحقق من تسجيل الدخول قبل السماح بالتقييم
//
// 🔍 لماذا هو StatefulWidget وليس StatelessWidget؟
//   لأنه يُدير حالة داخلية:
//   - _rating: التقييم الذي اختاره المستخدم في الـ Dialog
//   - _commentController: التحكم في حقل التعليق
//   هذه الحالة تتغير داخل الـ Widget نفسه بدون Provider.
//
// 🔍 لماذا Widget مستقل وليس كود في صفحة المنتج مباشرة؟
//   - يُستخدم في أكثر من مكان: ProductDetailsScreen + RecipeDetailsScreen
//   - إعادة الاستخدام (Reusability) = لا تكرار
//   - كل شيء متعلق بالتقييم مجموع في مكان واحد
//
// 🔗 من يستخدم هذا الـ Widget؟
//   - ProductDetailsScreen: يعرض تقييمات المنتج
//   - RecipeDetailsScreen: يعرض تقييمات الوصفة
// ============================================================

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/review.dart';
import '../services/firebase_service.dart';

// ============================================================
// BLOCK 1: ReviewsSection — StatefulWidget
//
// 🔍 ما هو StatefulWidget؟
//   Widget يحتفظ بـ State (حالة داخلية) تتغير مع الوقت.
//   عند تغيير الحالة بـ setState()، يُعاد بناء الـ Widget.
//
// 🔍 الـ Parameters (targetId و targetType):
//   targetId → ID المنتج أو الوصفة (لجلب تقييماتها)
//   targetType → 'product' أو 'recipe' (لتحديد المجموعة في Firestore)
//   هذان المعاملان يجعلان الـ Widget مرناً وقابلاً للإعادة.
// ============================================================
class ReviewsSection extends StatefulWidget {
  final String targetId;    // ID المنتج أو الوصفة
  final String targetType;  // 'product' أو 'recipe'

  const ReviewsSection({
    super.key,
    required this.targetId,
    required this.targetType,
  });

  @override
  State<ReviewsSection> createState() => _ReviewsSectionState();
}

// ============================================================
// BLOCK 2: _ReviewsSectionState — حالة ReviewsSection
//
// 🔍 لماذا الاسم يبدأ بـ _؟
//   لأنه private — لا يُستخدم خارج هذا الملف.
//   Convention في Flutter: State class يكون دائماً private.
//
// 🔍 TextEditingController:
//   يُتحكَّم به في TextField لقراءة وكتابة محتوى الحقل.
//   _commentController.text → قراءة النص
//   _commentController.clear() → مسح النص
// ============================================================
class _ReviewsSectionState extends State<ReviewsSection> {
  final _commentController = TextEditingController(); // التحكم في حقل التعليق
  double _rating = 5.0; // التقييم الافتراضي = 5 نجوم

  // ============================================================
  // BLOCK 3: _showAddReviewDialog() — فتح نافذة إضافة تقييم
  //
  // 🔍 التحقق من تسجيل الدخول:
  //   FirebaseAuth.instance.currentUser → null إذا لم يُسجَّل
  //   إذا null → نُظهر رسالة SnackBar ونُوقف.
  //   SnackBar = شريط يظهر في أسفل الشاشة لثوانٍ.
  //
  // 🔍 showModalBottomSheet:
  //   يُظهر "درج" (Drawer) من أسفل الشاشة.
  //   isScrollControlled: true → يُتيح للـ Sheet أن يكون أكبر من 50% الشاشة.
  //   يُستخدم لأنه مع لوحة المفاتيح، نحتاج مساحة أكبر.
  //
  // 🔍 StatefulBuilder داخل showModalBottomSheet:
  //   مشكلة: showModalBottomSheet هو Dialog مستقل له State منفصلة.
  //   عند تغيير _rating بالضغط على النجوم، لا تُحدَّث الواجهة
  //   لأن setState() في الكلاس الأصلي لا تؤثر على الـ Dialog.
  //   الحل: StatefulBuilder → يُعطي الـ Dialog setState() خاص به (setStateModal).
  //
  // 🔍 EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom):
  //   viewInsets.bottom = ارتفاع لوحة المفاتيح.
  //   نُضيف padding أسفل المحتوى بنفس ارتفاع لوحة المفاتيح.
  //   يمنع لوحة المفاتيح من إخفاء حقل التعليق.
  // ============================================================
  void _showAddReviewDialog() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      // المستخدم غير مسجَّل → أظهر رسالة
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يجب تسجيل الدخول لإضافة تقييم')),
      );
      return; // توقف
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true, // يسمح بالنمو فوق 50% الشاشة
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)), // زوايا مستديرة للأعلى
      ),
      builder: (context) {
        // StatefulBuilder → يُعطي الـ Dialog setState() مستقل
        return StatefulBuilder(
          builder: (context, setStateModal) {
            return Padding(
              // padding يتكيف مع ارتفاع لوحة المفاتيح
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min, // الـ Column يأخذ أقل ارتفاع ممكن
                children: [
                  const Text('إضافة تقييم', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 20),

                  // ============================================================
                  // نجوم التقييم (1-5)
                  //
                  // 🔍 List.generate(5, (index) { ... }):
                  //   يُولِّد قائمة من 5 عناصر (index: 0,1,2,3,4)
                  //   كل عنصر هو IconButton نجمة.
                  //
                  // 🔍 index < _rating → منطق تلوين النجوم:
                  //   إذا _rating = 3:
                  //   index 0 (< 3) → نجمة ملوّنة ⭐
                  //   index 1 (< 3) → نجمة ملوّنة ⭐
                  //   index 2 (< 3) → نجمة ملوّنة ⭐
                  //   index 3 (≥ 3) → نجمة فارغة ☆
                  //   index 4 (≥ 3) → نجمة فارغة ☆
                  //
                  // 🔍 onPressed: () { setStateModal(() { _rating = index + 1.0; }); }
                  //   عند الضغط على نجمة الـ index:
                  //   _rating = index + 1 (لأن index يبدأ من 0، +1 يجعله 1-5)
                  //   setStateModal → يُعيد بناء الـ Dialog بالـ _rating الجديد
                  // ============================================================
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      return IconButton(
                        icon: Icon(
                          index < _rating ? Icons.star : Icons.star_border, // ملوّنة أم فارغة؟
                          color: Colors.orange,
                          size: 32,
                        ),
                        onPressed: () {
                          setStateModal(() {
                            _rating = index + 1.0; // تحديث التقييم (+1 لأن index يبدأ من 0)
                          });
                        },
                      );
                    }),
                  ),
                  const SizedBox(height: 10),

                  // حقل التعليق النصي
                  TextField(
                    controller: _commentController,
                    decoration: const InputDecoration(
                      hintText: 'اكتب تجربتك هنا...',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 3, // حقل من 3 أسطر
                  ),
                  const SizedBox(height: 20),

                  // ============================================================
                  // زر الإرسال
                  //
                  // 🔍 onPressed: async:
                  //   دالة async لأن حفظ التقييم في Firebase يستغرق وقتاً.
                  //   نستخدم await انتظار الحفظ.
                  //
                  // 🔍 if (mounted) قبل Navigator.pop:
                  //   mounted = هل الـ Widget لا يزال في الـ Widget Tree؟
                  //   قد يُغلق المستخدم الشاشة قبل انتهاء await.
                  //   إذا لم نتحقق من mounted، سيُسبِّب خطأ.
                  //   هذا أحد أكثر الأخطاء شيوعاً في Flutter.
                  // ============================================================
                  SizedBox(
                    width: double.infinity, // الزر بعرض الشاشة كاملاً
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E6F5C), // الأخضر الداكن
                        padding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                      onPressed: () async {
                        if (_commentController.text.trim().isEmpty) return; // لا إرسال بدون تعليق

                        // إنشاء Review object
                        final review = Review(
                          id: DateTime.now().millisecondsSinceEpoch.toString(),
                          userId: user.uid,
                          userName: user.displayName ?? 'مستخدم', // الاسم من Firebase Auth
                          userImage: user.photoURL,
                          rating: _rating,
                          comment: _commentController.text.trim(),
                          timestamp: DateTime.now(),
                          targetId: widget.targetId,    // widget.targetId → للوصول لـ StatefulWidget parameters
                          targetType: widget.targetType,
                        );

                        await FirebaseService().addReview(review); // حفظ في Firestore

                        if (mounted) { // تحقق قبل التعامل مع الـ Widget بعد await
                          Navigator.pop(context); // إغلاق الـ BottomSheet
                          _commentController.clear(); // مسح حقل التعليق للاستخدام التالي
                          _rating = 5.0; // إعادة التقييم للافتراضي
                        }
                      },
                      child: const Text('إرسال التقييم', style: TextStyle(color: Colors.white, fontSize: 16)),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ============================================================
  // BLOCK 4: build() — بناء الـ UI الرئيسي
  //
  // 🔍 StreamBuilder:
  //   Widget خاص يستمع لـ Stream ويُعيد البناء عند كل تحديث.
  //   stream → مصدر البيانات (Firebase Realtime Updates)
  //   builder (context, snapshot) → يُبني الـ UI بناءً على حالة البيانات:
  //
  //   snapshot.connectionState:
  //   - ConnectionState.waiting → البيانات لم تصل بعد → Loading
  //   - ConnectionState.active → البيانات تدفق بشكل طبيعي
  //
  //   snapshot.hasData → هل وصلت بيانات؟
  //   snapshot.data! → البيانات (List<Review>)
  //
  // 🔍 ListView.separated:
  //   مثل ListView.builder لكن يُضيف Separator (فاصل) بين العناصر.
  //   shrinkWrap: true → يأخذ حجم محتواه فقط (مهم داخل Column)
  //   physics: NeverScrollableScrollPhysics() → لا تمرير داخلي
  //   (التمرير للصفحة الأكبر التي تحتوي هذا الـ Widget)
  // ============================================================
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // عنوان القسم + زر "أضف تقييم"
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "التقييمات والمراجعات",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E6F5C)),
            ),
            TextButton.icon(
              onPressed: _showAddReviewDialog, // فتح نافذة إضافة تقييم
              icon: const Icon(Icons.add_comment, color: Colors.orange),
              label: const Text('أضف تقييم', style: TextStyle(color: Colors.orange)),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // StreamBuilder: يستمع لـ Firestore ويُحدِّث القائمة تلقائياً
        StreamBuilder<List<Review>>(
          stream: FirebaseService().getReviewsStream(widget.targetId, widget.targetType),
          builder: (context, snapshot) {
            // حالة التحميل: انتظار البيانات من Firebase
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            // لا توجد تقييمات بعد
            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(20.0),
                child: Center(
                  child: Text('لا توجد تقييمات حتى الآن. كن أول من يقيم!'),
                ),
              );
            }

            // عرض قائمة التقييمات
            final reviews = snapshot.data!;
            return ListView.separated(
              shrinkWrap: true, // اجعل الـ ListView يأخذ حجم محتواه فقط
              physics: const NeverScrollableScrollPhysics(), // لا تمرير مستقل
              itemCount: reviews.length,
              separatorBuilder: (context, index) => const Divider(), // خط فاصل بين التقييمات
              itemBuilder: (context, index) {
                final review = reviews[index];
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    // صورة مستخدم: إذا لم تكن موجودة → أيقونة افتراضية
                    backgroundImage: review.userImage != null ? NetworkImage(review.userImage!) : null,
                    backgroundColor: Colors.grey[300],
                    child: review.userImage == null ? const Icon(Icons.person, color: Colors.white) : null,
                  ),
                  title: Row(
                    children: [
                      Text(review.userName, style: const TextStyle(fontWeight: FontWeight.bold)),
                      const Spacer(), // دفع النجوم ليمين
                      // ============================================================
                      // عرض نجوم التقييم (للقراءة فقط - بدون onPressed)
                      //
                      // 🔍 نفس منطق List.generate في الـ Dialog:
                      //   starIndex < review.rating → نجمة ملوّنة
                      //   starIndex >= review.rating → نجمة فارغة
                      // ============================================================
                      Row(
                        children: List.generate(5, (starIndex) {
                          return Icon(
                            starIndex < review.rating ? Icons.star : Icons.star_border,
                            color: Colors.orange,
                            size: 16,
                          );
                        }),
                      ),
                    ],
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Text(review.comment), // نص التعليق
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}
