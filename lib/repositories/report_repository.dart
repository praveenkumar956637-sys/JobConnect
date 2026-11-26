import 'package:cloud_firestore/cloud_firestore.dart';

enum ReportReason {
  scam('scam', 'Looks like a scam'),
  misleading('misleading', 'Misleading information'),
  fakeCompany('fake_company', 'Fake company'),
  inappropriate('inappropriate', 'Inappropriate content'),
  other('other', 'Something else');

  const ReportReason(this.value, this.label);

  final String value;
  final String label;
}

class ReportRepository {
  ReportRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  /// One report per user per job (id "{uid}_{jobId}").
  Future<void> report({
    required String uid,
    required String jobId,
    required ReportReason reason,
    String? description,
  }) {
    final trimmed = description?.trim() ?? '';
    return _db.collection('job_reports').doc('${uid}_$jobId').set({
      'jobId': jobId,
      'reporterUid': uid,
      'reason': reason.value,
      'createdAt': FieldValue.serverTimestamp(),
      'status': 'pending',
      if (trimmed.isNotEmpty) 'description': trimmed,
    });
  }
}