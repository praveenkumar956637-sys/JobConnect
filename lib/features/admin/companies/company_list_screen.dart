import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/company_logo.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../models/company.dart';
import '../../../services/providers.dart';
import 'company_form_screen.dart';
import 'real_companies_screen.dart';

const Color _successTint = Color(0x1A16A34A);
const Color _errorTint = Color(0x1ADC2626);
const Color _greyTint = Color(0x1A64748B);

enum _StatusFilter { all, published, unpublished }

String _filterLabel(_StatusFilter filter) {
  switch (filter) {
    case _StatusFilter.all:
      return 'All';
    case _StatusFilter.published:
      return 'Published';
    case _StatusFilter.unpublished:
      return 'Unpublished';
  }
}

class CompanyListScreen extends ConsumerStatefulWidget {
  const CompanyListScreen({super.key});

  @override
  ConsumerState<CompanyListScreen> createState() => _CompanyListScreenState();
}

class _CompanyListScreenState extends ConsumerState<CompanyListScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  _StatusFilter _filter = _StatusFilter.all;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Company> _applyFilters(List<Company> all) {
    final q = _query.trim().toLowerCase();
    return all.where((c) {
      if (_filter == _StatusFilter.published && !c.published) return false;
      if (_filter == _StatusFilter.unpublished && c.published) return false;
      if (q.isEmpty) return true;
      return c.name.toLowerCase().contains(q) ||
          c.industry.toLowerCase().contains(q) ||
          c.location.toLowerCase().contains(q);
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

  Future<void> _openForm([Company? company]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => CompanyFormScreen(company: company),
      ),
    );
    if (saved == true && mounted) _showMessage('Company saved');
  }

  Future<void> _openRealCompanies() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const RealCompaniesScreen()),
    );
  }

  Future<void> _togglePublished(Company company, bool value) async {
    try {
      await ref
          .read(companyRepositoryProvider)
          .setPublished(company.id, value);
    } catch (error) {
      if (!mounted) return;
      _showMessage(friendlyError(error), isError: true);
    }
  }

  Future<void> _delete(Company company) async {
    final repository = ref.read(companyRepositoryProvider);
    try {
      final hasJobs = await repository.hasJobs(company.id);
      if (!mounted) return;
      if (hasJobs) {
        await showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Cannot delete company'),
            content: Text(
              '${company.name} still has jobs. Delete or move its jobs first.',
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
          title: const Text('Delete company?'),
          content: Text('Delete ${company.name}? This cannot be undone.'),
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

      await repository.delete(company.id);
      if (!mounted) return;
      _showMessage('Company deleted');
    } catch (error) {
      if (!mounted) return;
      _showMessage(friendlyError(error), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final companies = ref.watch(adminCompaniesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Companies')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.royalBlue,
        foregroundColor: AppColors.white,
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Add company'),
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
                    label: 'Search by name, industry or location',
                    icon: Icons.search,
                    onChanged: (value) => setState(() => _query = value),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [
                      ActionChip(
                        avatar: const Icon(Icons.cloud_download_outlined, size: 18),
                        label: const Text('Fetch 20 Real Companies'),
                        onPressed: _openRealCompanies,
                      ),
                      for (final filter in _StatusFilter.values)
                        ChoiceChip(
                          label: Text(_filterLabel(filter)),
                          selected: _filter == filter,
                          onSelected: (_) => setState(() => _filter = filter),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: companies.when(
                loading: () =>
                    const LoadingView(message: 'Loading companies...'),
                error: (error, stackTrace) => ErrorState(
                  message: friendlyError(error),
                  onRetry: () => ref.invalidate(adminCompaniesProvider),
                ),
                data: (all) {
                  if (all.isEmpty) {
                    return EmptyState(
                      icon: Icons.business_outlined,
                      title: 'No companies yet',
                      message: 'Add your first company to get started.',
                      actionLabel: 'Add company',
                      onAction: () => _openForm(),
                    );
                  }
                  final shown = _applyFilters(all);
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
                      final company = shown[index];
                      return _CompanyCard(
                        company: company,
                        onTap: () => _openForm(company),
                        onTogglePublished: (value) =>
                            _togglePublished(company, value),
                        onDelete: () => _delete(company),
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

class _CompanyCard extends StatelessWidget {
  const _CompanyCard({
    required this.company,
    required this.onTap,
    required this.onTogglePublished,
    required this.onDelete,
  });

  final Company company;
  final VoidCallback onTap;
  final ValueChanged<bool> onTogglePublished;
  final VoidCallback onDelete;

  _Badge _verificationBadge() {
    final status = company.verificationStatus;
    switch (status) {
      case VerificationStatus.verified:
        return _Badge(
            label: status.label, color: AppColors.success, tint: _successTint);
      case VerificationStatus.rejected:
        return _Badge(
            label: status.label, color: AppColors.error, tint: _errorTint);
      case VerificationStatus.pending:
        return _Badge(
            label: status.label,
            color: AppColors.royalBlue,
            tint: AppColors.royalBlueTint);
      case VerificationStatus.unverified:
        return _Badge(
            label: status.label,
            color: AppColors.secondaryText,
            tint: _greyTint);
    }
  }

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
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CompanyLogo(name: company.name, logoUrl: company.logoUrl),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      company.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${company.industry} · ${company.location}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.secondaryText),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (company.isDemo)
                          const _Badge(
                            label: 'Demo data',
                            color: AppColors.royalBlue,
                            tint: AppColors.royalBlueTint,
                          ),
                        _verificationBadge(),
                        _Badge(
                          label:
                              company.published ? 'Published' : 'Unpublished',
                          color: company.published
                              ? AppColors.success
                              : AppColors.secondaryText,
                          tint: company.published ? _successTint : _greyTint,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Switch(
                    value: company.published,
                    onChanged: onTogglePublished,
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'More',
                    onSelected: (value) {
                      if (value == 'edit') onTap();
                      if (value == 'delete') onDelete();
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem<String>(value: 'edit', child: Text('Edit')),
                      PopupMenuItem<String>(
                          value: 'delete', child: Text('Delete')),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.color, required this.tint});

  final String label;
  final Color color;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}