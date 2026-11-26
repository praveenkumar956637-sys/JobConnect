import 'dart:convert';
import 'dart:math';

class InterviewQuestion {
  const InterviewQuestion({
    required this.id,
    required this.category,
    required this.question,
    required this.options,
    required this.answerIndex,
    required this.explanation,
  });

  final String id;
  final String category;
  final String question;
  final List<String> options;
  final int answerIndex;
  final String explanation;

  String get correctAnswer => options[answerIndex];
}

String _text(Object? value) => value is String ? value.trim() : '';

/// Reads the question JSON. Broken entries (missing text, fewer than two
/// options, an answer index out of range, a repeated id) are skipped.
/// Throws [FormatException] when the file has the wrong overall shape.
List<InterviewQuestion> parseInterviewQuestions(String source) {
  final decoded = jsonDecode(source);
  if (decoded is! Map || decoded['questions'] is! List) {
    throw const FormatException('Question file has no "questions" list.');
  }

  final seen = <String>{};
  final result = <InterviewQuestion>[];

  for (final raw in decoded['questions'] as List) {
    if (raw is! Map) continue;
    final id = _text(raw['id']);
    final category = _text(raw['category']);
    final question = _text(raw['question']);
    final rawOptions = raw['options'];
    final answerIndex = raw['answerIndex'];
    if (id.isEmpty || category.isEmpty || question.isEmpty) continue;
    if (rawOptions is! List || answerIndex is! int) continue;

    final options = [for (final option in rawOptions) _text(option)];
    if (options.length < 2 || options.any((option) => option.isEmpty)) continue;
    if (answerIndex < 0 || answerIndex >= options.length) continue;
    if (!seen.add(id)) continue;

    result.add(
      InterviewQuestion(
        id: id,
        category: category,
        question: question,
        options: options,
        answerIndex: answerIndex,
        explanation: _text(raw['explanation']),
      ),
    );
  }
  return result;
}

/// Category names in the order they first appear.
List<String> categoriesOf(List<InterviewQuestion> questions) {
  final seen = <String>{};
  return [
    for (final question in questions)
      if (seen.add(question.category)) question.category,
  ];
}

/// A random selection of up to [count] questions.
List<InterviewQuestion> pickQuestions(
  List<InterviewQuestion> pool, {
  int count = 10,
  Random? random,
}) {
  final shuffled = [...pool]..shuffle(random);
  return shuffled.take(count).toList();
}

/// One round of practice: the questions and what was answered.
class QuizSession {
  QuizSession(this.questions)
      : _answers = List<int?>.filled(questions.length, null);

  final List<InterviewQuestion> questions;
  final List<int?> _answers;

  int get total => questions.length;
  int get answeredCount => _answers.where((answer) => answer != null).length;
  bool get isComplete => total > 0 && answeredCount == total;

  int? answerAt(int index) => _answers[index];

  /// Records an answer. A question can only be answered once.
  void answer(int index, int option) {
    if (index < 0 || index >= total) return;
    if (_answers[index] != null) return;
    if (option < 0 || option >= questions[index].options.length) return;
    _answers[index] = option;
  }

  bool isCorrect(int index) =>
      _answers[index] == questions[index].answerIndex;

  int get score {
    var correct = 0;
    for (var i = 0; i < total; i++) {
      if (isCorrect(i)) correct++;
    }
    return correct;
  }

  int get percent => total == 0 ? 0 : (score * 100 / total).round();

  /// Indexes of the questions that were answered wrongly.
  List<int> get wrongIndexes => [
        for (var i = 0; i < total; i++)
          if (_answers[i] != null && !isCorrect(i)) i,
      ];
}

/// Saved results for one category.
class QuizStats {
  const QuizStats({this.attempts = 0, this.best = 0, this.last = 0});

  final int attempts;
  final int best;
  final int last;

  bool get hasAttempts => attempts > 0;

  QuizStats afterRound(int percent) => QuizStats(
        attempts: attempts + 1,
        best: percent > best ? percent : best,
        last: percent,
      );

  String toJsonString() =>
      jsonEncode({'attempts': attempts, 'best': best, 'last': last});

  factory QuizStats.fromJsonString(String? source) {
    if (source == null) return const QuizStats();
    try {
      final decoded = jsonDecode(source);
      if (decoded is! Map) return const QuizStats();
      int number(Object? value) => value is int && value >= 0 ? value : 0;
      return QuizStats(
        attempts: number(decoded['attempts']),
        best: number(decoded['best']),
        last: number(decoded['last']),
      );
    } on FormatException {
      return const QuizStats();
    }
  }
}