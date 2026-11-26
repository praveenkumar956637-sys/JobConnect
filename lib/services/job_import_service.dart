import '../models/job.dart';
import '../repositories/company_repository.dart';
import '../repositories/job_repository.dart';
import 'job_import_logic.dart';

class JobImportOutcome {
  const JobImportOutcome({required this.added, required this.skipped});

  final int added;
  final int skipped;

  String get summary {
    final text = StringBuffer(
      added == 1 ? 'Imported 1 job.' : 'Imported $added jobs.',
    );
    if (skipped > 0) {
      text.write(' Skipped $skipped already in JobConnect.');
    }
    return text.toString();
  }
}

class JobImportService {
  JobImportService({required this.jobs, required this.companies});

  final JobStore jobs;
  final CompanyStore companies;

  Future<List<ImportRow>> check(String text) async {
    final companyList = await companies.fetchAll();
    final jobList = await jobs.fetchAll();
    return parseJobImport(text, companies: companyList, existing: jobList);
  }

  Future<JobImportOutcome> importRows(
    List<ImportRow> rows, {
    required bool verifyAndPublish,
  }) async {
    // Check again right before saving, in case something changed.
    final existing = await jobs.fetchAll();
    final toAdd = <Job>[];
    var skipped = 0;
    for (final row in rows) {
      final job = row.job;
      if (job == null || !row.importable) continue;
      if (jobDuplicateReason(job, [...existing, ...toAdd]) != null) {
        skipped++;
        continue;
      }
      toAdd.add(prepareImportedJob(job, verifyAndPublish: verifyAndPublish));
    }
    final added = toAdd.isEmpty ? 0 : await jobs.addMany(toAdd);
    return JobImportOutcome(added: added, skipped: skipped);
  }
}