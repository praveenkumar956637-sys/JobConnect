import 'package:flutter_test/flutter_test.dart';
import 'package:jobconnect/features/user/home/application_summary.dart';
import 'package:jobconnect/models/application.dart';

JobApplication app(ApplicationStatus status) => JobApplication(
      id: 'u_${status.value}',
      jobId: 'j',
      companyId: 'c',
      userId: 'u',
      status: status,
    );

void main() {
  test('an empty list gives all zeros', () {
    final summary = ApplicationSummary.from(const []);
    expect(summary.total, 0);
    expect(summary.inProgress, 0);
    expect(summary.shortlisted, 0);
    expect(summary.offered, 0);
    expect(summary.rejected, 0);
  });

  test('statuses are grouped and every application is counted once', () {
    final summary = ApplicationSummary.from([
      app(ApplicationStatus.applied),
      app(ApplicationStatus.underReview),
      app(ApplicationStatus.shortlisted),
      app(ApplicationStatus.interview),
      app(ApplicationStatus.offered),
      app(ApplicationStatus.rejected),
      app(ApplicationStatus.applied),
    ]);
    expect(summary.total, 7);
    expect(summary.inProgress, 3);
    expect(summary.shortlisted, 2);
    expect(summary.offered, 1);
    expect(summary.rejected, 1);
    expect(
      summary.inProgress + summary.shortlisted + summary.offered + summary.rejected,
      summary.total,
    );
  });
}