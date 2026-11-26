import '../../models/job.dart';
import 'skill_match.dart';

class JobRecommendation {
  const JobRecommendation({required this.job, required this.match});

  final Job job;
  final SkillMatch match;
}

/// Jobs that share at least one required skill with the user, best match
/// first. Jobs with the same score keep their original (newest first) order.
/// Returns nothing when the user has no skills.
List<JobRecommendation> recommendJobs({
  required List<Job> jobs,
  required List<String> userSkills,
  int limit = 5,
}) {
  if (userSkills.isEmpty) return const <JobRecommendation>[];

  final scored = <(int, JobRecommendation)>[];
  for (var i = 0; i < jobs.length; i++) {
    final match = matchSkills(
      userSkills: userSkills,
      requiredSkills: jobs[i].requiredSkills,
    );
    if (match.matched.isEmpty) continue;
    scored.add((i, JobRecommendation(job: jobs[i], match: match)));
  }

  scored.sort((a, b) {
    final byScore = (b.$2.match.percent ?? 0).compareTo(a.$2.match.percent ?? 0);
    return byScore != 0 ? byScore : a.$1.compareTo(b.$1);
  });

  return [for (final entry in scored.take(limit)) entry.$2];
}