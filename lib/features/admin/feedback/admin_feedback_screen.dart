import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../models/feedback_item.dart';
import '../../../services/admin_feedback_providers.dart';
import '../../../services/feedback_providers.dart';
import '../../user/notifications/notification_logic.dart';

class AdminFeedbackScreen extends ConsumerStatefulWidget {
  const AdminFeedbackScreen({super.key});

  @override
  ConsumerState<AdminFeedbackScreen> createState() => _AdminFeedbackScreenState();
}

class _AdminFeedbackScreenState extends ConsumerState<AdminFeedbackScreen> {
  /// null = all, 'new', or 'reviewed'.
  String? _filter;

  Future<void> _markReviewed(FeedbackItem item) async {
    final messenger = ScaffoldMessenger.of(context);
    final repo = ref.read(feedbackRepositoryProvider);
    try {
      await repo.markReviewed(item.id);
      if (mounted) ref.invalidate(newFeedbackCountProvider);
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Marked as reviewed.'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(friendlyError(error)),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final feedback = ref.watch(adminFeedbackProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Feedback')),
      body: SafeArea(
        child: feedback.when(
          loading: () => const LoadingView(message: 'Loading feedback...'),
          error: (error, stackTrace) => ErrorState(
            message: friendlyError(error),
            onRetry: () => ref.invalidate(adminFeedbackProvider),
          ),
          data: (all) {
            final newCount = all.where((f) => f.isNew).length;
            final shown = [
              for (final f in all)
                if (_filter == null ||
                    (_filter == 'new' && f.isNew) ||
                    (_filter == 'reviewed' && !f.isNew))
                  f,
            ];
            return Column(
              children: [
                SizedBox(
                  height: 56,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    children: [
                      for (final option in [
                        (null, 'All (${all.length})'),
                        ('new', 'New ($newCount)'),
                        ('reviewed', 'Reviewed (${all.length - newCount})'),
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(option.$2),
                            selected: _filter == option.$1,
                            onSelected: (_) => setState(() => _filter = option.$1),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: shown.isEmpty
                      ? EmptyState(
                          icon: Icons.rate_review_outlined,
                          title: all.isEmpty ? 'No feedback yet' : 'Nothing here',
                          message: all.isEmpty
                              ? 'Messages from users will appear here.'
                              : 'Try another filter.',
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          itemCount: shown.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) => _FeedbackCard(
                            item: shown[index],
                            onMarkReviewed: () => _markReviewed(shown[index]),
                          ),
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _FeedbackCard extends StatelessWidget {
  const _FeedbackCard({required this.item, required this.onMarkReviewed});

  final FeedbackItem item;
  final VoidCallback onMarkReviewed;

  @override
  Widget build(BuildContext context) {
    final who = item.name.isNotEmpty ? item.name : 'Unknown user';
    final created = item.createdAt;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(who,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: item.isNew
                      ? AppColors.royalBlueTint
                      : AppColors.success.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  item.isNew ? 'New' : 'Reviewed',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: item.isNew ? AppColors.royalBlue : AppColors.success,
                  ),
                ),
              ),
            ],
          ),
          if (item.email.isNotEmpty)
            Text(item.email,
                style: const TextStyle(color: AppColors.secondaryText, fontSize: 13)),
          const SizedBox(height: 4),
          Text(
            '${item.categoryLabel} · ${created == null ? 'just now' : timeAgo(created, DateTime.now())}',
            style: const TextStyle(color: AppColors.royalBlue, fontSize: 13),
          ),
          const SizedBox(height: 10),
          SelectableText(item.message),
          if (item.isNew) ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.tonalIcon(
                onPressed: onMarkReviewed,
                icon: const Icon(Icons.check),
                label: const Text('Mark reviewed'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}