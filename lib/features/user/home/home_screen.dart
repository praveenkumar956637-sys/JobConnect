import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/profile_text.dart';
import '../../../core/widgets/brand_logo.dart';
import '../../../core/widgets/company_logo.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../core/widgets/verified_badge.dart';
import '../../../models/company.dart';
import '../../../models/job.dart';
import '../../../models/user_profile.dart';
import '../../../services/application_providers.dart';
import '../../../services/home_providers.dart';
import '../../../services/notification_providers.dart';
import '../../../services/profile_providers.dart';
import '../../../services/skills_providers.dart';
import '../../../services/user_providers.dart';
import '../../career/recommendations.dart';
import '../career/my_skills_screen.dart';
import '../jobs/job_detail_screen.dart';
import '../jobs/user_job_card.dart';
import '../profile/profile_form_logic.dart';
import '../saved/saved_jobs_screen.dart';
import 'application_summary.dart';
import 'company_jobs_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({
    super.key,
    required this.onMenu,
    required this.onOpenNotifications,
    required this.onBrowse,
    required this.onOpenApplications,
    required this.onOpenProfile,
  });

  final VoidCallback onMenu;
  final VoidCallback onOpenNotifications;
  final VoidCallback onBrowse;
  final VoidCallback onOpenApplications;
  final VoidCallback onOpenProfile;

  void _openJob(BuildContext context, Job job) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => JobDetailScreen(job: job)),
    );
  }

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider).value;
    final skillsAsync = ref.watch(mySkillsProvider);
    final skills = mergeSkills(profile?.skills ?? const <String>[], skillsAsync.value ?? const <String>[]);
    final companies = ref.watch(publishedCompaniesProvider).when(
          data: (list) => list,
          loading: () => const <Company>[],
          error: (error, stackTrace) => const <Company>[],
        );
    final companyNames = {for (final c in companies) c.id: c.name};
    final recent = ref.watch(recentJobsProvider);
    final applications = ref.watch(myApplicationsProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Menu',
          icon: const Icon(Icons.menu),
          onPressed: onMenu,
        ),
        title: const BrandLogo(height: 30, onDark: true),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            icon: _BellIcon(count: ref.watch(unreadNotificationCountProvider)),
            onPressed: onOpenNotifications,
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(recentJobsProvider);
            ref.invalidate(publishedCompaniesProvider);
            ref.invalidate(mySkillsProvider);
            await ref.read(recentJobsProvider.future).then((_) {}, onError: (_) {});
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              _GreetingCard(profile: profile),
              if (profile != null && !profile.hasName) ...[
                const SizedBox(height: 12),
                _ShortcutTile(
                  icon: Icons.person_add_alt_1_outlined,
                  title: 'Complete your profile',
                  subtitle: 'Add your name so we can greet you properly',
                  onTap: onOpenProfile,
                ),
              ],
              const SizedBox(height: 16),
              _SearchBar(onTap: onBrowse),
              const SizedBox(height: 24),
              const _SectionHeader('My applications'),
              applications.when(
                loading: () => const _Loading(),
                error: (error, stackTrace) =>
                    _InlineMessage(friendlyError(error)),
                data: (list) => _ApplicationSummaryRow(
                  summary: ApplicationSummary.from(list),
                  onTap: onOpenApplications,
                ),
              ),
              const SizedBox(height: 24),
              recent.when(
                loading: () => const _Loading(),
                error: (error, stackTrace) =>
                    _InlineMessage(friendlyError(error)),
                data: (jobs) {
                  final recommendations =
                      recommendJobs(jobs: jobs, userSkills: skills);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _SectionHeader(
                        'Recommended for you',
                        actionLabel: 'View all',
                        onAction: onBrowse,
                      ),
                      if (skillsAsync.isLoading && skills.isEmpty)
                        const _Loading()
                      else if (skills.isEmpty)
                        _ShortcutTile(
                          icon: Icons.psychology_outlined,
                          title: 'Add your skills',
                          subtitle: 'Get jobs that match what you can do',
                          onTap: () => _open(context, const MySkillsScreen()),
                        )
                      else if (recommendations.isEmpty)
                        const _InlineMessage(
                            'No close matches among the latest jobs yet.')
                      else
                        _JobColumn(
                          jobs: [for (final r in recommendations) r.job],
                          companyNames: companyNames,
                          onOpen: (job) => _openJob(context, job),
                        ),
                      const SizedBox(height: 24),
                      _SectionHeader(
                        'Latest jobs',
                        actionLabel: 'View all',
                        onAction: onBrowse,
                      ),
                      if (jobs.isEmpty)
                        const _InlineMessage('No published jobs yet.')
                      else
                        _JobColumn(
                          jobs: jobs.take(5).toList(),
                          companyNames: companyNames,
                          onOpen: (job) => _openJob(context, job),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 12),
              const _SectionHeader('Companies'),
              if (companies.isEmpty)
                const _InlineMessage('No companies to show yet.')
              else
                SizedBox(
                  height: 150,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: companies.length > 12 ? 12 : companies.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(width: 12),
                    itemBuilder: (context, index) => _CompanyCard(
                      company: companies[index],
                      onTap: () => _open(
                        context,
                        CompanyJobsScreen(company: companies[index]),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 24),
              const _SectionHeader('Shortcuts'),
              _ShortcutTile(
                icon: Icons.favorite_border,
                title: 'Saved jobs',
                subtitle: 'Jobs you saved for later',
                onTap: () => _open(context, const SavedJobsScreen()),
              ),
              const SizedBox(height: 12),
              _ShortcutTile(
                icon: Icons.manage_search,
                title: 'Browse all jobs',
                subtitle: 'Search and filter open vacancies',
                onTap: onBrowse,
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _GreetingCard extends StatelessWidget {
  const _GreetingCard({required this.profile});

  final UserProfile? profile;

  @override
  Widget build(BuildContext context) {
    final greeting = greetingFor(DateTime.now());
    final first = profile?.firstName ?? '';
    final headline = first.isEmpty ? '$greeting!' : '$greeting, $first!';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.navy,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33142B4A),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          UserAvatar(
            name: profile?.name ?? '',
            photoUrl: profile?.photoUrl,
            radius: 28,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  headline,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Ready to find your next opportunity?',
                  style: TextStyle(color: AppColors.border),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        onTap: onTap,
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(Icons.search, color: AppColors.secondaryText),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Search jobs, skills or companies',
                  style: TextStyle(color: AppColors.secondaryText),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title, {this.actionLabel, this.onAction});

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
          ),
          if (actionLabel != null)
            TextButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(24),
      child: Center(child: CircularProgressIndicator()),
    );
  }
}

class _InlineMessage extends StatelessWidget {
  const _InlineMessage(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(text, style: const TextStyle(color: AppColors.secondaryText)),
    );
  }
}

class _JobColumn extends StatelessWidget {
  const _JobColumn({
    required this.jobs,
    required this.companyNames,
    required this.onOpen,
  });

  final List<Job> jobs;
  final Map<String, String> companyNames;
  final void Function(Job job) onOpen;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final job in jobs) ...[
          UserJobCard(
            job: job,
            companyName: companyNames[job.companyId] ?? 'Company unavailable',
            onTap: () => onOpen(job),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _ApplicationSummaryRow extends StatelessWidget {
  const _ApplicationSummaryRow({required this.summary, required this.onTap});

  final ApplicationSummary summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    if (summary.total == 0) {
      return _ShortcutTile(
        icon: Icons.assignment_outlined,
        title: 'No applications yet',
        subtitle: 'Apply to a job and track it here',
        onTap: onTap,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: _StatTile(
                value: summary.inProgress,
                label: 'In progress',
                color: AppColors.royalBlue,
                onTap: onTap,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatTile(
                value: summary.shortlisted,
                label: 'Shortlisted / interview',
                color: AppColors.navy,
                onTap: onTap,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatTile(
                value: summary.offered,
                label: 'Offered',
                color: AppColors.success,
                onTap: onTap,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          '${summary.total} application${summary.total == 1 ? '' : 's'} in total'
          '${summary.rejected > 0 ? ' · ${summary.rejected} rejected' : ''}',
          style: const TextStyle(color: AppColors.secondaryText, fontSize: 13),
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.value,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final int value;
  final String label;
  final Color color;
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
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$value',
                style: TextStyle(
                    color: color, fontSize: 26, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: AppColors.secondaryText, fontSize: 12),
              ),
            ],
          ),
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
    return SizedBox(
      width: 140,
      child: Card(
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
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CompanyLogo(
                    name: company.name, logoUrl: company.logoUrl, size: 40),
                const SizedBox(height: 8),
                Text(
                  company.name,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600),
                ),
                if (company.verificationStatus == VerificationStatus.verified)
                  const VerifiedBadge(compact: true),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ShortcutTile extends StatelessWidget {
  const _ShortcutTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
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
      child: ListTile(
        leading: Icon(icon, color: AppColors.royalBlue),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
class _BellIcon extends StatelessWidget {
  const _BellIcon({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Badge(
      isLabelVisible: count > 0,
      label: Text(count > 9 ? '9+' : '$count'),
      child: const Icon(Icons.notifications_none),
    );
  }
}