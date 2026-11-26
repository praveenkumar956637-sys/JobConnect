import '../core/utils/skills.dart';
import '../models/company.dart';
import '../models/job.dart';
import 'real_company_logic.dart' show hostOf, isHttpsUrl, normalizeCompanyName;

const int jobImportColumns = 9;

const String jobImportTemplate = '''# One job per line. Separate the 9 columns with the | character.
# Company | Job title | Location | Work (onsite/remote/hybrid) | Type (full_time/part_time/internship/contract) | Experience | Skills (comma separated) | Description (one line) | Official job link (https)
# Copy only real, currently open jobs from the company's official careers page. Do not add salaries.
''';

enum ImportRowState { ok, warning, error, duplicate }

class ImportRow {
  const ImportRow({
    required this.lineNumber,
    required this.raw,
    this.job,
    this.companyName = '',
    this.title = '',
    this.errors = const <String>[],
    this.warnings = const <String>[],
    this.duplicateReason,
  });

  final int lineNumber;
  final String raw;
  final Job? job;
  final String companyName;
  final String title;
  final List<String> errors;
  final List<String> warnings;
  final String? duplicateReason;

  ImportRowState get state {
    if (errors.isNotEmpty) return ImportRowState.error;
    if (duplicateReason != null) return ImportRowState.duplicate;
    if (warnings.isNotEmpty) return ImportRowState.warning;
    return ImportRowState.ok;
  }

  bool get importable =>
      job != null && errors.isEmpty && duplicateReason == null;
}

WorkArrangement? _parseWork(String text) {
  switch (text.toLowerCase().replaceAll(RegExp(r'[\s_-]'), '')) {
    case 'onsite':
      return WorkArrangement.onsite;
    case 'remote':
      return WorkArrangement.remote;
    case 'hybrid':
      return WorkArrangement.hybrid;
  }
  return null;
}

EmploymentType? _parseType(String text) {
  switch (text.toLowerCase().replaceAll(RegExp(r'[\s_-]'), '')) {
    case 'fulltime':
      return EmploymentType.fullTime;
    case 'parttime':
      return EmploymentType.partTime;
    case 'internship':
      return EmploymentType.internship;
    case 'contract':
      return EmploymentType.contract;
  }
  return null;
}

String _titleKey(String companyId, String title) =>
    '$companyId|${normalizeCompanyName(title)}';

bool _hostBelongsTo(String? host, Company company) {
  if (host == null) return false;
  for (final base in [hostOf(company.website), hostOf(company.careersUrl)]) {
    if (base == null) continue;
    if (host == base || host.endsWith('.$base')) return true;
  }
  return false;
}

/// Why this job should not be added again, or null.
String? jobDuplicateReason(Job job, List<Job> existing) {
  final key = _titleKey(job.companyId, job.title);
  for (final other in existing) {
    if (_titleKey(other.companyId, other.title) == key) {
      return 'Already in JobConnect (same company and title)';
    }
    if (job.applyUrl != null && other.applyUrl == job.applyUrl) {
      return 'Already in JobConnect (same link)';
    }
  }
  return null;
}

/// Reads the pasted rows. Nothing is saved here.
List<ImportRow> parseJobImport(
  String text, {
  required List<Company> companies,
  required List<Job> existing,
}) {
  final byName = <String, Company>{};
  for (final company in companies) {
    byName.putIfAbsent(normalizeCompanyName(company.name), () => company);
  }

  final rows = <ImportRow>[];
  final earlier = <Job>[];
  final lines = text.split(RegExp(r'\r?\n'));
  var sawData = false;

  for (var i = 0; i < lines.length; i++) {
    final raw = lines[i].trim();
    if (raw.isEmpty || raw.startsWith('#')) continue;
    final cols = raw.split('|').map((c) => c.trim()).toList();

    if (!sawData && cols.first.toLowerCase() == 'company') {
      sawData = true; // a header line
      continue;
    }
    sawData = true;

    if (cols.length != jobImportColumns) {
      rows.add(ImportRow(
        lineNumber: i + 1,
        raw: raw,
        errors: [
          'Expected $jobImportColumns columns separated by |, found ${cols.length}.',
        ],
      ));
      continue;
    }

    final errors = <String>[];
    final warnings = <String>[];
    final companyName = cols[0];
    final title = cols[1];
    final location = cols[2];
    final experience = cols[5];
    final description = cols[7];
    final link = cols[8];

    final company = byName[normalizeCompanyName(companyName)];
    if (company == null) {
      errors.add(
        'Company "$companyName" is not in JobConnect. Add it under Companies first.',
      );
    } else if (company.isDemo) {
      errors.add('"$companyName" is a demo company.');
    }

    if (title.isEmpty) errors.add('Job title is empty.');
    if (title.length > 150) errors.add('Job title is longer than 150 characters.');
    if (location.isEmpty) errors.add('Location is empty.');
    if (location.length > 120) errors.add('Location is longer than 120 characters.');

    final work = _parseWork(cols[3]);
    if (work == null) errors.add('Work must be onsite, remote or hybrid.');
    final type = _parseType(cols[4]);
    if (type == null) {
      errors.add('Type must be full_time, part_time, internship or contract.');
    }

    if (experience.isEmpty) errors.add('Experience is empty.');
    if (experience.length > 80) errors.add('Experience is longer than 80 characters.');

    final skills = parseSkills(cols[6]);
    if (skills.isEmpty) errors.add('Add at least one skill.');
    if (skills.length > 30) errors.add('Use at most 30 skills.');
    if (skills.any((s) => s.length > 40)) {
      errors.add('Each skill must be at most 40 characters.');
    }

    if (description.length < 20) {
      errors.add('Description is too short (at least 20 characters).');
    }
    if (description.length > 6000) {
      errors.add('Description is longer than 6000 characters.');
    }

    if (!isHttpsUrl(link, max: 500)) {
      errors.add('The official job link must start with https://');
    } else if (company != null && !_hostBelongsTo(hostOf(link), company)) {
      warnings.add(
        'The link is on a different site than ${company.name}\'s own website. Open it and make sure it is the official posting.',
      );
    }

    Job? job;
    String? duplicate;
    if (errors.isEmpty && company != null && work != null && type != null) {
      job = Job(
        id: '',
        companyId: company.id,
        title: title,
        description: description,
        location: location,
        experienceRequired: experience,
        workArrangement: work,
        employmentType: type,
        requiredSkills: skills,
        applyUrl: link,
      );
      if (jobDuplicateReason(job, earlier) != null) {
        duplicate = 'Repeated in this list';
      } else {
        duplicate = jobDuplicateReason(job, existing);
      }
      if (duplicate == null) earlier.add(job);
    }

    rows.add(ImportRow(
      lineNumber: i + 1,
      raw: raw,
      job: job,
      companyName: companyName,
      title: title,
      errors: errors,
      warnings: warnings,
      duplicateReason: duplicate,
    ));
  }
  return rows;
}

/// Applies the Admin's choice when saving.
Job prepareImportedJob(Job job, {required bool verifyAndPublish}) {
  return job.copyWith(
    status: verifyAndPublish ? JobStatus.published : JobStatus.draft,
    sourceVerified: verifyAndPublish,
    isDemo: false,
  );
}