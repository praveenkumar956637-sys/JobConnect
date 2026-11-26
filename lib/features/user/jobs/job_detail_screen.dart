import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/widgets/app_primary_button.dart';
import '../../../core/widgets/company_logo.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../models/company.dart';
import '../../../models/job.dart';
import '../../../services/application_providers.dart';
import '../../../services/user_providers.dart';
import 'application_actions.dart';
import '../career/skill_match_card.dart';
import '../../../core/widgets/verified_badge.dart';
import 'saved_actions.dart';
import '../../../core/utils/open_link.dart';

class JobDetailScreen extends ConsumerWidget {
  const JobDetailScreen({super.key, required this.job});

  final Job job;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final companies = ref.watch(publishedCompaniesProvider).when(
          data: (list) => list,
          loading: () => const <Company>[],
          error: (error, stackTrace) => const <Company>[],
        );
    final company = companies.where((c) => c.id == job.companyId).firstOrNull;
    final saved = ref.watch(savedJobIdsProvider).when(
          data: (ids) => ids.contains(job.id),
          loading: () => false,
          error: (error, stackTrace) => false,
        );
    final applications = ref.watch(myApplicationsProvider);
    final existing = applications.value
        ?.where((a) => a.jobId == job.id)
        .firstOrNull;
    final salary = job.salaryText;

    final String applyLabel;
    final VoidCallback? applyAction;
    if (existing != null) {
      applyLabel = 'Applied · ${existing.status.label}';
      applyAction = null;
    } else if (applications.isLoading) {
      applyLabel = 'Checking...';
      applyAction = null;
    } else {
      applyLabel = 'Apply now';
      applyAction = () => applyToJob(context, ref, job);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Job details'),
        actions: [
          IconButton(
            tooltip: saved ? 'Remove from saved' : 'Save job',
            icon: Icon(saved ? Icons.favorite : Icons.favorite_border),
            onPressed: () =>
                toggleSavedJob(context, ref, job.id, currentlySaved: saved),
          ),
          PopupMenuButton<String>(
            tooltip: 'More',
            onSelected: (value) {
              if (value == 'report') reportJob(context, ref, job);
            },
            itemBuilder: (context) => const [
              PopupMenuItem<String>(
                value: 'report',
                child: Text('Report this job'),
              ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: AppPrimaryButton(label: applyLabel, onPressed: applyAction),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              job.title,
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                CompanyLogo(
                  name: company?.name ?? '?',
                  logoUrl: company?.logoUrl,
                  size: 44,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        company?.name ?? 'Company unavailable',
                        style: const TextStyle(
                          color: AppColors.royalBlue,
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      if (company?.verificationStatus == VerificationStatus.verified)
                        const VerifiedBadge(),
                      if (company != null)
                        Text(
                          '${company.industry} · ${company.location}',
                          style:
                              const TextStyle(color: AppColors.secondaryText),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            if (job.isDemo) ...[
              const SizedBox(height: 12),
              const Wrap(
                children: [
                  StatusBadge(label: 'Demo data', tone: BadgeTone.info),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'This is sample data, not a real vacancy.',
                style: TextStyle(color: AppColors.secondaryText),
              ),
            ],
            const SizedBox(height: 16),
            _InfoRow(
              icon: Icons.place_outlined,
              text: '${job.location} · ${job.workArrangement.label}',
            ),
            _InfoRow(
              icon: Icons.badge_outlined,
              text: job.employmentType.label,
            ),
            _InfoRow(
              icon: Icons.school_outlined,
              text: 'Experience: ${job.experienceRequired}',
            ),
            if (salary != null)
              _InfoRow(icon: Icons.currency_rupee, text: salary),
            const SizedBox(height: 16),
            SkillMatchCard(job: job),
            const SizedBox(height: 16),
            const _SectionTitle('Required skills'),
            if (job.requiredSkills.isEmpty)
              const Text('No specific skills listed.')
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final skill in job.requiredSkills)
                    Chip(
                      label: Text(skill),
                      backgroundColor: AppColors.royalBlueTint,
                      side: BorderSide.none,
                    ),
                ],
              ),
            const SizedBox(height: 20),
            const _SectionTitle('About the job'),
            Text(job.description),
            if (job.applyUrl != null) ...[
              const SizedBox(height: 16),
              if (job.sourceVerified)
                const Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Icon(Icons.verified, size: 16, color: AppColors.success),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Official posting checked by an Admin',
                          style: TextStyle(
                              color: AppColors.success,
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              OutlinedButton.icon(
                onPressed: () => openLink(context, job.applyUrl),
                icon: const Icon(Icons.open_in_new, size: 18),
                label: const Text('View official posting'),
              ),
            ],
            if (job.responsibilities.isNotEmpty) ...[
              const SizedBox(height: 20),
              const _SectionTitle('Responsibilities'),
              for (final item in job.responsibilities)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('•  '),
                      Expanded(child: Text(item)),
                    ],
                  ),
                ),
            ],
            const SizedBox(height: 20),
            const _SectionTitle('About the company'),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(AppTheme.radius),
                border: Border.all(color: AppColors.border),
              ),
              child: company == null
                  ? const Text('Company details are not available.')
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(company.description),
                        if (company.website != null) ...[
                          const SizedBox(height: 8),
                          SelectableText(
                            company.website!,
                            style: const TextStyle(color: AppColors.royalBlue),
                          ),
                        ],
                      ],
                    ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.secondaryText),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}