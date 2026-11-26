import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../models/company.dart';
import '../../../services/admin_providers.dart';
import '../../../services/providers.dart';
import 'moderation_logic.dart';

BadgeTone _tone(VerificationStatus status) {
  switch (status) {
    case VerificationStatus.verified:
      return BadgeTone.success;
    case VerificationStatus.rejected:
      return BadgeTone.error;
    case VerificationStatus.pending:
      return BadgeTone.info;
    case VerificationStatus.unverified:
      return BadgeTone.neutral;
  }
}

class AdminVerificationScreen extends ConsumerStatefulWidget {
  const AdminVerificationScreen({super.key});

  @override
  ConsumerState<AdminVerificationScreen> createState() =>
      _AdminVerificationScreenState();
}

class _AdminVerificationScreenState
    extends ConsumerState<AdminVerificationScreen> {
  VerificationStatus? _filter;

  @override
  Widget build(BuildContext context) {
    final companies = ref.watch(adminCompaniesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Company verification')),
      body: SafeArea(
        child: companies.when(
          loading: () => const LoadingView(message: 'Loading companies...'),
          error: (error, stackTrace) => ErrorState(
            message: friendlyError(error),
            onRetry: () => ref.invalidate(adminCompaniesProvider),
          ),
          data: (all) {
            final shown = filterCompanies(all, _filter);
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
                      for (final status in VerificationStatus.values)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(
                              '${status.label} (${filterCompanies(all, status).length})',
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
                          icon: Icons.verified_outlined,
                          title: all.isEmpty
                              ? 'No companies yet'
                              : 'Nothing with this status',
                          message: all.isEmpty
                              ? 'Add companies first, then verify them here.'
                              : 'Try another filter.',
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          itemCount: shown.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final company = shown[index];
                            return _CompanyCard(
                              company: company,
                              onTap: () => showModalBottomSheet<void>(
                                context: context,
                                isScrollControlled: true,
                                builder: (_) => _VerificationSheet(company: company),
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

class _CompanyCard extends StatelessWidget {
  const _CompanyCard({required this.company, required this.onTap});

  final Company company;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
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
                    Text(company.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text('${company.industry} · ${company.location}',
                        style: const TextStyle(
                            color: AppColors.secondaryText, fontSize: 13)),
                    const SizedBox(height: 4),
                    Text(
                      '${company.published ? 'Published' : 'Hidden from users'}'
                      '${company.isDemo ? ' · Demo data' : ''}',
                      style: const TextStyle(
                          color: AppColors.secondaryText, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge(
                label: company.verificationStatus.label,
                tone: _tone(company.verificationStatus),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VerificationSheet extends ConsumerStatefulWidget {
  const _VerificationSheet({required this.company});

  final Company company;

  @override
  ConsumerState<_VerificationSheet> createState() => _VerificationSheetState();
}

class _VerificationSheetState extends ConsumerState<_VerificationSheet> {
  late VerificationStatus _status = widget.company.verificationStatus;
  bool _saving = false;

  Future<void> _save() async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      await ref
          .read(adminRepositoryProvider)
          .setCompanyVerification(widget.company.id, _status);
      ref.invalidate(adminStatsProvider);
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text('${widget.company.name} is now ${_status.label.toLowerCase()}.'),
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
    final company = widget.company;
    final changed = _status != company.verificationStatus;

    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 16, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(company.name,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            Text('${company.industry} · ${company.location}',
                style: const TextStyle(color: AppColors.secondaryText)),
            if (company.website != null) ...[
              const SizedBox(height: 4),
              SelectableText(company.website!,
                  style: const TextStyle(color: AppColors.royalBlue)),
            ],
            const SizedBox(height: 8),
            Text(company.description,
                maxLines: 4, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 16),
            DropdownButtonFormField<VerificationStatus>(
              initialValue: _status,
              isExpanded: true,
              decoration:
                  const InputDecoration(labelText: 'Verification status'),
              items: [
                for (final status in VerificationStatus.values)
                  DropdownMenuItem<VerificationStatus>(
                      value: status, child: Text(status.label)),
              ],
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _status = value ?? _status),
            ),
            const SizedBox(height: 8),
            const Text(
              'Users see a green "Verified company" badge only when the status is Verified.',
              style: TextStyle(color: AppColors.secondaryText, fontSize: 13),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: (!changed || _saving) ? null : _save,
              child: _saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}