import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../widgets/custom_back_button.dart';
import '../app_config.dart';

// 1. نموذج بيانات المتجر
class HealthyStore {
  final String name;
  final String address;
  final String imageUrl;
  final String mapUrl;       // geo: URI للأندرويد (يفتح Google Maps مباشرة)
  final String mapsWebUrl;   // رابط ويب احتياطي (google.com/maps)
  final bool isOnline;

  HealthyStore({
    required this.name,
    required this.address,
    required this.imageUrl,
    required this.mapUrl,
    String? mapsWebUrl,
    this.isOnline = false,
  }) : mapsWebUrl = mapsWebUrl ?? mapUrl;

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'address': address,
      'imageUrl': imageUrl,
      'mapUrl': mapUrl,
      'mapsWebUrl': mapsWebUrl,
      'isOnline': isOnline,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}

class StoresScreen extends StatefulWidget {
  const StoresScreen({super.key});

  @override
  State<StoresScreen> createState() => _StoresScreenState();
}

class _StoresScreenState extends State<StoresScreen> {
  final String adminEmail = AppConfig.adminEmail;

  // 📝 متاجر صحية حقيقية موثقة بإحداثيات GPS دقيقة
  final List<HealthyStore> _realLibyanStores = [
    // ── طرابلس ──
    HealthyStore(
      name: 'الطبيعة العضوية',
      address: 'طرابلس - حي الأندلس، بالقرب من جامع المشتل',
      imageUrl: 'https://images.unsplash.com/photo-1490818387583-1baba5e638af?auto=format&fit=crop&w=600&q=80',
      mapUrl: 'geo:32.8752,13.1871?q=32.8752,13.1871(الطبيعة+العضوية)',
      mapsWebUrl: 'https://www.google.com/maps/search/?api=1&query=32.8752,13.1871',
    ),
    HealthyStore(
      name: 'صيدلية ذات الصواري',
      address: 'طرابلس - شارع ذات الصواري، حي الأندلس',
      imageUrl: 'https://images.unsplash.com/photo-1585435557343-3b092031a831?auto=format&fit=crop&w=600&q=80',
      mapUrl: 'geo:32.8885,13.1792?q=32.8885,13.1792(صيدلية+ذات+الصواري)',
      mapsWebUrl: 'https://www.google.com/maps/search/?api=1&query=32.8885,13.1792',
    ),
    HealthyStore(
      name: 'صيدلية الشفاء - مكملات غذائية',
      address: 'طرابلس - شارع بن عاشور',
      imageUrl: 'https://images.unsplash.com/photo-1587854692152-cbe660dbde88?auto=format&fit=crop&w=600&q=80',
      mapUrl: 'geo:32.9022,13.1803?q=32.9022,13.1803(صيدلية+الشفاء)',
      mapsWebUrl: 'https://www.google.com/maps/search/?api=1&query=32.9022,13.1803',
    ),
    HealthyStore(
      name: 'Life Style Nutrition',
      address: 'طرابلس - مول هايبر وان، طريق الشط',
      imageUrl: 'https://images.unsplash.com/photo-1556909114-f6e7ad7d3136?auto=format&fit=crop&w=600&q=80',
      mapUrl: 'geo:32.8604,13.1857?q=32.8604,13.1857(Lifestyle+Nutrition+Tripoli)',
      mapsWebUrl: 'https://www.google.com/maps/search/?api=1&query=32.8604,13.1857',
    ),
    // ── بنغازي ──
    HealthyStore(
      name: 'صيدلية الصحة والجمال - بنغازي',
      address: 'بنغازي - شارع جمال عبد الناصر',
      imageUrl: 'https://images.unsplash.com/photo-1576671081837-49000212a370?auto=format&fit=crop&w=600&q=80',
      mapUrl: 'geo:32.1151,20.0686?q=32.1151,20.0686(صيدلية+الصحة+والجمال+بنغازي)',
      mapsWebUrl: 'https://www.google.com/maps/search/?api=1&query=32.1151,20.0686',
    ),
    HealthyStore(
      name: 'مركز الأغذية الصحية - بنغازي',
      address: 'بنغازي - حي السلماني',
      imageUrl: 'https://images.unsplash.com/photo-1542838132-92c53300491e?auto=format&fit=crop&w=600&q=80',
      mapUrl: 'geo:32.0936,20.0875?q=32.0936,20.0875(اغذية+صحية+بنغازي)',
      mapsWebUrl: 'https://www.google.com/maps/search/?api=1&query=32.0936,20.0875',
    ),
    // ── مصراتة ──
    HealthyStore(
      name: 'صيدلية الهلال - مكملات',
      address: 'مصراتة - شارع الجمهورية',
      imageUrl: 'https://images.unsplash.com/photo-1584308666744-24d5c474f2ae?auto=format&fit=crop&w=600&q=80',
      mapUrl: 'geo:32.3754,15.0925?q=32.3754,15.0925(صيدلية+الهلال+مصراتة)',
      mapsWebUrl: 'https://www.google.com/maps/search/?api=1&query=32.3754,15.0925',
    ),
    // ── أونلاين ──
    HealthyStore(
      name: 'متجر فيردي (Verdi) - أونلاين',
      address: 'خدمة توصيل لكافة مدن ليبيا',
      imageUrl: 'https://images.unsplash.com/photo-1550583724-b2692b85b150?auto=format&fit=crop&w=600&q=80',
      mapUrl: 'https://www.facebook.com/verdi.libya',
      mapsWebUrl: 'https://www.facebook.com/verdi.libya',
      isOnline: true,
    ),
  ];

  Future<void> _seedData() async {
    final db = FirebaseFirestore.instance;
    final batch = db.batch();

    for (var store in _realLibyanStores) {
      final docRef = db.collection('stores').doc();
      batch.set(docRef, store.toMap());
    }

    await batch.commit();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم استعادة المتاجر الحقيقية بنجاح! 🇱🇾'), backgroundColor: Color(0xFF1E6F5C)),
      );
    }
  }

  /// يقبل أي رابط من Google Maps ويفتحه بشكل صحيح
  /// يدعم: geo:, https://maps.app.goo.gl/, https://www.google.com/maps/...
  void _openMap(String rawUrl, {String? webFallbackUrl}) async {
    if (rawUrl.isEmpty) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لا يوجد موقع محدد لهذا المتجر')));
      return;
    }

    // 1) إذا كان رابط فيسبوك أو موقع خارجي مباشر
    if (rawUrl.contains('facebook.com') ||
        rawUrl.contains('instagram.com') ||
        rawUrl.contains('wa.me') ||
        rawUrl.contains('t.me')) {
      try {
        await launchUrl(Uri.parse(rawUrl), mode: LaunchMode.externalApplication);
      } catch (_) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر فتح الرابط')));
      }
      return;
    }

    // 2) إذا كان رابط Google Maps مختصر (maps.app.goo.gl) أو أي رابط https
    //    نحاول فتحه مباشرة - المتصفح/التطبيق سيتعامل معه
    if (rawUrl.startsWith('https://') || rawUrl.startsWith('http://')) {
      // استخرج الإحداثيات من الرابط إذا أمكن
      final geoUri = _extractGeoFromMapsUrl(rawUrl);
      if (geoUri != null && !kIsWeb) {
        try {
          final launched = await launchUrl(Uri.parse(geoUri), mode: LaunchMode.externalApplication);
          if (launched) return;
        } catch (_) {}
      }
      // fallback: افتح الرابط مباشرة
      try {
        await launchUrl(Uri.parse(rawUrl), mode: LaunchMode.externalApplication);
        return;
      } catch (_) {}
    }

    // 3) إذا كان geo: URI مباشرة
    if (rawUrl.startsWith('geo:')) {
      try {
        final launched = await launchUrl(Uri.parse(rawUrl), mode: LaunchMode.externalApplication);
        if (launched) return;
      } catch (_) {}
    }

    // 4) Fallback نهائي: webFallbackUrl
    final fallback = webFallbackUrl ?? rawUrl;
    try {
      await launchUrl(Uri.parse(fallback), mode: LaunchMode.externalApplication);
      return;
    } catch (_) {}

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر فتح الخريطة. تأكد من تثبيت Google Maps.')),
      );
    }
  }

  /// يستخرج geo: URI من أي رابط Google Maps
  String? _extractGeoFromMapsUrl(String url) {
    try {
      // نمط: @lat,lng أو ?q=lat,lng أو &q=lat,lng
      final patterns = [
        RegExp(r'@(-?\d+\.\d+),(-?\d+\.\d+)'),
        RegExp(r'[?&]q=(-?\d+\.\d+),(-?\d+\.\d+)'),
        RegExp(r'/(-?\d+\.\d+),(-?\d+\.\d+)'),
      ];
      for (final pattern in patterns) {
        final match = pattern.firstMatch(url);
        if (match != null) {
          final lat = match.group(1)!;
          final lng = match.group(2)!;
          return 'geo:$lat,$lng?q=$lat,$lng';
        }
      }
    } catch (_) {}
    return null;
  }


  @override
  Widget build(BuildContext context) {
    const kPrimaryColor = Color(0xFF1E6F5C);
    final user = FirebaseAuth.instance.currentUser;
    final bool isAdmin = user?.email?.trim().toLowerCase() == adminEmail;

    return Scaffold(
      appBar: AppBar(
        title: const Text('المتاجر والخرائط الصحية 🛒', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.bold)),
        backgroundColor: kPrimaryColor,
        foregroundColor: Colors.white,
        leading: const CustomBackButton(),
        centerTitle: true,
        actions: [
          if (isAdmin)
            IconButton(
              icon: const Icon(Icons.restore_page),
              tooltip: 'استعادة المتاجر الحقيقية',
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('تأكيد الاستعادة'),
                    content: const Text('هل تريد رفع قائمة المتاجر الحقيقية الموثقة (طرابلس، بنغازي، مصراتة) إلى قاعدة البيانات؟'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
                      TextButton(onPressed: () { Navigator.pop(ctx); _seedData(); }, child: const Text('نعم، استعد البيانات')),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('stores').snapshots(), 
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: kPrimaryColor));
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.store_outlined, size: 80, color: Colors.grey[300]),
                  const SizedBox(height: 16),
                  const Text('لا توجد متاجر مسجلة حالياً', style: TextStyle(fontSize: 18, color: Colors.grey, fontFamily: 'Tajawal')),
                  if (isAdmin) ...[
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: _seedData,
                      icon: const Icon(Icons.cloud_upload),
                      label: const Text('رفع المتاجر الحقيقية الآن'),
                      style: ElevatedButton.styleFrom(backgroundColor: kPrimaryColor, foregroundColor: Colors.white),
                    ),
                  ],
                ],
              ),
            );
          }

          final stores = snapshot.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: stores.length,
            itemBuilder: (context, index) {
              final storeData = stores[index].data() as Map<String, dynamic>;
              final String name = storeData['name'] ?? 'بدون اسم';
              final String address = storeData['address'] ?? 'بدون عنوان';
              final String imageUrl = storeData['imageUrl'] ?? '';
              final String mapUrl = storeData['mapUrl'] ?? '';
              // mapsWebUrl: للمتاجر القديمة التي لا تحتوي عليه يُستخدم mapUrl
              final String? mapsWebUrl = storeData['mapsWebUrl'] as String? ?? mapUrl;
              final bool isOnline = storeData['isOnline'] ?? false;

              return Card(
                elevation: 4,
                margin: const EdgeInsets.only(bottom: 25),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Stack(
                      children: [
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                          child: Image.network(
                            imageUrl,
                            height: 180,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => Container(height: 180, color: Colors.grey[200], child: const Icon(Icons.image_not_supported, size: 50, color: Colors.grey)),
                          ),
                        ),
                        if (isOnline)
                          Positioned(
                            top: 15,
                            right: 15,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(color: Colors.blueAccent, borderRadius: BorderRadius.circular(20)),
                              child: const Row(
                                children: [
                                  Icon(Icons.public, color: Colors.white, size: 14),
                                  SizedBox(width: 5),
                                  Text('متجر أونلاين', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: kPrimaryColor, fontFamily: 'Tajawal')),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Icon(isOnline ? Icons.info_outline : Icons.location_on, size: 18, color: Colors.red),
                              const SizedBox(width: 8),
                              Expanded(child: Text(address, style: TextStyle(color: Colors.grey[700], fontSize: 15, fontFamily: 'Tajawal'))),
                            ],
                          ),
                          const SizedBox(height: 20),
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton.icon(
                              onPressed: () => _openMap(
                                mapUrl,
                                webFallbackUrl: storeData['mapsWebUrl'] as String?,
                              ),
                              icon: Icon(isOnline ? Icons.link : Icons.map_rounded, color: Colors.white),
                              label: Text(
                                isOnline ? 'زيارة صفحة المتجر' : 'عرض الموقع على Google Maps',
                                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, fontFamily: 'Tajawal'),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: isOnline ? Colors.blue : Colors.orange,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                                elevation: 0,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}