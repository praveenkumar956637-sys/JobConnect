import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/open_link.dart';
import '../../../core/widgets/app_primary_button.dart';
import '../../../core/widgets/company_logo.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../models/company.dart';
import '../../../services/real_company_logic.dart';
import '../../../services/real_company_providers.dart';

/// Review the bundled list of 20 real companies, tick the ones to add and
/// save them. Companies that already exist are skipped.
class RealCompaniesScreen extends ConsumerStatefulWidget {
  const RealCompaniesScreen({super.key});

  @override
  ConsumerState<RealCompaniesScreen> createState() =>
      _RealCompaniesScreenState();
}

class _RealCompaniesScreenState extends ConsumerState<RealCompaniesScreen> {
  bool _loading = false;
  String? _error;
  RealCompanyCatalog? _catalog;
  Set<String> _selected = <String>{};
  bool _verifyAndPublish = false;
  bool _saving = false;

  void _message(String text, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: isError ? AppColors.error : AppColors.success,
      ),
    );
  }

  Future<void> _fetch() async {
    if (_loading || _saving) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final catalog = await ref.read(realCompanyServiceProvider).fetch();
      if (!mounted) return;
      setState(() {
        _catalog = catalog;
        _selected = <String>{};
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error is RealCompanyException
            ? error.message
            : friendlyError(error);
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _add() async {
    final catalog = _catalog;
    if (catalog == null || _saving) return;
    final chosen = [
      for (final company in catalog.companies)
        if (_selected.contains(company.id) &&
            !catalog.duplicates.containsKey(company.id))
          company,
    ];
    if (chosen.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Add ${chosen.length} companies?'),
        content: Text(
          _verifyAndPublish
              ? 'They will be saved as Verified and Published, so users can see them. Only continue if you have opened their links and checked them.'
              : 'They will be saved as "Pending review" and Unpublished. You can publish each one later from Companies.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _saving = true);
    final service = ref.read(realCompanyServiceProvider);
    try {
      final outcome = await service.addSelected(
        chosen,
        verifyAndPublish: _verifyAndPublish,
      );
      if (!mounted) return;
      _message(outcome.summary);
      try {
        final fresh = await service.fetch();
        if (!mounted) return;
        setState(() {
          _catalog = fresh;
          _selected = <String>{};
        });
      } catch (_) {
        // The save worked; the list will refresh next time.
      }
    } catch (error) {
      if (!mounted) return;
      _message(
        '${friendlyError(error)} Tap Add again to retry. Companies already saved are skipped.',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _intro() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.business_outlined,
                  size: 56, color: AppColors.royalBlue),
              const SizedBox(height: 16),
              const Text(
                '20 real IT companies',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              const Text(
                'Load the list, check each company\'s website and careers page, tick the ones you want and add them. Companies that already exist are skipped.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.secondaryText),
              ),
              const SizedBox(height: 20),
              AppPrimaryButton(
                label: 'Fetch 20 Real Companies',
                onPressed: _fetch,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _list(RealCompanyCatalog catalog) {
    final selectable = catalog.selectableIds;
    final chosenCount = _selected.where(selectable.contains).length;
    final duplicateCount = catalog.duplicates.length;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  duplicateCount == 0
                      ? 'Review each company. Open its website and careers page to check them, then tick the ones to add.'
                      : 'Review each company. $duplicateCount already in JobConnect and cannot be added again.',
                  style: const TextStyle(color: AppColors.secondaryText),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  TextButton(
                    onPressed: _saving
                        ? null
                        : () => setState(() => _selected = {...selectable}),
                    child: const Text('Select all'),
                  ),
                  TextButton(
                    onPressed: _saving
                        ? null
                        : () => setState(() => _selected = <String>{}),
                    child: const Text('Clear'),
                  ),
                  const Spacer(),
                  Text(
                    '$chosenCount selected',
                    style: const TextStyle(color: AppColors.secondaryText),
                  ),
                  const SizedBox(width: 8),
                ],
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                itemCount: catalog.companies.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final company = catalog.companies[index];
                  return _CompanyTile(
                    company: company,
                    selected: _selected.contains(company.id),
                    duplicateReason: catalog.duplicates[company.id],
                    enabled: !_saving,
                    onToggle: () => setState(
                      () => _selected = toggleId(_selected, company.id),
                    ),
                  );
                },
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              decoration: const BoxDecoration(
                color: AppColors.white,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Mark as verified and publish'),
                    subtitle: const Text(
                      'Turn on only after you opened the links and they are correct. Off: saved as "Pending review" and hidden from users.',
                    ),
                    value: _verifyAndPublish,
                    onChanged: _saving
                        ? null
                        : (value) => setState(() => _verifyAndPublish = value),
                  ),
                  AppPrimaryButton(
                    label: chosenCount == 0
                        ? 'Add Selected Companies'
                        : 'Add Selected Companies ($chosenCount)',
                    isLoading: _saving,
                    onPressed: chosenCount == 0 ? null : _add,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final catalog = _catalog;
    final Widget body;
    if (_loading) {
      body = const LoadingView(message: 'Loading the 20 companies...');
    } else if (_error != null) {
      body = ErrorState(message: _error!, onRetry: _fetch);
    } else if (catalog == null) {
      body = _intro();
    } else {
      body = _list(catalog);
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Real companies')),
      body: SafeArea(child: body),
    );
  }
}

class _CompanyTile extends StatelessWidget {
  const _CompanyTile({
    required this.company,
    required this.selected,
    required this.duplicateReason,
    required this.enabled,
    required this.onToggle,
  });

  final Company company;
  final bool selected;
  final String? duplicateReason;
  final bool enabled;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final duplicate = duplicateReason != null;
    final canToggle = enabled && !duplicate;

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
        onTap: canToggle ? onToggle : null,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Checkbox(
                value: duplicate ? false : selected,
                onChanged: canToggle ? (_) => onToggle() : null,
              ),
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
                      '${company.industry} \u00B7 ${company.location}',
                      style: const TextStyle(color: AppColors.secondaryText),
                    ),
                    const SizedBox(height: 6),
                    if (duplicate)
                      Text(
                        duplicateReason!,
                        style: const TextStyle(
                          color: AppColors.secondaryText,
                          fontStyle: FontStyle.italic,
                        ),
                      )
                    else ...[
                      Text(
                        'Website: ${company.website ?? '-'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13),
                      ),
                      Text(
                        'Careers: ${company.careersUrl ?? '-'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13),
                      ),
                      Wrap(
                        spacing: 4,
                        children: [
                          if (company.website != null)
                            TextButton.icon(
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                              ),
                              onPressed: () =>
                                  openLink(context, company.website),
                              icon: const Icon(Icons.language, size: 18),
                              label: const Text('Website'),
                            ),
                          if (company.careersUrl != null)
                            TextButton.icon(
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                              ),
                              onPressed: () =>
                                  openLink(context, company.careersUrl),
                              icon: const Icon(Icons.work_outline, size: 18),
                              label: const Text('Careers page'),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}