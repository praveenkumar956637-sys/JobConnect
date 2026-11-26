import 'package:flutter_test/flutter_test.dart';
import 'package:jobconnect/features/user/notifications/notification_logic.dart';
import 'package:jobconnect/models/application.dart';
import 'package:jobconnect/repositories/notification_seen_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

JobApplication app(String id, List<StatusEntry> history) => JobApplication(
      id: id,
      jobId: 'job_$id',
      companyId: 'c',
      userId: 'u',
      status: history.isEmpty ? ApplicationStatus.applied : history.last.status,
      history: history,
    );

void main() {
  final t0 = DateTime(2026, 11, 1, 9);
  final t1 = DateTime(2026, 11, 1, 12);
  final t2 = DateTime(2026, 11, 2, 8);

  group('buildNotifications', () {
    test('the first Applied entry is not a notification', () {
      final result = buildNotifications([
        app('a', [StatusEntry(status: ApplicationStatus.applied, at: t0)]),
      ]);
      expect(result, isEmpty);
    });

    test('each later status change is one notification, newest first', () {
      final result = buildNotifications([
        app('a', [
          StatusEntry(status: ApplicationStatus.applied, at: t0),
          StatusEntry(status: ApplicationStatus.underReview, at: t1),
          StatusEntry(status: ApplicationStatus.shortlisted, at: t2),
        ]),
      ]);
      expect(result.map((n) => n.status).toList(),
          [ApplicationStatus.shortlisted, ApplicationStatus.underReview]);
      expect(result.first.jobId, 'job_a');
      expect(result.map((n) => n.id).toSet().length, 2);
    });

    test('several applications are merged by time', () {
      final result = buildNotifications([
        app('a', [
          StatusEntry(status: ApplicationStatus.applied, at: t0),
          StatusEntry(status: ApplicationStatus.rejected, at: t2),
        ]),
        app('b', [
          StatusEntry(status: ApplicationStatus.applied, at: t0),
          StatusEntry(status: ApplicationStatus.offered, at: t1),
        ]),
      ]);
      expect(result.map((n) => n.applicationId).toList(), ['a', 'b']);
    });

    test('entries without a time, and empty histories, are skipped', () {
      final result = buildNotifications([
        app('a', [
          const StatusEntry(status: ApplicationStatus.applied),
          const StatusEntry(status: ApplicationStatus.shortlisted),
        ]),
        app('b', []),
      ]);
      expect(result, isEmpty);
    });
  });

  test('unreadCount', () {
    final list = buildNotifications([
      app('a', [
        StatusEntry(status: ApplicationStatus.applied, at: t0),
        StatusEntry(status: ApplicationStatus.underReview, at: t1),
        StatusEntry(status: ApplicationStatus.shortlisted, at: t2),
      ]),
    ]);
    expect(unreadCount(list, null), 2);
    expect(unreadCount(list, t0), 2);
    expect(unreadCount(list, t1), 1);
    expect(unreadCount(list, t2), 0);
    expect(unreadCount(const [], null), 0);
  });

  test('every status has a message', () {
    for (final status in ApplicationStatus.values) {
      expect(notificationMessage(status), isNotEmpty);
    }
  });

  test('timeAgo', () {
    final now = DateTime(2026, 11, 2, 12);
    expect(timeAgo(now.subtract(const Duration(seconds: 20)), now), 'Just now');
    expect(timeAgo(now.subtract(const Duration(minutes: 5)), now), '5 min ago');
    expect(timeAgo(now.subtract(const Duration(hours: 3)), now), '3 h ago');
    expect(timeAgo(now.subtract(const Duration(days: 1)), now), '1 day ago');
    expect(timeAgo(now.subtract(const Duration(days: 3)), now), '3 days ago');
    expect(timeAgo(DateTime(2026, 10, 1, 9), now), '1 Oct 2026');
  });

  group('NotificationSeenRepository', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('remembers the time per account', () async {
      final repo = NotificationSeenRepository();
      expect(await repo.load('u1'), isNull);
      final when = DateTime(2026, 11, 2, 10, 30);
      await repo.markSeen('u1', when);
      expect(await repo.load('u1'), when);
      expect(await repo.load('u2'), isNull);
    });
  });
}