import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/widgets/app_primary_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../models/company.dart';
import '../../../models/job.dart';
import '../../../repositories/catalog_repository.dart';
import '../../../services/user_providers.dart';
import 'job_detail_screen.dart';
import 'job_filters.dart';
import 'user_job_card.dart';

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  JobFilters _filters = const JobFilters();

  List<Job> _jobs = const <Job>[];
  JobCursor? _cursor;
  bool _hasMore = false;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchFirstPage();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchFirstPage() async {
    try {
      final page = await ref.read(catalogRepositoryProvider).fetchPublishedJobs();
      if (!mounted) return;
      setState(() {
        _jobs = page.jobs;
        _cursor = page.cursor;
        _hasMore = page.hasMore;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = friendlyError(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _retry() {
    setState(() {
      _loading = true;
      _error = null;
    });
    _fetchFirstPage();
  }

  Future<void> _loadMore() async {
    final cursor = _cursor;
    if (_loadingMore || !_hasMore || cursor == null) return;
    setState(() => _loadingMore = true);
    try {
      final page = await ref
          .read(catalogRepositoryProvider)
          .fetchPublishedJobs(after: cursor);
      if (!mounted) return;
      final known = _jobs.map((job) => job.id).toSet();
      setState(() {
        _jobs = [..._jobs, ...page.jobs.where((job) => !known.contains(job.id))];
        _cursor = page.cursor;
        _hasMore = page.hasMore;
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(friendlyError(error)),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _openFilters(Map<String, String> companyNames) async {
    final locations = _jobs.map((job) => job.location).toSet();
    final experiences = _jobs.map((job) => job.experienceRequired).toSet();
    final companyIds = _jobs.map((job) => job.companyId).toSet();

    // Keep an already-chosen value selectable even if it is not loaded now.
    final chosenLocation = _filters.location;
    if (chosenLocation != null) locations.add(chosenLocation);
    final chosenExperience = _filters.experience;
    if (chosenExperience != null) experiences.add(chosenExperience);
    final chosenCompany = _filters.companyId;
    if (chosenCompany != null) companyIds.add(chosenCompany);

    final companies = [
      for (final id in companyIds)
        MapEntry(id, companyNames[id] ?? 'Company unavailable'),
    ]..sort((a, b) => a.value.toLowerCase().compareTo(b.value.toLowerCase()));

    final result = await showModalBottomSheet<JobFilters>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => _FilterSheet(
        initial: _filters,
        locations: locations.toList()..sort(),
        experiences: experiences.toList()..sort(),
        companies: companies,
      ),
    );
    if (result != null && mounted) setState(() => _filters = result);
  }

  void _openDetail(Job job) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => JobDetailScreen(job: job)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final companies = ref.watch(publishedCompaniesProvider).when(
          data: (list) => list,
          loading: () => const <Company>[],
          error: (error, stackTrace) => const <Company>[],
        );
    final companyNames = {for (final c in companies) c.id: c.name};
    final shown = applyJobFilters(
      jobs: _jobs,
      query: _query,
      filters: _filters,
      companyNames: companyNames,
    );
    final narrowed = _query.trim().isNotEmpty || _filters.hasActive;

    return Scaffold(
      appBar: AppBar(title: const Text('Explore jobs')),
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
                    runSpacing: 4,
                    children: [
                      ActionChip(
                        avatar: const Icon(Icons.tune, size: 18),
                        label: Text(
                          _filters.hasActive
                              ? 'Filters (${_filters.activeCount})'
                              : 'Filters and sort',
                        ),
                        onPressed: () => _openFilters(companyNames),
                      ),
                      if (_filters.location case final location?)
                        InputChip(
                          label: Text(location),
                          onDeleted: () => setState(
                            () => _filters = _filters.without(location: true),
                          ),
                        ),
                      if (_filters.employmentType case final type?)
                        InputChip(
                          label: Text(type.label),
                          onDeleted: () => setState(
                            () => _filters =
                                _filters.without(employmentType: true),
                          ),
                        ),
                      if (_filters.experience case final experience?)
                        InputChip(
                          label: Text(experience),
                          onDeleted: () => setState(
                            () => _filters = _filters.without(experience: true),
                          ),
                        ),
                      if (_filters.companyId case final companyId?)
                        InputChip(
                          label: Text(
                            companyNames[companyId] ?? 'Company unavailable',
                          ),
                          onDeleted: () => setState(
                            () => _filters = _filters.without(company: true),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(child: _buildBody(shown, companyNames, narrowed)),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(
    List<Job> shown,
    Map<String, String> companyNames,
    bool narrowed,
  ) {
    if (_loading) return const LoadingView(message: 'Loading jobs...');
    if (_error != null && _jobs.isEmpty) {
      return ErrorState(message: _error!, onRetry: _retry);
    }
    if (_jobs.isEmpty) {
      return EmptyState(
        icon: Icons.work_outline,
        title: 'No jobs yet',
        message: 'There are no published jobs right now. Check back soon.',
        actionLabel: 'Refresh',
        onAction: _retry,
      );
    }
    if (shown.isEmpty) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const EmptyState(
            icon: Icons.search_off,
            title: 'No matches',
            message:
                'Try a different search or filter, or load more jobs below.',
          ),
          if (_hasMore) _loadMoreButton(),
        ],
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(publishedCompaniesProvider);
        await _fetchFirstPage();
      },
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: shown.length + 1,
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          if (index == shown.length) {
            return Column(
              children: [
                if (narrowed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      'Showing matches among the ${_jobs.length} jobs loaded so far.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: AppColors.secondaryText, fontSize: 13),
                    ),
                  ),
                if (_hasMore) _loadMoreButton(),
              ],
            );
          }
          final job = shown[index];
          return UserJobCard(
            job: job,
            companyName: companyNames[job.companyId] ?? 'Company unavailable',
            onTap: () => _openDetail(job),
          );
        },
      ),
    );
  }

  Widget _loadMoreButton() {
    if (_loadingMore) {
      return const Padding(
        padding: EdgeInsets.all(12),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: OutlinedButton(
        onPressed: _loadMore,
        child: const Text('Load more jobs'),
      ),
    );
  }
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({
    required this.initial,
    required this.locations,
    required this.experiences,
    required this.companies,
  });

  final JobFilters initial;
  final List<String> locations;
  final List<String> experiences;
  final List<MapEntry<String, String>> companies;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late String? _location = widget.initial.location;
  late EmploymentType? _type = widget.initial.employmentType;
  late String? _experience = widget.initial.experience;
  late String? _companyId = widget.initial.companyId;
  late JobSort _sort = widget.initial.sort;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Filter and sort',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String?>(
              initialValue: _location,
              isExpanded: true,
              decoration: appInputDecoration(
                  label: 'Location', icon: Icons.place_outlined),
              items: [
                const DropdownMenuItem<String?>(
                    value: null, child: Text('Any location')),
                for (final location in widget.locations)
                  DropdownMenuItem<String?>(
                    value: location,
                    child: Text(location, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (value) => setState(() => _location = value),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<EmploymentType?>(
              initialValue: _type,
              isExpanded: true,
              decoration: appInputDecoration(
                  label: 'Employment type', icon: Icons.badge_outlined),
              items: [
                const DropdownMenuItem<EmploymentType?>(
                    value: null, child: Text('Any type')),
                for (final type in EmploymentType.values)
                  DropdownMenuItem<EmploymentType?>(
                      value: type, child: Text(type.label)),
              ],
              onChanged: (value) => setState(() => _type = value),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String?>(
              initialValue: _experience,
              isExpanded: true,
              decoration: appInputDecoration(
                  label: 'Experience', icon: Icons.school_outlined),
              items: [
                const DropdownMenuItem<String?>(
                    value: null, child: Text('Any experience')),
                for (final experience in widget.experiences)
                  DropdownMenuItem<String?>(
                    value: experience,
                    child: Text(experience, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (value) => setState(() => _experience = value),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String?>(
              initialValue: _companyId,
              isExpanded: true,
              decoration: appInputDecoration(
                  label: 'Company', icon: Icons.business_outlined),
              items: [
                const DropdownMenuItem<String?>(
                    value: null, child: Text('Any company')),
                for (final entry in widget.companies)
                  DropdownMenuItem<String?>(
                    value: entry.key,
                    child: Text(entry.value, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (value) => setState(() => _companyId = value),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<JobSort>(
              initialValue: _sort,
              isExpanded: true,
              decoration:
                  appInputDecoration(label: 'Sort by', icon: Icons.sort),
              items: [
                for (final sort in JobSort.values)
                  DropdownMenuItem<JobSort>(
                      value: sort, child: Text(sort.label)),
              ],
              onChanged: (value) => setState(() => _sort = value ?? _sort),
            ),
            const SizedBox(height: 20),
            AppPrimaryButton(
              label: 'Show results',
              onPressed: () => Navigator.of(context).pop(
                JobFilters(
                  location: _location,
                  employmentType: _type,
                  experience: _experience,
                  companyId: _companyId,
                  sort: _sort,
                ),
              ),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.of(context).pop(JobFilters(sort: _sort)),
              child: const Text('Clear filters'),
            ),
          ],
        ),
      ),
    );
  }
}