import 'package:flutter_test/flutter_test.dart';
import 'package:jobconnect/features/user/jobs/job_filters.dart';
import 'package:jobconnect/models/job.dart';

Job makeJob(
  String id, {
  String title = 'Developer',
  String companyId = 'c1',
  String location = 'Chennai',
  EmploymentType type = EmploymentType.fullTime,
  String experience = 'Fresher',
  List<String> skills = const ['Dart'],
}) {
  return Job(
    id: id,
    companyId: companyId,
    title: title,
    description: 'desc',
    location: location,
    experienceRequired: experience,
    employmentType: type,
    requiredSkills: skills,
  );
}

void main() {
  final names = {'c1': 'Alpha Co', 'c2': 'Beta Works'};
  final jobs = [
    makeJob('1', title: 'Flutter Developer', skills: ['Flutter', 'Dart']),
    makeJob(
      '2',
      title: 'Java Developer',
      companyId: 'c2',
      location: 'Madurai',
      type: EmploymentType.internship,
      experience: '1-3 years',
      skills: ['Java', 'SQL'],
    ),
    makeJob(
      '3',
      title: 'Web Developer',
      location: 'Chennai',
      skills: ['JavaScript', 'HTML'],
    ),
  ];

  List<String> ids(List<Job> list) => list.map((j) => j.id).toList();

  List<Job> run({String query = '', JobFilters filters = const JobFilters()}) {
    return applyJobFilters(
      jobs: jobs,
      query: query,
      filters: filters,
      companyNames: names,
    );
  }

  group('search', () {
    test('no query and no filters keeps every job in order', () {
      expect(ids(run()), ['1', '2', '3']);
    });
    test('matches title, skill, company and location, ignoring case', () {
      expect(ids(run(query: 'FLUTTER')), ['1']);
      expect(ids(run(query: 'sql')), ['2']);
      expect(ids(run(query: 'beta')), ['2']);
      expect(ids(run(query: 'madurai')), ['2']);
    });
    test('trims the query and returns nothing when nothing matches', () {
      expect(ids(run(query: '  dart  ')), ['1']);
      expect(run(query: 'cobol'), isEmpty);
    });
  });

  group('filters', () {
    test('location, type, experience and company narrow the list', () {
      expect(ids(run(filters: const JobFilters(location: 'Chennai'))), [
        '1',
        '3',
      ]);
      expect(
        ids(
          run(
            filters: const JobFilters(
              employmentType: EmploymentType.internship,
            ),
          ),
        ),
        ['2'],
      );
      expect(ids(run(filters: const JobFilters(experience: '1-3 years'))), [
        '2',
      ]);
      expect(ids(run(filters: const JobFilters(companyId: 'c1'))), ['1', '3']);
    });
    test('filters combine with search', () {
      expect(
        ids(
          run(
            query: 'developer',
            filters: const JobFilters(companyId: 'c1', location: 'Chennai'),
          ),
        ),
        ['1', '3'],
      );
      expect(
        ids(
          run(
            query: 'java',
            filters: const JobFilters(companyId: 'c1'),
          ),
        ),
        ['3'],
      );
    });
    test('activeCount and without', () {
      const filters = JobFilters(location: 'Chennai', companyId: 'c1');
      expect(filters.activeCount, 2);
      expect(filters.hasActive, true);
      final cleared = filters.without(location: true);
      expect(cleared.location, isNull);
      expect(cleared.companyId, 'c1');
      expect(const JobFilters().hasActive, false);
    });
  });

  group('sort', () {
    test('by title', () {
      expect(ids(run(filters: const JobFilters(sort: JobSort.title))), [
        '1',
        '2',
        '3',
      ]);
    });
    test('by company name', () {
      final sorted = run(filters: const JobFilters(sort: JobSort.company));
      expect(sorted.first.companyId, 'c1');
      expect(sorted.last.companyId, 'c2');
    });
  });
}
