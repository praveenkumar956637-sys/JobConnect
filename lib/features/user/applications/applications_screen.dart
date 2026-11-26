import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/utils/date_text.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../models/application.dart';
import '../../../models/company.dart';
import '../../../services/application_providers.dart';
import '../../../services/user_providers.dart';
import '../jobs/job_detail_screen.dart';

Color statusColor(ApplicationStatus status) {
  switch (status) {
    case ApplicationStatus.applied:
      return AppColors.royalBlue;
    case ApplicationStatus.underReview:
      return AppColors.secondaryText;
    case ApplicationStatus.shortlisted:
      return AppColors.royalBlue;
    case ApplicationStatus.interview:
      return AppColors.navy;
    case ApplicationStatus.offered:
      return AppColors.success;
    case ApplicationStatus.rejected:
      return AppColors.error;
  }
}

class ApplicationStatusChip extends StatelessWidget {
  const ApplicationStatusChip({super.key, required this.status});

  final ApplicationStatus status;

  @override
  Widget build(BuildContext context) {
    final color = statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.label,
        style: TextStyle(
            color: color, fontWeight: FontWeight.w700, fontSize: 12),
      ),
    );
  }
}

class ApplicationsScreen extends ConsumerWidget {
  const ApplicationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final applications = ref.watch(myApplicationsProvider);
    final companies = ref.watch(publishedCompaniesProvider).when(
          data: (list) => list,
          loading: () => const <Company>[],
          error: (error, stackTrace) => const <Company>[],
        );
    final companyNames = {for (final c in companies) c.id: c.name};

    return Scaffold(
      appBar: AppBar(title: const Text('My applications')),
      body: SafeArea(
        child: applications.when(
          loading: () => const LoadingView(message: 'Loading applications...'),
          error: (error, stackTrace) => ErrorState(
            message: friendlyError(error),
            onRetry: () => ref.invalidate(myApplicationsProvider),
          ),
          data: (list) {
            if (list.isEmpty) {
              return const EmptyState(
                icon: Icons.assignment_outlined,
                title: 'No applications yet',
                message:
                    'Jobs you apply for will appear here with their status.',
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: list.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) => _ApplicationCard(
                application: list[index],
                companyName: companyNames[list[index].companyId] ??
                    'Company unavailable',
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ApplicationCard extends ConsumerWidget {
  const _ApplicationCard({
    required this.application,
    required this.companyName,
  });

  final JobApplication application;
  final String companyName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jobAsync = ref.watch(jobByIdProvider(application.jobId));
    final job = jobAsync.value;
    final title = jobAsync.when(
      data: (job) => job?.title ?? 'This job is no longer open',
      loading: () => 'Loading...',
      error: (error, stackTrace) => 'Job unavailable',
    );
    final appliedAt = application.appliedAt;

    return Card(
      elevation: 0,
      color: AppColors.white,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: job == null
                ? null
                : () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => JobDetailScreen(job: job),
                      ),
                    ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          companyName,
                          style: const TextStyle(
                            color: AppColors.royalBlue,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          appliedAt == null
                              ? 'Applied just now'
                              : 'Applied on ${formatDate(appliedAt)}',
                          style: const TextStyle(
                              color: AppColors.secondaryText, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ApplicationStatusChip(status: application.status),
                ],
              ),
            ),
          ),
          if (application.history.isNotEmpty || application.note != null)
            Theme(
              data: Theme.of(context)
                  .copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                title: const Text('Status history',
                    style: TextStyle(fontSize: 14)),
                childrenPadding:
                    const EdgeInsets.fromLTRB(16, 0, 16, 12),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final entry in application.history)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          Icon(Icons.circle,
                              size: 10, color: statusColor(entry.status)),
                          const SizedBox(width: 10),
                          Text(entry.status.label),
                          const Spacer(),
                          Text(
                            entry.at == null ? '' : formatDate(entry.at!),
                            style: const TextStyle(
                                color: AppColors.secondaryText,
                                fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  if (application.note != null) ...[
                    const SizedBox(height: 4),
                    Text('Your note: ${application.note}',
                        style: const TextStyle(
                            color: AppColors.secondaryText, fontSize: 13)),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}