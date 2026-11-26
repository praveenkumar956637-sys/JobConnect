import 'package:cloud_firestore/cloud_firestore.dart';

enum ApplicationStatus {
  applied('applied', 'Applied'),
  underReview('under_review', 'Under review'),
  shortlisted('shortlisted', 'Shortlisted'),
  interview('interview', 'Interview'),
  offered('offered', 'Offered'),
  rejected('rejected', 'Rejected');

  const ApplicationStatus(this.value, this.label);

  /// The text stored in Firestore.
  final String value;
  final String label;

  static ApplicationStatus fromValue(Object? value) {
    for (final status in ApplicationStatus.values) {
      if (status.value == value) return status;
    }
    return ApplicationStatus.applied;
  }
}

class StatusEntry {
  const StatusEntry({required this.status, this.at});

  final ApplicationStatus status;
  final DateTime? at;
}

class JobApplication {
  const JobApplication({
    required this.id,
    required this.jobId,
    required this.companyId,
    required this.userId,
    required this.status,
    this.appliedAt,
    this.history = const <StatusEntry>[],
    this.note,
  });

  final String id;
  final String jobId;
  final String companyId;
  final String userId;
  final ApplicationStatus status;

  /// Null only for a moment right after applying, before the server
  /// has confirmed the time.
  final DateTime? appliedAt;
  final List<StatusEntry> history;
  final String? note;

  factory JobApplication.fromMap(String id, Map<String, dynamic>? data) {
    final map = data ?? const <String, dynamic>{};
    final rawHistory = map['statusHistory'];
    final history = <StatusEntry>[];
    if (rawHistory is List) {
      for (final item in rawHistory) {
        if (item is Map) {
          final at = item['at'];
          history.add(
            StatusEntry(
              status: ApplicationStatus.fromValue(item['status']),
              at: at is Timestamp ? at.toDate() : null,
            ),
          );
        }
      }
    }
    final appliedAt = map['appliedAt'];
    final note = map['note'];
    return JobApplication(
      id: id,
      jobId: (map['jobId'] as String?) ?? '',
      companyId: (map['companyId'] as String?) ?? '',
      userId: (map['userId'] as String?) ?? '',
      status: ApplicationStatus.fromValue(map['status']),
      appliedAt: appliedAt is Timestamp ? appliedAt.toDate() : null,
      history: history,
      note: note is String && note.trim().isNotEmpty ? note : null,
    );
  }
}