import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../models/roadmap.dart';
import '../../../services/roadmap_providers.dart';
import 'roadmap_detail_screen.dart';

class RoadmapListScreen extends ConsumerWidget {
  const RoadmapListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roadmaps = ref.watch(roadmapsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Career roadmaps')),
      body: SafeArea(
        child: roadmaps.when(
          loading: () => const LoadingView(message: 'Loading roadmaps...'),
          error: (error, stackTrace) => ErrorState(
            message: 'The roadmaps could not be loaded.',
            onRetry: () => ref.invalidate(roadmapsProvider),
          ),
          data: (list) => ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) =>
                _RoadmapCard(roadmap: list[index]),
          ),
        ),
      ),
    );
  }
}

class _RoadmapCard extends ConsumerWidget {
  const _RoadmapCard({required this.roadmap});

  final Roadmap roadmap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final done = ref.watch(roadmapProgressProvider(roadmap.id)).value ??
        const <String>{};
    final progress = RoadmapProgress.of(roadmap, done);

    return Card(
      elevation: 0,
      color: AppColors.white,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => RoadmapDetailScreen(roadmap: roadmap),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.route_outlined, color: AppColors.royalBlue),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      roadmap.title,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
              if (roadmap.summary.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(roadmap.summary,
                    style: const TextStyle(color: AppColors.secondaryText)),
              ],
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress.total == 0
                      ? 0
                      : progress.completed / progress.total,
                  minHeight: 8,
                  backgroundColor: AppColors.border,
                  color: AppColors.royalBlue,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${progress.completed} of ${progress.total} steps · ${progress.percent}%',
                style: const TextStyle(
                    color: AppColors.secondaryText, fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    );
  }
}