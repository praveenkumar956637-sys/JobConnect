import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/open_link.dart';
import '../../../core/widgets/company_logo.dart';
import '../../../core/widgets/verified_badge.dart';
import '../../../core/widgets/error_state.dart';
import '../../../models/company.dart';
import '../../../services/home_providers.dart';
import '../jobs/job_detail_screen.dart';
import '../jobs/user_job_card.dart';

class CompanyJobsScreen extends ConsumerWidget {
  const CompanyJobsScreen({super.key, required this.company});

  final Company company;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jobs = ref.watch(companyJobsProvider(company.id));

    return Scaffold(
      appBar: AppBar(title: Text(company.name)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                CompanyLogo(
                    name: company.name, logoUrl: company.logoUrl, size: 56),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        company.name,
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                      if (company.verificationStatus ==
                          VerificationStatus.verified)
                        const VerifiedBadge(),
                      Text(
                        '${company.industry} \u00B7 ${company.location}',
                        style: const TextStyle(color: AppColors.secondaryText),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(company.description),
            if (company.website != null || company.careersUrl != null) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (company.website != null)
                    OutlinedButton.icon(
                      onPressed: () => openLink(context, company.website),
                      icon: const Icon(Icons.language, size: 18),
                      label: const Text('Official website'),
                    ),
                  if (company.careersUrl != null)
                    OutlinedButton.icon(
                      onPressed: () => openLink(context, company.careersUrl),
                      icon: const Icon(Icons.work_outline, size: 18),
                      label: const Text('Careers page'),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 20),
            const Text(
              'Open jobs',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            jobs.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, stackTrace) => SizedBox(
                height: 220,
                child: ErrorState(
                  message: friendlyError(error),
                  onRetry: () => ref.invalidate(companyJobsProvider(company.id)),
                ),
              ),
              data: (list) {
                if (list.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      company.careersUrl != null
                          ? 'No jobs are listed in JobConnect for this company right now. See current openings on its official careers page.'
                          : 'This company has no open jobs right now.',
                      style: const TextStyle(color: AppColors.secondaryText),
                    ),
                  );
                }
                return Column(
                  children: [
                    for (final job in list) ...[
                      UserJobCard(
                        job: job,
                        companyName: company.name,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => JobDetailScreen(job: job),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}