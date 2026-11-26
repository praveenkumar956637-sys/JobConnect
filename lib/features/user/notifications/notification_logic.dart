import '../../../models/application.dart';

class AppNotification {
  const AppNotification({
    required this.id,
    required this.applicationId,
    required this.jobId,
    required this.companyId,
    required this.status,
    required this.at,
  });

  final String id;
  final String applicationId;
  final String jobId;
  final String companyId;
  final ApplicationStatus status;
  final DateTime at;
}

/// One notification for every status change after the first "Applied"
/// entry, newest first. Entries without a time are skipped.
List<AppNotification> buildNotifications(List<JobApplication> applications) {
  final result = <AppNotification>[];
  for (final application in applications) {
    for (var i = 0; i < application.history.length; i++) {
      final entry = application.history[i];
      final at = entry.at;
      if (at == null) continue;
      if (i == 0 && entry.status == ApplicationStatus.applied) continue;
      result.add(
        AppNotification(
          id: '${application.id}#$i',
          applicationId: application.id,
          jobId: application.jobId,
          companyId: application.companyId,
          status: entry.status,
          at: at,
        ),
      );
    }
  }
  result.sort((a, b) => b.at.compareTo(a.at));
  return result;
}

/// Notifications newer than the last time the person opened the page.
int unreadCount(List<AppNotification> notifications, DateTime? lastSeen) {
  if (lastSeen == null) return notifications.length;
  return notifications.where((n) => n.at.isAfter(lastSeen)).length;
}

String notificationMessage(ApplicationStatus status) {
  switch (status) {
    case ApplicationStatus.applied:
      return 'Your application was received.';
    case ApplicationStatus.underReview:
      return 'Your application is now under review.';
    case ApplicationStatus.shortlisted:
      return 'Good news! You have been shortlisted.';
    case ApplicationStatus.interview:
      return 'You have moved to the interview stage.';
    case ApplicationStatus.offered:
      return 'Congratulations! You received an offer.';
    case ApplicationStatus.rejected:
      return 'Your application was not selected this time.';
  }
}

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// "Just now", "5 min ago", "3 h ago", "2 days ago", or a date after a week.
String timeAgo(DateTime at, DateTime now) {
  final diff = now.difference(at);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
  if (diff.inHours < 24) return '${diff.inHours} h ago';
  if (diff.inDays < 7) {
    return diff.inDays == 1 ? '1 day ago' : '${diff.inDays} days ago';
  }
  return '${at.day} ${_months[at.month - 1]} ${at.year}';
}