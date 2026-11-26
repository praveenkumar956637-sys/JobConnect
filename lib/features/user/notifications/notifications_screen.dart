import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../services/application_providers.dart';
import '../../../services/notification_providers.dart';
import '../../../services/user_providers.dart';
import '../jobs/job_detail_screen.dart';
import 'notification_logic.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  DateTime? _seenAtOpen;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  /// Remembers which entries were new when the page opened, then marks
  /// everything as read so the bell badge clears.
  Future<void> _init() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      _ready = true;
      return;
    }
    final repo = ref.read(notificationSeenRepositoryProvider);
    DateTime? seen;
    try {
      seen = await repo.load(uid);
    } catch (_) {
      seen = null;
    }
    if (!mounted) return;
    setState(() {
      _seenAtOpen = seen;
      _ready = true;
    });
    try {
      await repo.markSeen(uid, DateTime.now());
    } catch (_) {
      return;
    }
    if (mounted) ref.invalidate(notificationSeenProvider);
  }

  Future<void> _open(AppNotification notification) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      final job = await ref.read(jobByIdProvider(notification.jobId).future);
      if (!mounted) return;
      if (job == null) {
        messenger.showSnackBar(
          const SnackBar(content: Text('This job is no longer available.')),
        );
        return;
      }
      navigator.push(
        MaterialPageRoute<void>(builder: (_) => JobDetailScreen(job: job)),
      );
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(friendlyError(error))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final notifications = ref.watch(notificationsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: SafeArea(
        child: !_ready
            ? const Center(child: CircularProgressIndicator())
            : notifications.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stackTrace) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(friendlyError(error), textAlign: TextAlign.center),
                  ),
                ),
                data: (list) {
                  if (list.isEmpty) {
                    return const EmptyState(
                      icon: Icons.notifications_none,
                      title: 'No notifications yet',
                      message:
                          'When the JobConnect team updates one of your applications, it shows up here.',
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: list.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final item = list[index];
                      final unread =
                          _seenAtOpen == null || item.at.isAfter(_seenAtOpen!);
                      return _NotificationTile(
                        notification: item,
                        unread: unread,
                        onTap: () => _open(item),
                      );
                    },
                  );
                },
              ),
      ),
    );
  }
}

class _NotificationTile extends ConsumerWidget {
  const _NotificationTile({
    required this.notification,
    required this.unread,
    required this.onTap,
  });

  final AppNotification notification;
  final bool unread;
  final VoidCallback onTap;

  Color get _color {
    switch (notification.status.value) {
      case 'rejected':
        return AppColors.error;
      case 'offered':
        return AppColors.success;
      default:
        return AppColors.royalBlue;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final job = ref.watch(jobByIdProvider(notification.jobId)).value;
    final companies = ref.watch(publishedCompaniesProvider).value;
    String? companyName;
    if (companies != null) {
      for (final company in companies) {
        if (company.id == notification.companyId) companyName = company.name;
      }
    }
    final title = job?.title ?? 'A job you applied to';
    final subtitle = companyName == null ? title : '$title · $companyName';

    return Material(
      color: unread ? AppColors.royalBlueTint : AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: _color.withValues(alpha: 0.12),
                child: Icon(Icons.assignment_turned_in_outlined,
                    size: 20, color: _color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${notification.status.label}: $subtitle',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(notificationMessage(notification.status)),
                    const SizedBox(height: 4),
                    Text(
                      timeAgo(notification.at, DateTime.now()),
                      style: const TextStyle(
                          color: AppColors.secondaryText, fontSize: 12),
                    ),
                  ],
                ),
              ),
              if (unread)
                const Padding(
                  padding: EdgeInsets.only(left: 8, top: 4),
                  child: Icon(Icons.circle, size: 10, color: AppColors.royalBlue),
                ),
            ],
          ),
        ),
      ),
    );
  }
}