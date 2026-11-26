import '../../../models/job.dart';

enum JobSort {
  newest('Newest first'),
  title('Title A-Z'),
  company('Company A-Z');

  const JobSort(this.label);
  final String label;
}

class JobFilters {
  const JobFilters({
    this.location,
    this.employmentType,
    this.experience,
    this.companyId,
    this.sort = JobSort.newest,
  });

  final String? location;
  final EmploymentType? employmentType;
  final String? experience;
  final String? companyId;
  final JobSort sort;

  int get activeCount => [location, employmentType, experience, companyId]
      .where((value) => value != null)
      .length;

  bool get hasActive => activeCount > 0;

  /// A copy with the chosen filters cleared.
  JobFilters without({
    bool location = false,
    bool employmentType = false,
    bool experience = false,
    bool company = false,
  }) {
    return JobFilters(
      location: location ? null : this.location,
      employmentType: employmentType ? null : this.employmentType,
      experience: experience ? null : this.experience,
      companyId: company ? null : companyId,
      sort: sort,
    );
  }
}

/// Searches, filters and sorts jobs that are already loaded.
/// Search looks at the title, location, company name and skills.
List<Job> applyJobFilters({
  required List<Job> jobs,
  required String query,
  required JobFilters filters,
  required Map<String, String> companyNames,
}) {
  final q = query.trim().toLowerCase();

  final result = jobs.where((job) {
    if (filters.location != null && job.location != filters.location) {
      return false;
    }
    if (filters.employmentType != null &&
        job.employmentType != filters.employmentType) {
      return false;
    }
    if (filters.experience != null &&
        job.experienceRequired != filters.experience) {
      return false;
    }
    if (filters.companyId != null && job.companyId != filters.companyId) {
      return false;
    }
    if (q.isEmpty) return true;
    final company = (companyNames[job.companyId] ?? '').toLowerCase();
    return job.title.toLowerCase().contains(q) ||
        job.location.toLowerCase().contains(q) ||
        company.contains(q) ||
        job.requiredSkills.any((skill) => skill.toLowerCase().contains(q));
  }).toList();

  switch (filters.sort) {
    case JobSort.newest:
      break; // already newest first from the database
    case JobSort.title:
      result.sort(
        (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
      );
    case JobSort.company:
      result.sort(
        (a, b) => (companyNames[a.companyId] ?? '')
            .toLowerCase()
            .compareTo((companyNames[b.companyId] ?? '').toLowerCase()),
      );
  }
  return result;
}