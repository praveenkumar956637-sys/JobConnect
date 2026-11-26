import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/application.dart';
import '../models/job.dart';

class ApplicationRepository {
  ApplicationRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  /// All of this user's applications, newest first.
  Stream<List<JobApplication>> watchMine(String uid) {
    return _db
        .collection('applications')
        .where('userId', isEqualTo: uid)
        .snapshots()
        .map((snapshot) {
      final list = [
        for (final doc in snapshot.docs)
          JobApplication.fromMap(doc.id, doc.data()),
      ];
      // A null time means "just applied", so it sorts first.
      list.sort((a, b) {
        final first = a.appliedAt;
        final second = b.appliedAt;
        if (first == null && second == null) return 0;
        if (first == null) return -1;
        if (second == null) return 1;
        return second.compareTo(first);
      });
      return list;
    });
  }

  /// Applies to a job. The id is "{uid}_{jobId}", so the rules reject a
  /// second application to the same job.
  Future<void> apply({
    required String uid,
    required Job job,
    String? note,
  }) {
    final trimmed = note?.trim() ?? '';
    return _db.collection('applications').doc('${uid}_${job.id}').set({
      'jobId': job.id,
      'companyId': job.companyId,
      'userId': uid,
      'status': ApplicationStatus.applied.value,
      'appliedAt': FieldValue.serverTimestamp(),
      // Server timestamps are not allowed inside lists, so this one uses
      // the device clock.
      'statusHistory': [
        {
          'status': ApplicationStatus.applied.value,
          'at': Timestamp.now(),
        },
      ],
      if (trimmed.isNotEmpty) 'note': trimmed,
    });
  }
}