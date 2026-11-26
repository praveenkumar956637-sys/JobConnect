import 'package:cloud_firestore/cloud_firestore.dart';

import '../repositories/report_repository.dart';

enum ReportStatus {
  pending('pending', 'Pending'),
  resolved('resolved', 'Resolved'),
  rejected('rejected', 'Rejected');

  const ReportStatus(this.value, this.label);

  /// The text stored in Firestore.
  final String value;
  final String label;

  static ReportStatus fromValue(Object? value) {
    for (final status in ReportStatus.values) {
      if (status.value == value) return status;
    }
    return ReportStatus.pending;
  }
}

/// A readable name for a stored reason code.
String reportReasonLabel(String value) {
  for (final reason in ReportReason.values) {
    if (reason.value == value) return reason.label;
  }
  return ReportReason.other.label;
}

class JobReport {
  const JobReport({
    required this.id,
    required this.jobId,
    required this.reporterUid,
    required this.reason,
    required this.status,
    this.description,
    this.createdAt,
    this.moderationNote,
    this.resolvedAt,
  });

  final String id;
  final String jobId;
  final String reporterUid;
  final String reason;
  final ReportStatus status;
  final String? description;
  final DateTime? createdAt;
  final String? moderationNote;
  final DateTime? resolvedAt;

  factory JobReport.fromMap(String id, Map<String, dynamic>? data) {
    final map = data ?? const <String, dynamic>{};
    String? text(Object? value) =>
        value is String && value.trim().isNotEmpty ? value.trim() : null;
    DateTime? time(Object? value) => value is Timestamp ? value.toDate() : null;

    return JobReport(
      id: id,
      jobId: (map['jobId'] as String?) ?? '',
      reporterUid: (map['reporterUid'] as String?) ?? '',
      reason: (map['reason'] as String?) ?? 'other',
      status: ReportStatus.fromValue(map['status']),
      description: text(map['description']),
      createdAt: time(map['createdAt']),
      moderationNote: text(map['moderationNote']),
      resolvedAt: time(map['resolvedAt']),
    );
  }
}