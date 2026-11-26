import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobconnect/core/utils/date_text.dart';
import 'package:jobconnect/models/application.dart';

void main() {
  group('ApplicationStatus', () {
    test('every stored value maps back to its status', () {
      for (final status in ApplicationStatus.values) {
        expect(ApplicationStatus.fromValue(status.value), status);
      }
    });
    test('unknown or missing values fall back to applied', () {
      expect(ApplicationStatus.fromValue('banana'), ApplicationStatus.applied);
      expect(ApplicationStatus.fromValue(null), ApplicationStatus.applied);
    });
    test('the six statuses use the stored names the rules expect', () {
      expect(
        ApplicationStatus.values.map((s) => s.value).toList(),
        ['applied', 'under_review', 'shortlisted', 'interview', 'offered', 'rejected'],
      );
    });
  });

  group('JobApplication.fromMap', () {
    test('reads a complete document', () {
      final when = DateTime.utc(2026, 10, 29, 10);
      final application = JobApplication.fromMap('u1_j1', {
        'jobId': 'j1',
        'companyId': 'c1',
        'userId': 'u1',
        'status': 'interview',
        'appliedAt': Timestamp.fromDate(when),
        'statusHistory': [
          {'status': 'applied', 'at': Timestamp.fromDate(when)},
          {'status': 'interview', 'at': Timestamp.fromDate(when)},
        ],
        'note': 'Hello',
      });
      expect(application.id, 'u1_j1');
      expect(application.status, ApplicationStatus.interview);
      expect(application.appliedAt!.toUtc(), when);
      expect(application.history.length, 2);
      expect(application.history.last.status, ApplicationStatus.interview);
      expect(application.note, 'Hello');
    });

    test('survives missing and malformed fields', () {
      final application = JobApplication.fromMap('x', {
        'statusHistory': ['not a map', 5],
        'note': '   ',
      });
      expect(application.jobId, '');
      expect(application.status, ApplicationStatus.applied);
      expect(application.appliedAt, isNull);
      expect(application.history, isEmpty);
      expect(application.note, isNull);
      expect(JobApplication.fromMap('y', null).userId, '');
    });
  });

  test('formatDate gives day, short month and year', () {
    expect(formatDate(DateTime(2026, 10, 29, 12)), '29 Oct 2026');
    expect(formatDate(DateTime(2027, 1, 5, 12)), '5 Jan 2027');
  });
}