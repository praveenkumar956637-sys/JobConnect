import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/widgets/app_primary_button.dart';
import '../../../models/interview.dart';
import '../../../services/interview_providers.dart';
import '../../../services/user_providers.dart';

class QuizScreen extends ConsumerStatefulWidget {
  const QuizScreen({
    super.key,
    required this.category,
    required this.pool,
    this.recordStats = true,
  });

  final String category;
  final List<InterviewQuestion> pool;

  /// False for "practise wrong answers" rounds, so they do not change the
  /// saved scores.
  final bool recordStats;

  @override
  ConsumerState<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends ConsumerState<QuizScreen> {
  late QuizSession _session = _newSession();
  int _index = 0;
  int? _selected;
  bool _checked = false;
  bool _finished = false;

  QuizSession _newSession() => QuizSession(pickQuestions(widget.pool));

  void _restart() {
    setState(() {
      _session = _newSession();
      _index = 0;
      _selected = null;
      _checked = false;
      _finished = false;
    });
  }

  void _check() {
    final selected = _selected;
    if (selected == null) return;
    setState(() {
      _session.answer(_index, selected);
      _checked = true;
    });
  }

  Future<void> _next() async {
    if (_index + 1 < _session.total) {
      setState(() {
        _index++;
        _selected = null;
        _checked = false;
      });
      return;
    }
    setState(() => _finished = true);
    await _saveResult();
  }

  Future<void> _saveResult() async {
    if (!widget.recordStats) return;
    final uid = ref.read(uidProvider);
    if (uid == null) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final repository = ref.read(interviewStatsRepositoryProvider);
      final previous = await repository.load(uid, widget.category);
      await repository.save(
          uid, widget.category, previous.afterRound(_session.percent));
      ref.invalidate(interviewStatsProvider(widget.category));
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Could not save your score. ${friendlyError(error)}'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  void _practiseWrong() {
    final wrong = [
      for (final i in _session.wrongIndexes) _session.questions[i],
    ];
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => QuizScreen(
          category: widget.category,
          pool: wrong,
          recordStats: false,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.recordStats
            ? widget.category
            : '${widget.category}: wrong answers'),
      ),
      body: SafeArea(
        child: _finished ? _buildResults() : _buildQuestion(),
      ),
    );
  }

  Widget _buildQuestion() {
    final question = _session.questions[_index];
    final isLast = _index + 1 == _session.total;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Question ${_index + 1} of ${_session.total}',
                style: const TextStyle(
                    color: AppColors.secondaryText, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: _index / _session.total,
                  minHeight: 6,
                  backgroundColor: AppColors.border,
                  color: AppColors.royalBlue,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                question.question,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              for (var i = 0; i < question.options.length; i++) ...[
                _OptionTile(
                  text: question.options[i],
                  selected: _selected == i,
                  checked: _checked,
                  isCorrect: i == question.answerIndex,
                  onTap: _checked ? null : () => setState(() => _selected = i),
                ),
                const SizedBox(height: 10),
              ],
              if (_checked) ...[
                const SizedBox(height: 6),
                _Feedback(
                  correct: _session.isCorrect(_index),
                  explanation: question.explanation,
                ),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: _checked
              ? AppPrimaryButton(
                  label: isLast ? 'See results' : 'Next question',
                  onPressed: _next,
                )
              : AppPrimaryButton(
                  label: 'Check answer',
                  onPressed: _selected == null ? null : _check,
                ),
        ),
      ],
    );
  }

  Widget _buildResults() {
    final wrong = _session.wrongIndexes;
    final percent = _session.percent;
    final color = percent >= 75
        ? AppColors.success
        : percent >= 40
            ? AppColors.royalBlue
            : AppColors.error;
    final message = percent >= 75
        ? 'Great work!'
        : percent >= 40
            ? 'Good effort. Review the answers below and try again.'
            : 'Keep practising. Review the answers below and try again.';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Center(
          child: Text(
            '$percent%',
            style: TextStyle(
                color: color, fontSize: 48, fontWeight: FontWeight.w800),
          ),
        ),
        Center(
          child: Text(
            '${_session.score} of ${_session.total} correct',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: 4),
        Center(
          child: Text(message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.secondaryText)),
        ),
        const SizedBox(height: 20),
        if (wrong.isNotEmpty) ...[
          const Text('Review your mistakes',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          for (final i in wrong) ...[
            _ReviewCard(
              question: _session.questions[i],
              yourAnswer: _session.questions[i].options[_session.answerAt(i)!],
            ),
            const SizedBox(height: 10),
          ],
        ] else
          const Text(
            'You answered every question correctly.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.success),
          ),
        const SizedBox(height: 12),
        AppPrimaryButton(label: 'Try again', onPressed: _restart),
        if (wrong.isNotEmpty) ...[
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: _practiseWrong,
            child: const Text('Practise wrong answers'),
          ),
        ],
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Done'),
        ),
      ],
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.text,
    required this.selected,
    required this.checked,
    required this.isCorrect,
    required this.onTap,
  });

  final String text;
  final bool selected;
  final bool checked;
  final bool isCorrect;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    Color border = AppColors.border;
    Color fill = AppColors.white;
    IconData icon = selected ? Icons.radio_button_checked : Icons.radio_button_off;
    Color iconColor = selected ? AppColors.royalBlue : AppColors.secondaryText;

    if (selected && !checked) {
      border = AppColors.royalBlue;
      fill = AppColors.royalBlueTint;
    }
    if (checked && isCorrect) {
      border = AppColors.success;
      fill = AppColors.success.withValues(alpha: 0.08);
      icon = Icons.check_circle;
      iconColor = AppColors.success;
    } else if (checked && selected) {
      border = AppColors.error;
      fill = AppColors.error.withValues(alpha: 0.08);
      icon = Icons.cancel;
      iconColor = AppColors.error;
    }

    return Material(
      color: fill,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        side: BorderSide(color: border, width: selected || (checked && isCorrect) ? 2 : 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(icon, color: iconColor),
              const SizedBox(width: 12),
              Expanded(child: Text(text)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Feedback extends StatelessWidget {
  const _Feedback({required this.correct, required this.explanation});

  final bool correct;
  final String explanation;

  @override
  Widget build(BuildContext context) {
    final color = correct ? AppColors.success : AppColors.error;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            correct ? 'Correct!' : 'Not quite.',
            style: TextStyle(color: color, fontWeight: FontWeight.w800),
          ),
          if (explanation.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(explanation),
          ],
        ],
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.question, required this.yourAnswer});

  final InterviewQuestion question;
  final String yourAnswer;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(question.question,
              style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text('Your answer: $yourAnswer',
              style: const TextStyle(color: AppColors.error)),
          const SizedBox(height: 2),
          Text('Correct answer: ${question.correctAnswer}',
              style: const TextStyle(color: AppColors.success)),
          if (question.explanation.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(question.explanation,
                style: const TextStyle(
                    color: AppColors.secondaryText, fontSize: 13)),
          ],
        ],
      ),
    );
  }
}