import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/feedback_item.dart';

/// Sends feedback to the JobConnect team. Only admins can read it back.
class FeedbackRepository {
  FeedbackRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  Future<void> submit({
    required String uid,
    required String email,
    required String name,
    required String category,
    required String message,
  }) async {
    await _db.collection('feedback').add({
      'uid': uid,
      'email': email,
      'name': name,
      'category': category,
      'message': message.trim(),
      'status': 'new',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Admin only: the newest feedback first.
  Stream<List<FeedbackItem>> watchAll({int limit = 200}) {
    return _db
        .collection('feedback')
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snapshot) => [
            for (final doc in snapshot.docs) FeedbackItem.fromMap(doc.id, doc.data()),
          ],
        );
  }

  /// Admin only: marks one message as reviewed.
  Future<void> markReviewed(String id) {
    return _db.collection('feedback').doc(id).update({'status': 'reviewed'});
  }

  /// Admin only: how many messages are still new.
  Future<int> countNew() async {
    final result =
        await _db.collection('feedback').where('status', isEqualTo: 'new').count().get();
    return result.count ?? 0;
  }
}