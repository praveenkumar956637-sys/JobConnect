import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobconnect/models/job.dart';

void main() {
  group('Job.fromMap', () {
    test('handles missing and wrong-typed fields without crashing', () {
      final job = Job.fromMap('j1', {
        'title': 5,
        'requiredSkills': ['Flutter', 3, null, 'Dart'],
        'responsibilities': 'not a list',
        'salaryMin': 'lots',
        'status': 'bogus',
        'workArrangement': 'moon',
        'employmentType': 'forever',
      });
      expect(job.id, 'j1');
      expect(job.title, '');
      expect(job.requiredSkills, ['Flutter', 'Dart']);
      expect(job.responsibilities, isEmpty);
      expect(job.salaryMin, isNull);
      expect(job.status, JobStatus.draft);
      expect(job.workArrangement, WorkArrangement.onsite);
      expect(job.employmentType, EmploymentType.fullTime);
    });

    test('handles a null map', () {
      final job = Job.fromMap('x', null);
      expect(job.title, '');
      expect(job.requiredSkills, isEmpty);
      expect(job.isDemo, false);
    });

    test('reads valid data including timestamps', () {
      final created = DateTime.utc(2026, 10, 28, 12);
      final job = Job.fromMap('j2', {
        'companyId': 'c1',
        'title': 'Flutter Developer (Sample)',
        'description': 'Demo',
        'location': 'Chennai',
        'workArrangement': 'hybrid',
        'employmentType': 'part_time',
        'salaryMin': 300000,
        'salaryMax': 500000,
        'requiredSkills': ['Flutter', 'Dart'],
        'experienceRequired': 'Fresher',
        'status': 'published',
        'isDemo': true,
        'createdAt': Timestamp.fromDate(created),
      });
      expect(job.companyId, 'c1');
      expect(job.workArrangement, WorkArrangement.hybrid);
      expect(job.employmentType, EmploymentType.partTime);
      expect(job.status, JobStatus.published);
      expect(job.isDemo, true);
      expect(job.createdAt?.toUtc(), created);
    });
  });

  test('toMap contains only the fields the Firestore rules allow', () {
    const job = Job(
      id: 'j1',
      companyId: 'c1',
      title: '  Dev ',
      description: 'Demo',
      location: 'Chennai',
      experienceRequired: 'Fresher',
      requiredSkills: ['Flutter'],
      employmentType: EmploymentType.internship,
    );
    final map = job.toMap();
    expect(map.keys.toSet(), {
      'companyId',
      'title',
      'description',
      'responsibilities',
      'location',
      'workArrangement',
      'employmentType',
      'salaryMin',
      'salaryMax',
      'requiredSkills',
      'experienceRequired',
      'status',
      'isDemo',
    });
    expect(map['title'], 'Dev');
    expect(map['employmentType'], 'internship');
    expect(map['status'], 'draft');
  });

  group('Job.salaryText', () {
    Job withSalary(num? min, num? max) => Job(
          id: 'j',
          companyId: 'c',
          title: 't',
          description: 'd',
          location: 'l',
          experienceRequired: 'e',
          salaryMin: min,
          salaryMax: max,
        );

    test('is null when no salary was supplied', () {
      expect(withSalary(null, null).salaryText, isNull);
    });
    test('shows only what was supplied', () {
      expect(withSalary(300000, 500000).salaryText,
          '\u20B9300000 - \u20B9500000 / year');
      expect(withSalary(300000, null).salaryText, 'From \u20B9300000 / year');
      expect(withSalary(null, 500000).salaryText, 'Up to \u20B9500000 / year');
    });
  });
}