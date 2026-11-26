import '../../../models/company.dart';
import '../../../models/job_report.dart';

/// Reports with the chosen status, or all of them when [status] is null.
List<JobReport> filterReports(List<JobReport> all, ReportStatus? status) {
  if (status == null) return all;
  return [
    for (final report in all)
      if (report.status == status) report,
  ];
}

/// Companies with the chosen verification status (all when null),
/// sorted by name.
List<Company> filterCompanies(
  List<Company> all,
  VerificationStatus? status,
) {
  final result = [
    for (final company in all)
      if (status == null || company.verificationStatus == status) company,
  ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  return result;
}