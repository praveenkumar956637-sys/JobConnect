import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../models/job.dart';
import '../../../services/user_providers.dart';
import '../../../services/verified_providers.dart';
import '../career/skill_match_card.dart';
import 'saved_actions.dart';

class UserJobCard extends ConsumerWidget {
  const UserJobCard({
    super.key,
    required this.job,
    required this.companyName,
    required this.onTap,
  });

  final Job job;
  final String companyName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(savedJobIdsProvider).when(
          data: (ids) => ids.contains(job.id),
          loading: () => false,
          error: (error, stackTrace) => false,
        );
    final verified = ref.watch(verifiedCompanyIdsProvider).contains(job.companyId);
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
        onTap: onTap,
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
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            companyName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.royalBlue,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (verified) ...[
                          const SizedBox(width: 4),
                          const Tooltip(
                            message: 'Verified company',
                            child: Icon(Icons.verified,
                                size: 16, color: AppColors.success),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${job.location} · ${job.workArrangement.label} · ${job.employmentType.label}',
                      style: const TextStyle(
                          color: AppColors.secondaryText, fontSize: 13),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Experience: ${job.experienceRequired}',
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
                    SkillMatchChip(job: job),
                    if (job.isDemo) ...[
                      const SizedBox(height: 8),
                      const StatusBadge(
                          label: 'Demo data', tone: BadgeTone.info),
                    ],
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
              IconButton(
                tooltip: saved ? 'Remove from saved' : 'Save job',
                icon: Icon(
                  saved ? Icons.favorite : Icons.favorite_border,
                  color: saved ? AppColors.error : AppColors.secondaryText,
                ),
                onPressed: () =>
                    toggleSavedJob(context, ref, job.id, currentlySaved: saved),
              ),
            ],
          ),
        ),
      ),
    );
  }
}