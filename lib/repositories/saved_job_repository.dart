import 'package:cloud_firestore/cloud_firestore.dart';

/// Each user's saved jobs live under saved_jobs/{uid}/items/{jobId}.
class SavedJobRepository {
  SavedJobRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _items(String uid) =>
      _db.collection('saved_jobs').doc(uid).collection('items');

  Stream<Set<String>> watchIds(String uid) {
    return _items(uid).snapshots().map(
          (snapshot) => {for (final doc in snapshot.docs) doc.id},
        );
  }

  Future<void> save(String uid, String jobId) {
    return _items(uid).doc(jobId).set({
      'jobId': jobId,
      'savedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> unsave(String uid, String jobId) {
    return _items(uid).doc(jobId).delete();
  }
}