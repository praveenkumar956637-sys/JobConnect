import 'package:cloud_firestore/cloud_firestore.dart';

import '../features/admin/applications/application_admin_logic.dart';
import '../models/admin_stats.dart';
import '../models/application.dart';
import '../models/company.dart';
import '../models/job_report.dart';

/// Admin-only reads and writes. The Firestore rules decide who may call
/// these; a normal user gets permission-denied.
class AdminRepository {
  AdminRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  Future<int> _count(Query<Map<String, dynamic>> query) async {
    final snapshot = await query.count().get();
    return snapshot.count ?? 0;
  }

  Future<AdminStats> fetchStats() async {
    final companies = _db.collection('companies');
    final jobs = _db.collection('jobs');
    final applications = _db.collection('applications');
    final reports = _db.collection('job_reports');

    final counts = await Future.wait<int>([
      _count(companies), // 0
      _count(companies.where('published', isEqualTo: true)), // 1
      _count(jobs.where('status', isEqualTo: 'published')), // 2
      _count(jobs.where('status', isEqualTo: 'draft')), // 3
      _count(jobs.where('status', isEqualTo: 'closed')), // 4
      _count(applications), // 5
      _count(companies.where('verificationStatus',
          isEqualTo: VerificationStatus.verified.name)), // 6
      _count(companies.where('verificationStatus',
          isEqualTo: VerificationStatus.pending.name)), // 7
      _count(reports.where('status', isEqualTo: 'pending')), // 8
      for (final status in ApplicationStatus.values)
        _count(applications.where('status', isEqualTo: status.value)), // 9..
    ]);

    return AdminStats(
      companiesTotal: counts[0],
      companiesPublished: counts[1],
      jobsPublished: counts[2],
      jobsDraft: counts[3],
      jobsClosed: counts[4],
      applicationsTotal: counts[5],
      companiesVerified: counts[6],
      companiesPending: counts[7],
      reportsPending: counts[8],
      applicationsByStatus: {
        for (var i = 0; i < ApplicationStatus.values.length; i++)
          ApplicationStatus.values[i]: counts[9 + i],
      },
    );
  }

  /// The newest applications first (live updates).
  Stream<List<JobApplication>> watchApplications({int limit = 200}) {
    return _db
        .collection('applications')
        .orderBy('appliedAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snapshot) => [
            for (final doc in snapshot.docs)
              JobApplication.fromMap(doc.id, doc.data()),
          ],
        );
  }

  /// Changes an application's status and adds a history entry.
  Future<void> updateApplicationStatus(
    String applicationId,
    ApplicationStatus status,
  ) {
    return _db.collection('applications').doc(applicationId).update({
      'status': status.value,
      'statusHistory': FieldValue.arrayUnion([
        newHistoryEntry(status, DateTime.now()),
      ]),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Sets whether a company is verified.
  Future<void> setCompanyVerification(
    String companyId,
    VerificationStatus status,
  ) {
    return _db.collection('companies').doc(companyId).update({
      'verificationStatus': status.name,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// The newest job reports first (live updates).
  Stream<List<JobReport>> watchReports({int limit = 200}) {
    return _db
        .collection('job_reports')
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snapshot) => [
            for (final doc in snapshot.docs)
              JobReport.fromMap(doc.id, doc.data()),
          ],
        );
  }

  /// Moderates a report: sets its status and the Admin's note.
  Future<void> updateReport(
    String reportId,
    ReportStatus status,
    String note,
  ) {
    return _db.collection('job_reports').doc(reportId).update({
      'status': status.value,
      'moderationNote': note.trim(),
      'resolvedAt': status == ReportStatus.pending
          ? FieldValue.delete()
          : FieldValue.serverTimestamp(),
    });
  }
}