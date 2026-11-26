import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/error_text.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../models/company.dart';
import '../../../services/user_providers.dart';
import '../jobs/job_detail_screen.dart';
import '../jobs/user_job_card.dart';

class SavedJobsScreen extends ConsumerWidget {
  const SavedJobsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(savedJobsProvider);
    final companies = ref.watch(publishedCompaniesProvider).when(
          data: (list) => list,
          loading: () => const <Company>[],
          error: (error, stackTrace) => const <Company>[],
        );
    final companyNames = {for (final c in companies) c.id: c.name};
    final savedCount = ref.watch(savedJobIdsProvider).when(
          data: (ids) => ids.length,
          loading: () => 0,
          error: (error, stackTrace) => 0,
        );

    return Scaffold(
      appBar: AppBar(title: const Text('Saved jobs')),
      body: SafeArea(
        child: saved.when(
          loading: () => const LoadingView(message: 'Loading saved jobs...'),
          error: (error, stackTrace) => ErrorState(
            message: friendlyError(error),
            onRetry: () => ref.invalidate(savedJobsProvider),
          ),
          data: (jobs) {
            if (jobs.isEmpty) {
              return EmptyState(
                icon: Icons.favorite_border,
                title: 'No saved jobs',
                message: savedCount > 0
                    ? 'Your saved jobs are no longer open.'
                    : 'Tap the heart on a job to save it here.',
              );
            }
            final unavailable = savedCount - jobs.length;
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: jobs.length + (unavailable > 0 ? 1 : 0),
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                if (index == jobs.length) {
                  return Text(
                    '$unavailable saved job${unavailable == 1 ? ' is' : 's are'} no longer open.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.grey),
                  );
                }
                final job = jobs[index];
                return UserJobCard(
                  job: job,
                  companyName:
                      companyNames[job.companyId] ?? 'Company unavailable',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => JobDetailScreen(job: job),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}