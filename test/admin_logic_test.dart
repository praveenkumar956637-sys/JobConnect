import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobconnect/features/admin/applications/application_admin_logic.dart';
import 'package:jobconnect/models/admin_stats.dart';
import 'package:jobconnect/models/application.dart';

JobApplication app(String id, ApplicationStatus status) => JobApplication(
      id: id,
      jobId: 'j',
      companyId: 'c',
      userId: 'u',
      status: status,
    );

void main() {
  group('filterApplications', () {
    final all = [
      app('1', ApplicationStatus.applied),
      app('2', ApplicationStatus.offered),
      app('3', ApplicationStatus.applied),
    ];
    test('null status keeps everything', () {
      expect(filterApplications(all, null).length, 3);
    });
    test('a status keeps only matching applications', () {
      expect(
        filterApplications(all, ApplicationStatus.applied).map((a) => a.id),
        ['1', '3'],
      );
      expect(filterApplications(all, ApplicationStatus.rejected), isEmpty);
    });
  });

  test('newHistoryEntry matches what the rules and the app expect', () {
    final when = DateTime.utc(2026, 10, 30, 12);
    final entry = newHistoryEntry(ApplicationStatus.interview, when);
    expect(entry['status'], 'interview');
    expect((entry['at']! as Timestamp).toDate().toUtc(), when);
    expect(entry.keys.toSet(), {'status', 'at'});
  });

  test('shortId shortens long ids only', () {
    expect(shortId('abc'), 'abc');
    expect(shortId('12345678'), '12345678');
    expect(shortId('123456789abc'), '12345678...');
  });

  test('AdminStats totals', () {
    const stats = AdminStats(
      companiesTotal: 70,
      companiesPublished: 60,
      jobsPublished: 50,
      jobsDraft: 15,
      jobsClosed: 5,
      applicationsTotal: 6,
      applicationsByStatus: {
        ApplicationStatus.applied: 2,
        ApplicationStatus.underReview: 1,
        ApplicationStatus.offered: 3,
      },
    );
    expect(stats.jobsTotal, 70);
    expect(stats.inProgress, 3);
    expect(stats.countFor(ApplicationStatus.offered), 3);
    expect(stats.countFor(ApplicationStatus.rejected), 0);
  });
}