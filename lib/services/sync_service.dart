import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'local_db_service.dart';

class SyncService {
  static final SyncService _instance = SyncService._internal();
  factory SyncService() => _instance;
  SyncService._internal();

  bool _isSyncing = false;

  Future<void> syncPendingTasks() async {
    if (_isSyncing) return;
    
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final localDb = LocalDbService();
    final tasks = localDb.getPendingTasks();
    
    if (tasks.isEmpty) return;

    _isSyncing = true;
    print('🔄 بدء مزامنة البيانات المعلقة (${tasks.length} مهام)...');

    final List successfulTasks = [];

    for (var task in tasks) {
      try {
        final type = task['type'];
        final data = task['data'];

        if (type == 'health_profile') {
          await FirebaseFirestore.instance.collection('health_profiles').doc(user.uid).set(data, SetOptions(merge: true));
        } else if (type == 'symptom') {
          await FirebaseFirestore.instance.collection('users').doc(user.uid).collection('symptoms').add(data);
        } else if (type == 'meal') {
          await FirebaseFirestore.instance.collection('users').doc(user.uid).collection('meals').add(data);
        }
        
        successfulTasks.add(task);
      } catch (e) {
        print('❌ فشل مزامنة مهمة: $e');
        // نتوقف هنا ونحاول لاحقاً لتجنب استهلاك البطارية إذا كان الإنترنت مقطوعاً فعلاً
        break; 
      }
    }

    // حذف المهام التي تمت مزامنتها بنجاح
    if (successfulTasks.isNotEmpty) {
      final remainingTasks = tasks.where((t) => !successfulTasks.contains(t)).toList();
      await localDb.clearPendingTasks();
      for (var t in remainingTasks) {
        await localDb.addPendingTask(t['type'], t['data']);
      }
      print('✅ تمت مزامنة ${successfulTasks.length} مهام بنجاح.');
    }

    _isSyncing = false;
  }
}
