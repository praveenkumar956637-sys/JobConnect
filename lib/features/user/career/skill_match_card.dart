import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../models/job.dart';
import '../../../services/skills_providers.dart';
import '../../career/skill_match.dart';
import 'my_skills_screen.dart';

Color _levelColor(MatchLevel? level) {
  switch (level) {
    case MatchLevel.strong:
      return AppColors.success;
    case MatchLevel.partial:
      return AppColors.royalBlue;
    case MatchLevel.low:
    case null:
      return AppColors.secondaryText;
  }
}

/// A small "78% skill match" chip for job cards. Shows nothing until the
/// user has added skills and the job lists required skills.
class SkillMatchChip extends ConsumerWidget {
  const SkillMatchChip({super.key, required this.job});

  final Job job;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final skills = ref.watch(mySkillsProvider).value;
    if (skills == null || skills.isEmpty) return const SizedBox.shrink();
    final match =
        matchSkills(userSkills: skills, requiredSkills: job.requiredSkills);
    if (!match.hasScore) return const SizedBox.shrink();
    final color = _levelColor(match.level);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Icon(Icons.check_circle_outline, size: 16, color: color),
          const SizedBox(width: 4),
          Text(
            '${match.percent}% skill match',
            style: TextStyle(
                color: color, fontSize: 13, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

/// The full skill match and skill gap card for the job details page.
class SkillMatchCard extends ConsumerWidget {
  const SkillMatchCard({super.key, required this.job});

  final Job job;

  void _openSkills(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const MySkillsScreen()),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final skills = ref.watch(mySkillsProvider).value;
    if (skills == null || job.requiredSkills.isEmpty) {
      return const SizedBox.shrink();
    }

    final decoration = BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(AppTheme.radius),
      border: Border.all(color: AppColors.border),
    );

    if (skills.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: decoration,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Skill match',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            const Text(
              'Add your skills to see how well you match this job and what to learn.',
              style: TextStyle(color: AppColors.secondaryText),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => _openSkills(context),
              child: const Text('Add my skills'),
            ),
          ],
        ),
      );
    }

    final match =
        matchSkills(userSkills: skills, requiredSkills: job.requiredSkills);
    final color = _levelColor(match.level);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: decoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '${match.percent}%',
                style: TextStyle(
                    color: color, fontSize: 28, fontWeight: FontWeight.w800),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  match.level?.label ?? '',
                  style: TextStyle(
                      color: color, fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'You have ${match.matched.length} of ${match.matched.length + match.missing.length} required skills.',
            style: const TextStyle(color: AppColors.secondaryText),
          ),
          if (match.matched.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text('You have',
                style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final skill in match.matched)
                  Chip(
                    avatar: const Icon(Icons.check,
                        size: 16, color: AppColors.success),
                    label: Text(skill),
                    backgroundColor: AppColors.white,
                    side: const BorderSide(color: AppColors.success),
                  ),
              ],
            ),
          ],
          if (match.missing.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text('Skills to learn',
                style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final skill in match.missing)
                  Chip(
                    label: Text(skill),
                    backgroundColor: AppColors.white,
                    side: const BorderSide(color: AppColors.border),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => _openSkills(context),
            child: const Text('Edit my skills'),
          ),
        ],
      ),
    );
  }
}