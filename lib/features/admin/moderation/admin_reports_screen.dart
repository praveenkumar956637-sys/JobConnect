import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/utils/date_text.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../models/job.dart';
import '../../../models/job_report.dart';
import '../../../services/admin_providers.dart';
import '../../../services/providers.dart';
import '../applications/application_admin_logic.dart';
import 'moderation_logic.dart';

BadgeTone _tone(ReportStatus status) {
  switch (status) {
    case ReportStatus.pending:
      return BadgeTone.info;
    case ReportStatus.resolved:
      return BadgeTone.success;
    case ReportStatus.rejected:
      return BadgeTone.neutral;
  }
}

class AdminReportsScreen extends ConsumerStatefulWidget {
  const AdminReportsScreen({super.key});

  @override
  ConsumerState<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends ConsumerState<AdminReportsScreen> {
  ReportStatus? _filter;

  @override
  Widget build(BuildContext context) {
    final reports = ref.watch(adminReportsProvider);
    final jobs = ref.watch(adminJobsProvider).value ?? const <Job>[];
    final jobsById = {for (final job in jobs) job.id: job};

    return Scaffold(
      appBar: AppBar(title: const Text('Job reports')),
      body: SafeArea(
        child: reports.when(
          loading: () => const LoadingView(message: 'Loading reports...'),
          error: (error, stackTrace) => ErrorState(
            message: friendlyError(error),
            onRetry: () => ref.invalidate(adminReportsProvider),
          ),
          data: (all) {
            final shown = filterReports(all, _filter);
            return Column(
              children: [
                SizedBox(
                  height: 56,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text('All (${all.length})'),
                          selected: _filter == null,
                          onSelected: (_) => setState(() => _filter = null),
                        ),
                      ),
                      for (final status in ReportStatus.values)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(
                              '${status.label} (${filterReports(all, status).length})',
                            ),
                            selected: _filter == status,
                            onSelected: (_) => setState(() => _filter = status),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: shown.isEmpty
                      ? EmptyState(
                          icon: Icons.flag_outlined,
                          title: all.isEmpty
                              ? 'No reports yet'
                              : 'Nothing with this status',
                          message: all.isEmpty
                              ? 'Reports about suspicious jobs will appear here.'
                              : 'Try another filter.',
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          itemCount: shown.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final report = shown[index];
                            final job = jobsById[report.jobId];
                            return _ReportCard(
                              report: report,
                              jobTitle:
                                  job?.title ?? 'Job no longer in the database',
                              onTap: () => showModalBottomSheet<void>(
                                context: context,
                                isScrollControlled: true,
                                builder: (_) =>
                                    _ReportSheet(report: report, job: job),
                              ),
                            );
                          },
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

class _ReportCard extends StatelessWidget {
  const _ReportCard({
    required this.report,
    required this.jobTitle,
    required this.onTap,
  });

  final JobReport report;
  final String jobTitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final created = report.createdAt;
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
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(reportReasonLabel(report.reason),
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(jobTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: AppColors.royalBlue,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text(
                      'Reporter ${shortId(report.reporterUid)} · '
                      '${created == null ? 'just now' : formatDate(created)}',
                      style: const TextStyle(
                          color: AppColors.secondaryText, fontSize: 13),
                    ),
                    if (report.description != null) ...[
                      const SizedBox(height: 4),
                      Text(report.description!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13)),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge(label: report.status.label, tone: _tone(report.status)),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReportSheet extends ConsumerStatefulWidget {
  const _ReportSheet({required this.report, required this.job});

  final JobReport report;
  final Job? job;

  @override
  ConsumerState<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends ConsumerState<_ReportSheet> {
  late final TextEditingController _note =
      TextEditingController(text: widget.report.moderationNote ?? '');
  bool _busy = false;
  late bool _jobClosed = widget.job?.status == JobStatus.closed;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _moderate(ReportStatus status) async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await ref
          .read(adminRepositoryProvider)
          .updateReport(widget.report.id, status, _note.text);
      ref.invalidate(adminStatsProvider);
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text('Report marked ${status.label.toLowerCase()}.'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text(friendlyError(error)),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _closeJob() async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Close this job?'),
        content: const Text(
            'It will disappear from the User app. Existing applications stay.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Close job'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(jobRepositoryProvider)
          .setStatus(widget.report.jobId, JobStatus.closed);
      ref.invalidate(adminStatsProvider);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _jobClosed = true;
      });
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Job closed.'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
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
    final report = widget.report;
    final job = widget.job;
    final created = report.createdAt;

    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 16, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(reportReasonLabel(report.reason),
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(job?.title ?? 'Job no longer in the database',
                style: const TextStyle(
                    color: AppColors.royalBlue, fontWeight: FontWeight.w600)),
            if (job != null)
              Text('Job status: ${job.status.name}',
                  style: const TextStyle(
                      color: AppColors.secondaryText, fontSize: 13)),
            const SizedBox(height: 4),
            SelectableText(
              'Reporter ID: ${report.reporterUid}\n'
              'Reported: ${created == null ? 'just now' : formatDate(created)}',
              style: const TextStyle(
                  color: AppColors.secondaryText, fontSize: 13),
            ),
            if (report.description != null) ...[
              const SizedBox(height: 12),
              const Text("Reporter's details",
                  style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(report.description!),
            ],
            const SizedBox(height: 16),
            TextField(
              controller: _note,
              maxLines: 3,
              maxLength: 500,
              enabled: !_busy,
              decoration: const InputDecoration(
                labelText: 'Moderation note (optional)',
                border: OutlineInputBorder(),
              ),
            ),
            if (job != null && !_jobClosed) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _busy ? null : _closeJob,
                icon: const Icon(Icons.block),
                label: const Text('Close this job'),
              ),
            ],
            const SizedBox(height: 12),
            if (report.status == ReportStatus.pending)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed:
                          _busy ? null : () => _moderate(ReportStatus.rejected),
                      child: const Text('Reject report'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed:
                          _busy ? null : () => _moderate(ReportStatus.resolved),
                      child: const Text('Mark resolved'),
                    ),
                  ),
                ],
              )
            else
              OutlinedButton(
                onPressed: _busy ? null : () => _moderate(ReportStatus.pending),
                child: const Text('Reopen report'),
              ),
          ],
        ),
      ),
    );
  }
}