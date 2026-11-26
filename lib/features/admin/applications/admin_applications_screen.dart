import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/utils/date_text.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../models/application.dart';
import '../../../models/user_profile.dart';
import '../../../services/admin_providers.dart';
import '../../../services/admin_user_providers.dart';
import '../../../services/providers.dart';
import '../../user/applications/applications_screen.dart'
    show ApplicationStatusChip, statusColor;
import 'application_admin_logic.dart';

class AdminApplicationsScreen extends ConsumerStatefulWidget {
  const AdminApplicationsScreen({super.key});

  @override
  ConsumerState<AdminApplicationsScreen> createState() =>
      _AdminApplicationsScreenState();
}

class _AdminApplicationsScreenState
    extends ConsumerState<AdminApplicationsScreen> {
  ApplicationStatus? _filter;

  @override
  Widget build(BuildContext context) {
    final applications = ref.watch(adminApplicationsProvider);
    final jobs = ref.watch(adminJobsProvider).value ?? const [];
    final companies = ref.watch(adminCompaniesProvider).value ?? const [];
    final jobTitles = {for (final j in jobs) j.id: j.title};
    final companyNames = {for (final c in companies) c.id: c.name};

    return Scaffold(
      appBar: AppBar(title: const Text('Applications')),
      body: SafeArea(
        child: applications.when(
          loading: () => const LoadingView(message: 'Loading applications...'),
          error: (error, stackTrace) => ErrorState(
            message: friendlyError(error),
            onRetry: () => ref.invalidate(adminApplicationsProvider),
          ),
          data: (all) {
            final shown = filterApplications(all, _filter);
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
                      for (final status in ApplicationStatus.values)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(status.label),
                            selected: _filter == status,
                            onSelected: (_) =>
                                setState(() => _filter = status),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: shown.isEmpty
                      ? EmptyState(
                          icon: Icons.assignment_outlined,
                          title: all.isEmpty
                              ? 'No applications yet'
                              : 'Nothing with this status',
                          message: all.isEmpty
                              ? 'Applications from users will appear here.'
                              : 'Try another filter.',
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          itemCount: shown.length + (all.length >= 200 ? 1 : 0),
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            if (index == shown.length) {
                              return const Text(
                                'Showing the 200 newest applications.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    color: AppColors.secondaryText,
                                    fontSize: 13),
                              );
                            }
                            final application = shown[index];
                            final title = jobTitles[application.jobId] ??
                                'Job no longer in the database';
                            final company =
                                companyNames[application.companyId] ??
                                    'Unknown company';
                            return _ApplicationCard(
                              application: application,
                              title: title,
                              company: company,
                              onTap: () => _openSheet(
                                  application, title, company),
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

  Future<void> _openSheet(
    JobApplication application,
    String title,
    String company,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _StatusSheet(
        application: application,
        title: title,
        company: company,
      ),
    );
  }
}

class _ApplicationCard extends ConsumerWidget {
  const _ApplicationCard({
    required this.application,
    required this.title,
    required this.company,
    required this.onTap,
  });

  final JobApplication application;
  final String title;
  final String company;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appliedAt = application.appliedAt;
    final profile = ref.watch(adminUserProfileProvider(application.userId)).value;
    final who = (profile != null && profile.hasName)
        ? profile.name
        : 'Applicant ${shortId(application.userId)}';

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
                    Text(title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(company,
                        style: const TextStyle(
                            color: AppColors.royalBlue,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text(
                      '$who · '
                      '${appliedAt == null ? 'just now' : formatDate(appliedAt)}',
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
    );
  }
}

class _ApplicantInfo extends StatelessWidget {
  const _ApplicantInfo({required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    Widget line(String text) => Padding(
          padding: const EdgeInsets.only(bottom: 2),
          child: Text(text, style: const TextStyle(fontSize: 13)),
        );

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.royalBlueTint,
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(profile.hasName ? profile.name : 'Name not added',
              style: const TextStyle(fontWeight: FontWeight.w800)),
          if (profile.designation.isNotEmpty) line(profile.designation),
          if (profile.email.isNotEmpty) line(profile.email),
          if (profile.phone.isNotEmpty) line(profile.phone),
          if (profile.skills.isNotEmpty) line('Skills: ${profile.skills.join(', ')}'),
          if (profile.resumeUrl.isNotEmpty) ...[
            const Text('Resume link:', style: TextStyle(fontSize: 13)),
            SelectableText(profile.resumeUrl,
                style: const TextStyle(
                    color: AppColors.royalBlue, fontSize: 13)),
          ],
        ],
      ),
    );
  }
}

class _StatusSheet extends ConsumerStatefulWidget {
  const _StatusSheet({
    required this.application,
    required this.title,
    required this.company,
  });

  final JobApplication application;
  final String title;
  final String company;

  @override
  ConsumerState<_StatusSheet> createState() => _StatusSheetState();
}

class _StatusSheetState extends ConsumerState<_StatusSheet> {
  late ApplicationStatus _status = widget.application.status;
  bool _saving = false;

  Future<void> _save() async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      await ref
          .read(adminRepositoryProvider)
          .updateApplicationStatus(widget.application.id, _status);
      ref.invalidate(adminStatsProvider);
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text('Status changed to ${_status.label}.'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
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
    final application = widget.application;
    final changed = _status != application.status;
    final profile = ref.watch(adminUserProfileProvider(application.userId)).value;

    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 16, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.title,
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w800)),
            Text(widget.company,
                style: const TextStyle(
                    color: AppColors.royalBlue, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            if (profile != null) ...[
              _ApplicantInfo(profile: profile),
              const SizedBox(height: 6),
            ],
            SelectableText(
              'Applicant ID: ${application.userId}',
              style: const TextStyle(
                  color: AppColors.secondaryText, fontSize: 13),
            ),
            if (application.note != null) ...[
              const SizedBox(height: 12),
              const Text('Applicant note',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(application.note!),
            ],
            if (application.history.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text('Status history',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              for (final entry in application.history)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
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
                            color: AppColors.secondaryText, fontSize: 13),
                      ),
                    ],
                  ),
                ),
            ],
            const SizedBox(height: 16),
            DropdownButtonFormField<ApplicationStatus>(
              initialValue: _status,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'New status'),
              items: [
                for (final status in ApplicationStatus.values)
                  DropdownMenuItem<ApplicationStatus>(
                      value: status, child: Text(status.label)),
              ],
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _status = value ?? _status),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: (!changed || _saving) ? null : _save,
              child: _saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Save status'),
            ),
          ],
        ),
      ),
    );
  }
}