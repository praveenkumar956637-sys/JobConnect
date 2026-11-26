import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../models/company.dart';
import '../../../models/job.dart';
import '../../../services/providers.dart';
import 'job_form_screen.dart';
import 'job_import_screen.dart';

class JobListScreen extends ConsumerStatefulWidget {
  const JobListScreen({super.key});

  @override
  ConsumerState<JobListScreen> createState() => _JobListScreenState();
}

class _JobListScreenState extends ConsumerState<JobListScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  JobStatus? _statusFilter; // null means "All"

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Job> _applyFilters(List<Job> all, Map<String, String> companyNames) {
    final q = _query.trim().toLowerCase();
    return all.where((job) {
      if (_statusFilter != null && job.status != _statusFilter) return false;
      if (q.isEmpty) return true;
      final company = (companyNames[job.companyId] ?? '').toLowerCase();
      return job.title.toLowerCase().contains(q) ||
          job.location.toLowerCase().contains(q) ||
          company.contains(q) ||
          job.requiredSkills.any((s) => s.toLowerCase().contains(q));
    }).toList();
  }

  void _showMessage(String text, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: isError ? AppColors.error : AppColors.success,
      ),
    );
  }

  Future<void> _openForm([Job? job]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => JobFormScreen(job: job)),
    );
    if (saved == true && mounted) _showMessage('Job saved');
  }

  Future<void> _openImport() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const JobImportScreen()),
    );
  }

  Future<void> _changeStatus(Job job, JobStatus status) async {
    try {
      await ref.read(jobRepositoryProvider).setStatus(job.id, status);
      if (!mounted) return;
      _showMessage('Job is now ${status.label.toLowerCase()}');
    } catch (error) {
      if (!mounted) return;
      _showMessage(friendlyError(error), isError: true);
    }
  }

  Future<void> _delete(Job job) async {
    final repository = ref.read(jobRepositoryProvider);
    try {
      final hasApplications = await repository.hasApplications(job.id);
      if (!mounted) return;
      if (hasApplications) {
        await showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Cannot delete job'),
            content: const Text(
              'People have applied to this job. Close it instead, so applicants keep their records.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('OK'),
              ),
            ],
          ),
        );
        return;
      }

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Delete job?'),
          content: Text('Delete "${job.title}"? This cannot be undone.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text(
                'Delete',
                style: TextStyle(color: AppColors.error),
              ),
            ),
          ],
        ),
      );
      if (confirmed != true) return;

      await repository.delete(job.id);
      if (!mounted) return;
      _showMessage('Job deleted');
    } catch (error) {
      if (!mounted) return;
      _showMessage(friendlyError(error), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final jobs = ref.watch(adminJobsProvider);
    final companyList = ref.watch(adminCompaniesProvider).when(
          data: (list) => list,
          loading: () => const <Company>[],
          error: (error, stackTrace) => const <Company>[],
        );
    final companyNames = {for (final c in companyList) c.id: c.name};

    return Scaffold(
      appBar: AppBar(
        title: const Text('Jobs'),
        actions: [
          IconButton(
            tooltip: 'Import real jobs',
            icon: const Icon(Icons.upload_file_outlined),
            onPressed: _openImport,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.royalBlue,
        foregroundColor: AppColors.white,
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Add job'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppTextField(
                    controller: _searchController,
                    label: 'Search title, skill, company or location',
                    icon: Icons.search,
                    onChanged: (value) => setState(() => _query = value),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('All'),
                        selected: _statusFilter == null,
                        onSelected: (_) => setState(() => _statusFilter = null),
                      ),
                      for (final status in JobStatus.values)
                        ChoiceChip(
                          label: Text(status.label),
                          selected: _statusFilter == status,
                          onSelected: (_) =>
                              setState(() => _statusFilter = status),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: jobs.when(
                loading: () => const LoadingView(message: 'Loading jobs...'),
                error: (error, stackTrace) => ErrorState(
                  message: friendlyError(error),
                  onRetry: () => ref.invalidate(adminJobsProvider),
                ),
                data: (all) {
                  if (all.isEmpty) {
                    return EmptyState(
                      icon: Icons.work_outline,
                      title: 'No jobs yet',
                      message:
                          'Add a company first, then add a job for it.',
                      actionLabel: 'Add job',
                      onAction: () => _openForm(),
                    );
                  }
                  final shown = _applyFilters(all, companyNames);
                  if (shown.isEmpty) {
                    return const EmptyState(
                      icon: Icons.search_off,
                      title: 'No matches',
                      message: 'Try a different search or filter.',
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    itemCount: shown.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final job = shown[index];
                      return _JobCard(
                        job: job,
                        companyName: companyNames[job.companyId] ??
                            'Unknown company',
                        onEdit: () => _openForm(job),
                        onPublish: () => _changeStatus(job, JobStatus.published),
                        onClose: () => _changeStatus(job, JobStatus.closed),
                        onDelete: () => _delete(job),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _JobCard extends StatelessWidget {
  const _JobCard({
    required this.job,
    required this.companyName,
    required this.onEdit,
    required this.onPublish,
    required this.onClose,
    required this.onDelete,
  });

  final Job job;
  final String companyName;
  final VoidCallback onEdit;
  final VoidCallback onPublish;
  final VoidCallback onClose;
  final VoidCallback onDelete;

  BadgeTone get _statusTone {
    switch (job.status) {
      case JobStatus.published:
        return BadgeTone.success;
      case JobStatus.closed:
        return BadgeTone.error;
      case JobStatus.draft:
        return BadgeTone.neutral;
    }
  }

  @override
  Widget build(BuildContext context) {
    final salary = job.salaryText;
    final skills = job.requiredSkills;
    final shownSkills = skills.take(4).join(', ');
    final extra = skills.length > 4 ? ' +${skills.length - 4} more' : '';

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
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      job.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      companyName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.royalBlue,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${job.location} · ${job.workArrangement.label} · ${job.employmentType.label}',
                      style: const TextStyle(
                          color: AppColors.secondaryText, fontSize: 13),
                    ),
                    if (salary != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        salary,
                        style: const TextStyle(
                            color: AppColors.secondaryText, fontSize: 13),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (job.isDemo)
                          const StatusBadge(
                              label: 'Demo data', tone: BadgeTone.info),
                        StatusBadge(
                            label: job.status.label, tone: _statusTone),
                      ],
                    ),
                    if (skills.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Skills: $shownSkills$extra',
                        style: const TextStyle(
                            color: AppColors.secondaryText, fontSize: 13),
                      ),
                    ],
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'More',
                onSelected: (value) {
                  switch (value) {
                    case 'edit':
                      onEdit();
                    case 'publish':
                      onPublish();
                    case 'close':
                      onClose();
                    case 'delete':
                      onDelete();
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem<String>(
                      value: 'edit', child: Text('Edit')),
                  if (job.status != JobStatus.published)
                    const PopupMenuItem<String>(
                        value: 'publish', child: Text('Publish')),
                  if (job.status == JobStatus.published)
                    const PopupMenuItem<String>(
                        value: 'close', child: Text('Close vacancy')),
                  const PopupMenuItem<String>(
                      value: 'delete', child: Text('Delete')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}