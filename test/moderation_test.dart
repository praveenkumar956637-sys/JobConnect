import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobconnect/features/admin/moderation/moderation_logic.dart';
import 'package:jobconnect/models/company.dart';
import 'package:jobconnect/models/job_report.dart';

JobReport report(String id, ReportStatus status) => JobReport(
      id: id,
      jobId: 'j',
      reporterUid: 'u',
      reason: 'scam',
      status: status,
    );

Company company(String id, String name, VerificationStatus status) => Company(
      id: id,
      name: name,
      industry: 'IT',
      location: 'Chennai',
      description: 'd',
      verificationStatus: status,
    );

void main() {
  group('ReportStatus', () {
    test('every stored value maps back, unknown falls back to pending', () {
      for (final status in ReportStatus.values) {
        expect(ReportStatus.fromValue(status.value), status);
      }
      expect(ReportStatus.fromValue('???'), ReportStatus.pending);
      expect(ReportStatus.fromValue(null), ReportStatus.pending);
    });
    test('uses the stored names the rules expect', () {
      expect(ReportStatus.values.map((s) => s.value).toList(),
          ['pending', 'resolved', 'rejected']);
    });
  });

  group('reportReasonLabel', () {
    test('known and unknown reasons', () {
      expect(reportReasonLabel('scam'), 'Looks like a scam');
      expect(reportReasonLabel('fake_company'), 'Fake company');
      expect(reportReasonLabel('anything else'), 'Something else');
    });
  });

  group('JobReport.fromMap', () {
    test('reads a complete document', () {
      final when = DateTime.utc(2026, 10, 30, 9);
      final parsed = JobReport.fromMap('u_j', {
        'jobId': 'j1',
        'reporterUid': 'u1',
        'reason': 'misleading',
        'status': 'resolved',
        'description': '  Pay is fake  ',
        'createdAt': Timestamp.fromDate(when),
        'moderationNote': 'Closed the job',
        'resolvedAt': Timestamp.fromDate(when),
      });
      expect(parsed.jobId, 'j1');
      expect(parsed.status, ReportStatus.resolved);
      expect(parsed.description, 'Pay is fake');
      expect(parsed.createdAt!.toUtc(), when);
      expect(parsed.moderationNote, 'Closed the job');
    });

    test('survives missing fields and null data', () {
      final parsed = JobReport.fromMap('x', {'description': '   '});
      expect(parsed.reason, 'other');
      expect(parsed.status, ReportStatus.pending);
      expect(parsed.description, isNull);
      expect(parsed.createdAt, isNull);
      expect(JobReport.fromMap('y', null).jobId, '');
    });
  });

  group('filters', () {
    test('filterReports', () {
      final all = [
        report('1', ReportStatus.pending),
        report('2', ReportStatus.resolved),
        report('3', ReportStatus.pending),
      ];
      expect(filterReports(all, null).length, 3);
      expect(filterReports(all, ReportStatus.pending).map((r) => r.id), ['1', '3']);
      expect(filterReports(all, ReportStatus.rejected), isEmpty);
    });

    test('filterCompanies filters and sorts by name', () {
      final all = [
        company('1', 'Zeta', VerificationStatus.verified),
        company('2', 'alpha', VerificationStatus.unverified),
        company('3', 'Beta', VerificationStatus.verified),
      ];
      expect(filterCompanies(all, null).map((c) => c.id), ['2', '3', '1']);
      expect(
        filterCompanies(all, VerificationStatus.verified).map((c) => c.id),
        ['3', '1'],
      );
      expect(filterCompanies(all, VerificationStatus.rejected), isEmpty);
    });
  });
}