import 'package:flutter_test/flutter_test.dart';
import 'package:jobconnect/models/company.dart';
import 'package:jobconnect/models/job.dart';
import 'package:jobconnect/repositories/company_repository.dart';
import 'package:jobconnect/repositories/job_repository.dart';
import 'package:jobconnect/services/job_import_logic.dart';
import 'package:jobconnect/services/job_import_service.dart';

const _tcs = Company(
  id: 'c_tcs',
  name: 'TCS',
  industry: 'IT',
  location: 'Mumbai',
  description: 'TCS.',
  website: 'https://www.tcs.com',
  careersUrl: 'https://www.tcs.com/careers',
);

const _amazon = Company(
  id: 'c_amazon',
  name: 'Amazon',
  industry: 'Tech',
  location: 'Seattle',
  description: 'Amazon.',
  website: 'https://www.amazon.com',
  careersUrl: 'https://www.amazon.jobs',
);

const _demo = Company(
  id: 'demo_c1',
  name: 'Sample Co',
  industry: 'IT',
  location: 'X',
  description: 'Demo.',
  isDemo: true,
);

String line({
  String company = 'TCS',
  String title = 'Software Engineer',
  String location = 'Chennai',
  String work = 'onsite',
  String type = 'full_time',
  String exp = '0-2 years',
  String skills = 'Java, SQL',
  String desc = 'A real job description that is long enough.',
  String link = 'https://www.tcs.com/careers/jobs/123',
}) =>
    [company, title, location, work, type, exp, skills, desc, link].join(' | ');

List<ImportRow> parse(
  String text, {
  List<Job> existing = const <Job>[],
  List<Company> companies = const [_tcs, _amazon, _demo],
}) =>
    parseJobImport(text, companies: companies, existing: existing);

class _FakeJobs implements JobStore {
  _FakeJobs([List<Job>? existing]) : existing = existing ?? <Job>[];
  final List<Job> existing;
  final List<Job> saved = [];

  @override
  Future<List<Job>> fetchAll() async => [...existing, ...saved];

  @override
  Future<int> addMany(List<Job> jobs) async {
    saved.addAll(jobs);
    return jobs.length;
  }
}

class _FakeCompanies implements CompanyStore {
  @override
  Future<List<Company>> fetchAll() async => [_tcs, _amazon];

  @override
  Future<int> addMany(List<Company> companies) async => 0;
}

void main() {
  group('parseJobImport: valid rows', () {
    test('a good row becomes a ready draft job', () {
      final rows = parse(line());
      expect(rows.length, 1);
      final row = rows.single;
      expect(row.state, ImportRowState.ok);
      expect(row.importable, isTrue);
      final job = row.job!;
      expect(job.companyId, 'c_tcs');
      expect(job.title, 'Software Engineer');
      expect(job.requiredSkills, ['Java', 'SQL']);
      expect(job.applyUrl, 'https://www.tcs.com/careers/jobs/123');
      expect(job.salaryMin, isNull);
      expect(job.status, JobStatus.draft);
      expect(job.sourceVerified, isFalse);
    });

    test('company names match ignoring case and punctuation', () {
      expect(parse(line(company: 'tcs')).single.importable, isTrue);
      expect(parse(line(company: 'T.C.S')).single.importable, isTrue);
    });

    test('work and type accept common spellings', () {
      final row = parse(line(work: 'On-site', type: 'Full-time')).single;
      expect(row.job!.workArrangement, WorkArrangement.onsite);
      expect(row.job!.employmentType, EmploymentType.fullTime);
      expect(parse(line(work: 'Hybrid', type: 'internship')).single.job!.employmentType,
          EmploymentType.internship);
      expect(parse(line(work: 'remote', type: 'part time')).single.job!.workArrangement,
          WorkArrangement.remote);
    });

    test('comments, blank lines and a header line are skipped', () {
      final text = [
        '# a comment',
        '',
        'Company | Job title | Location | Work | Type | Experience | Skills | Description | Link',
        line(),
        '   ',
        '# another',
        line(title: 'Data Analyst', link: 'https://www.tcs.com/careers/jobs/456'),
      ].join('\n');
      final rows = parse(text);
      expect(rows.length, 2);
      expect(rows.every((r) => r.importable), isTrue);
    });

    test('Windows line endings work', () {
      final rows = parse('${line()}\r\n${line(title: "Tester", link: "https://www.tcs.com/careers/jobs/9")}\r\n');
      expect(rows.length, 2);
    });
  });

  group('parseJobImport: problems', () {
    test('wrong number of columns', () {
      final row = parse('TCS | Engineer | Chennai').single;
      expect(row.state, ImportRowState.error);
      expect(row.errors.single, contains('Expected 9 columns'));
      expect(row.job, isNull);
    });

    test('unknown company', () {
      final row = parse(line(company: 'Nobody Ltd')).single;
      expect(row.state, ImportRowState.error);
      expect(row.errors.join(), contains('not in JobConnect'));
    });

    test('demo company is rejected', () {
      expect(parse(line(company: 'Sample Co')).single.errors.join(),
          contains('demo company'));
    });

    test('the link must be https', () {
      for (final bad in [
        'http://www.tcs.com/jobs/1',
        'javascript:alert(1)',
        'www.tcs.com/jobs/1',
        '',
      ]) {
        final row = parse(line(link: bad)).single;
        expect(row.state, ImportRowState.error, reason: bad);
        expect(row.errors.join(), contains('https://'), reason: bad);
      }
    });

    test('bad work, type, experience, skills and short description', () {
      expect(parse(line(work: 'moon')).single.errors.join(), contains('Work must be'));
      expect(parse(line(type: 'forever')).single.errors.join(), contains('Type must be'));
      expect(parse(line(exp: '')).single.errors.join(), contains('Experience'));
      expect(parse(line(skills: '')).single.errors.join(), contains('skill'));
      expect(parse(line(desc: 'too short')).single.errors.join(), contains('too short'));
    });

    test('too long values are rejected', () {
      expect(parse(line(title: 'x' * 151)).single.errors.join(), contains('150'));
      expect(parse(line(skills: List.generate(31, (i) => 's$i').join(','))).single.errors.join(),
          contains('30 skills'));
    });
  });

  group('parseJobImport: link host', () {
    test('a link on the company site has no warning', () {
      expect(parse(line()).single.state, ImportRowState.ok);
      expect(
          parse(line(company: 'Amazon', link: 'https://www.amazon.jobs/en/jobs/1', title: 'SDE'))
              .single
              .state,
          ImportRowState.ok);
    });

    test('a link on another site gives a warning but can still be imported', () {
      final row = parse(line(link: 'https://tcs.wd1.myworkdayjobs.com/jobs/1')).single;
      expect(row.state, ImportRowState.warning);
      expect(row.importable, isTrue);
    });

    test('a look-alike host is not treated as the company site', () {
      final row = parse(line(link: 'https://nottcs.com/jobs/1')).single;
      expect(row.state, ImportRowState.warning);
    });
  });

  group('parseJobImport: duplicates', () {
    final existing = [
      const Job(
        id: 'j1',
        companyId: 'c_tcs',
        title: 'Software  Engineer',
        description: 'd',
        location: 'l',
        experienceRequired: 'e',
        applyUrl: 'https://www.tcs.com/careers/jobs/OLD',
      ),
    ];

    test('same company and title already exists', () {
      final row = parse(line(), existing: existing).single;
      expect(row.state, ImportRowState.duplicate);
      expect(row.importable, isFalse);
    });

    test('same link already exists', () {
      final row = parse(
        line(title: 'Different Title', link: 'https://www.tcs.com/careers/jobs/OLD'),
        existing: existing,
      ).single;
      expect(row.state, ImportRowState.duplicate);
      expect(row.duplicateReason, contains('same link'));
    });

    test('repeated inside the pasted list', () {
      final rows = parse('${line()}\n${line()}');
      expect(rows[0].importable, isTrue);
      expect(rows[1].state, ImportRowState.duplicate);
      expect(rows[1].duplicateReason, 'Repeated in this list');
    });

    test('a different job at the same company is fine', () {
      final rows = parse(
        line(title: 'Other Role', link: 'https://www.tcs.com/careers/jobs/2'),
        existing: existing,
      );
      expect(rows.single.importable, isTrue);
    });
  });

  group('JobImportService', () {
    JobImportService service(_FakeJobs jobs) =>
        JobImportService(jobs: jobs, companies: _FakeCompanies());

    final text = [
      line(),
      line(title: 'Data Analyst', link: 'https://www.tcs.com/careers/jobs/2'),
      line(company: 'Nobody', title: 'Ghost'),
    ].join('\n');

    test('imports only the ready rows', () async {
      final jobs = _FakeJobs();
      final s = service(jobs);
      final rows = await s.check(text);
      final outcome = await s.importRows(rows, verifyAndPublish: false);
      expect(outcome.added, 2);
      expect(jobs.saved.map((j) => j.title), ['Software Engineer', 'Data Analyst']);
      expect(outcome.summary, 'Imported 2 jobs.');
    });

    test('without verification jobs are saved as unchecked drafts', () async {
      final jobs = _FakeJobs();
      final s = service(jobs);
      await s.importRows(await s.check(line()), verifyAndPublish: false);
      final saved = jobs.saved.single;
      expect(saved.status, JobStatus.draft);
      expect(saved.sourceVerified, isFalse);
      expect(saved.isDemo, isFalse);
    });

    test('with verification jobs are published and marked checked', () async {
      final jobs = _FakeJobs();
      final s = service(jobs);
      await s.importRows(await s.check(line()), verifyAndPublish: true);
      final saved = jobs.saved.single;
      expect(saved.status, JobStatus.published);
      expect(saved.sourceVerified, isTrue);
      expect(saved.toMap()['applyUrl'], 'https://www.tcs.com/careers/jobs/123');
      expect(saved.toMap()['sourceVerified'], true);
    });

    test('importing the same rows twice never duplicates', () async {
      final jobs = _FakeJobs();
      final s = service(jobs);
      final rows = await s.check(text);
      await s.importRows(rows, verifyAndPublish: false);
      final second = await s.importRows(rows, verifyAndPublish: false);
      expect(second.added, 0);
      expect(second.skipped, 2);
      expect(jobs.saved.length, 2);
    });

    test('rows with problems are never saved', () async {
      final jobs = _FakeJobs();
      final s = service(jobs);
      final outcome = await s.importRows(
        await s.check(line(link: 'http://insecure.com/1')),
        verifyAndPublish: true,
      );
      expect(outcome.added, 0);
      expect(jobs.saved, isEmpty);
    });
  });

  group('Job applyUrl and sourceVerified', () {
    test('are read from a map', () {
      final job = Job.fromMap('j', {
        'applyUrl': 'https://x.com/jobs/1',
        'sourceVerified': true,
      });
      expect(job.applyUrl, 'https://x.com/jobs/1');
      expect(job.sourceVerified, isTrue);
    });

    test('default to none and false', () {
      final job = Job.fromMap('j', {});
      expect(job.applyUrl, isNull);
      expect(job.sourceVerified, isFalse);
      expect(job.toMap().containsKey('applyUrl'), isFalse);
      expect(job.toMap().containsKey('sourceVerified'), isFalse);
    });

    test('a wrong type is ignored', () {
      final job = Job.fromMap('j', {'applyUrl': 5, 'sourceVerified': 'yes'});
      expect(job.applyUrl, isNull);
      expect(job.sourceVerified, isFalse);
    });
  });
}