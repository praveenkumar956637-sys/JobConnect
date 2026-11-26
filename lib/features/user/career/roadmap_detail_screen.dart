import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/utils/error_text.dart';
import '../../../models/roadmap.dart';
import '../../../services/roadmap_providers.dart';
import '../../../services/user_providers.dart';

class RoadmapDetailScreen extends ConsumerWidget {
  const RoadmapDetailScreen({super.key, required this.roadmap});

  final Roadmap roadmap;

  Future<void> _save(
    BuildContext context,
    WidgetRef ref,
    Future<void> Function(String uid) action,
  ) async {
    final uid = ref.read(uidProvider);
    if (uid == null) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action(uid);
      ref.invalidate(roadmapProgressProvider(roadmap.id));
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(friendlyError(error)),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _toggle(
    BuildContext context,
    WidgetRef ref,
    Set<String> current,
    String stepId,
    bool checked,
  ) {
    final updated = {...current};
    if (checked) {
      updated.add(stepId);
    } else {
      updated.remove(stepId);
    }
    return _save(
      context,
      ref,
      (uid) => ref
          .read(roadmapProgressRepositoryProvider)
          .save(uid, roadmap.id, updated),
    );
  }

  Future<void> _reset(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reset progress?'),
        content: Text('All ticks on "${roadmap.title}" will be cleared.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await _save(
      context,
      ref,
      (uid) =>
          ref.read(roadmapProgressRepositoryProvider).clear(uid, roadmap.id),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final done = ref.watch(roadmapProgressProvider(roadmap.id)).value ??
        const <String>{};
    final progress = RoadmapProgress.of(roadmap, done);

    return Scaffold(
      appBar: AppBar(
        title: Text(roadmap.title),
        actions: [
          IconButton(
            tooltip: 'Reset progress',
            icon: const Icon(Icons.restart_alt),
            onPressed: () => _reset(context, ref),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (roadmap.summary.isNotEmpty)
              Text(roadmap.summary,
                  style: const TextStyle(color: AppColors.secondaryText)),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress.total == 0
                    ? 0
                    : progress.completed / progress.total,
                minHeight: 10,
                backgroundColor: AppColors.border,
                color: AppColors.royalBlue,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${progress.completed} of ${progress.total} steps · ${progress.percent}%',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            for (var i = 0; i < roadmap.stages.length; i++) ...[
              _StageCard(
                number: i + 1,
                stage: roadmap.stages[i],
                done: done,
                onToggle: (stepId, checked) =>
                    _toggle(context, ref, done, stepId, checked),
              ),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }
}

class _StageCard extends StatelessWidget {
  const _StageCard({
    required this.number,
    required this.stage,
    required this.done,
    required this.onToggle,
  });

  final int number;
  final RoadmapStage stage;
  final Set<String> done;
  final void Function(String stepId, bool checked) onToggle;

  @override
  Widget build(BuildContext context) {
    final completed = stage.steps.where((s) => done.contains(s.id)).length;

    return Container(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Stage $number: ${stage.title}',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
                Text(
                  '$completed/${stage.steps.length}',
                  style: TextStyle(
                    color: completed == stage.steps.length
                        ? AppColors.success
                        : AppColors.secondaryText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          if (stage.goal.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 2, 8, 4),
              child: Text(stage.goal,
                  style: const TextStyle(
                      color: AppColors.secondaryText, fontSize: 13)),
            ),
          for (final step in stage.steps)
            CheckboxListTile(
              value: done.contains(step.id),
              onChanged: (value) => onToggle(step.id, value ?? false),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              dense: true,
              title: Text(step.title),
            ),
        ],
      ),
    );
  }
}