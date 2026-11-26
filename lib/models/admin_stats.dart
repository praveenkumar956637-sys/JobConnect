import 'application.dart';

/// Live counts shown on the Admin dashboard.
class AdminStats {
  const AdminStats({
    required this.companiesTotal,
    required this.companiesPublished,
    required this.jobsPublished,
    required this.jobsDraft,
    required this.jobsClosed,
    required this.applicationsTotal,
    required this.applicationsByStatus,
    this.companiesVerified = 0,
    this.companiesPending = 0,
    this.reportsPending = 0,
  });

  final int companiesTotal;
  final int companiesPublished;
  final int jobsPublished;
  final int jobsDraft;
  final int jobsClosed;
  final int applicationsTotal;
  final Map<ApplicationStatus, int> applicationsByStatus;
  final int companiesVerified;

  /// Companies whose verification is "Pending review".
  final int companiesPending;
  final int reportsPending;

  int get jobsTotal => jobsPublished + jobsDraft + jobsClosed;

  int countFor(ApplicationStatus status) => applicationsByStatus[status] ?? 0;

  /// Applied or under review.
  int get inProgress =>
      countFor(ApplicationStatus.applied) +
      countFor(ApplicationStatus.underReview);
}