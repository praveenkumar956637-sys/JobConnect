import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/user/notifications/notification_logic.dart';
import '../repositories/notification_seen_repository.dart';
import 'application_providers.dart';
import 'user_providers.dart';

final notificationSeenRepositoryProvider =
    Provider<NotificationSeenRepository>((ref) => NotificationSeenRepository());

/// Status-change notifications built from the person's applications.
final notificationsProvider =
    Provider.autoDispose<AsyncValue<List<AppNotification>>>((ref) {
  return ref.watch(myApplicationsProvider).whenData(buildNotifications);
});

/// When this account last opened the Notifications page (null = never).
final notificationSeenProvider = FutureProvider.autoDispose<DateTime?>((ref) async {
  final uid = ref.watch(uidProvider);
  if (uid == null) return null;
  return ref.watch(notificationSeenRepositoryProvider).load(uid);
});

/// The number shown on the bell.
final unreadNotificationCountProvider = Provider.autoDispose<int>((ref) {
  final list = ref.watch(notificationsProvider).value ?? const <AppNotification>[];
  final seen = ref.watch(notificationSeenProvider);
  if (seen.isLoading) return 0;
  return unreadCount(list, seen.value);
});