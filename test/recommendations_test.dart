import 'package:flutter_test/flutter_test.dart';
import 'package:jobconnect/features/career/recommendations.dart';
import 'package:jobconnect/models/job.dart';

Job makeJob(String id, List<String> skills) => Job(
      id: id,
      companyId: 'c',
      title: 'Job $id',
      description: 'd',
      location: 'Chennai',
      experienceRequired: 'Fresher',
      employmentType: EmploymentType.fullTime,
      requiredSkills: skills,
    );

void main() {
  final jobs = [
    makeJob('1', ['Java', 'SQL']),
    makeJob('2', ['Flutter', 'Dart']),
    makeJob('3', ['Flutter', 'Dart', 'Firebase', 'Git']),
    makeJob('4', ['Flutter']),
    makeJob('5', ['Excel']),
  ];

  test('no skills means no recommendations', () {
    expect(recommendJobs(jobs: jobs, userSkills: const []), isEmpty);
  });

  test('jobs with no shared skill are left out', () {
    final ids = recommendJobs(jobs: jobs, userSkills: ['Flutter'])
        .map((r) => r.job.id)
        .toList();
    expect(ids, isNot(contains('1')));
    expect(ids, isNot(contains('5')));
  });

  test('best match first, ties keep the newest-first order', () {
    final ids = recommendJobs(jobs: jobs, userSkills: ['Flutter', 'Dart'])
        .map((r) => r.job.id)
        .toList();
    // job 2: 100%, job 4: 100%, job 3: 50%
    expect(ids, ['2', '4', '3']);
  });

  test('the limit is respected', () {
    final result =
        recommendJobs(jobs: jobs, userSkills: ['Flutter', 'Dart'], limit: 2);
    expect(result.length, 2);
  });

  test('skill aliases count', () {
    final result = recommendJobs(
      jobs: [makeJob('a', ['JavaScript'])],
      userSkills: ['js'],
    );
    expect(result.single.match.percent, 100);
  });
}