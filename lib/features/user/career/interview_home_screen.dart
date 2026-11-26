import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../models/interview.dart';
import '../../../services/interview_providers.dart';
import 'quiz_screen.dart';

class InterviewHomeScreen extends ConsumerWidget {
  const InterviewHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final questions = ref.watch(interviewQuestionsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Interview practice')),

      body: SafeArea(
        child: questions.when(
          loading: () => const LoadingView(message: 'Loading questions...'),
          error: (error, stackTrace) => ErrorState(
            message: 'The practice questions could not be loaded.',
            onRetry: () => ref.invalidate(interviewQuestionsProvider),
          ),
          data: (all) {
            final categories = categoriesOf(all);
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text(
                  'Pick a topic. Each round has up to 10 questions. It works offline, and your scores are saved on this device.',
                  style: TextStyle(color: AppColors.secondaryText),
                ),
                const SizedBox(height: 16),
                for (final category in categories) ...[
                  _CategoryCard(
                    category: category,
                    pool: [
                      for (final q in all)
                        if (q.category == category) q,
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _CategoryCard extends ConsumerWidget {
  const _CategoryCard({required this.category, required this.pool});

  final String category;
  final List<InterviewQuestion> pool;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats =
        ref.watch(interviewStatsProvider(category)).value ?? const QuizStats();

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
        leading: const Icon(Icons.quiz_outlined, color: AppColors.royalBlue),
        title: Text(
          category,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          stats.hasAttempts
              ? '${pool.length} questions · Best ${stats.best}% · Last ${stats.last}% · ${stats.attempts} ${stats.attempts == 1 ? 'attempt' : 'attempts'}'
              : '${pool.length} questions · Not attempted yet',
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => QuizScreen(category: category, pool: pool),
          ),
        ),
      ),
    );
  }
}
