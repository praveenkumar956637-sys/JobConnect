import '../../../models/application.dart';

/// Simple counts shown on the Home dashboard.
class ApplicationSummary {
  const ApplicationSummary({
    required this.total,
    required this.inProgress,
    required this.shortlisted,
    required this.offered,
    required this.rejected,
  });

  final int total;

  /// Applied or under review.
  final int inProgress;

  /// Shortlisted or at interview stage.
  final int shortlisted;
  final int offered;
  final int rejected;

  factory ApplicationSummary.from(List<JobApplication> applications) {
    var inProgress = 0;
    var shortlisted = 0;
    var offered = 0;
    var rejected = 0;
    for (final application in applications) {
      switch (application.status) {
        case ApplicationStatus.applied:
        case ApplicationStatus.underReview:
          inProgress++;
        case ApplicationStatus.shortlisted:
        case ApplicationStatus.interview:
          shortlisted++;
        case ApplicationStatus.offered:
          offered++;
        case ApplicationStatus.rejected:
          rejected++;
      }
    }
    return ApplicationSummary(
      total: applications.length,
      inProgress: inProgress,
      shortlisted: shortlisted,
      offered: offered,
      rejected: rejected,
    );
  }
}