import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:jobconnect/models/interview.dart';
import 'package:jobconnect/repositories/interview_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

String _json(List<Map<String, Object?>> questions) =>
    jsonEncode({'questions': questions});

Map<String, Object?> _q(
  String id, {
  String category = 'A',
  String question = 'Q?',
  List<Object?> options = const ['x', 'y', 'z'],
  Object? answerIndex = 1,
}) =>
    {
      'id': id,
      'category': category,
      'question': question,
      'options': options,
      'answerIndex': answerIndex,
      'explanation': 'because',
    };

List<InterviewQuestion> _pool(int n) =>
    parseInterviewQuestions(_json([for (var i = 0; i < n; i++) _q('q$i')]));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('parseInterviewQuestions', () {
    test('reads a valid question', () {
      final list = parseInterviewQuestions(_json([_q('a')]));
      expect(list.single.correctAnswer, 'y');
      expect(list.single.explanation, 'because');
    });

    test('skips broken entries', () {
      final list = parseInterviewQuestions(_json([
        _q('ok'),
        _q('ok'), // repeated id
        _q('', category: 'A'),
        _q('no-q', question: '  '),
        _q('one-option', options: ['only']),
        _q('empty-option', options: ['a', '']),
        _q('bad-index', answerIndex: 5),
        _q('neg-index', answerIndex: -1),
        _q('text-index', answerIndex: '1'),
      ]));
      expect(list.map((q) => q.id), ['ok']);
    });

    test('throws on the wrong overall shape', () {
      expect(() => parseInterviewQuestions('{"x": []}'), throwsFormatException);
      expect(() => parseInterviewQuestions('nope'), throwsFormatException);
    });

    test('categoriesOf keeps first-appearance order', () {
      final list = parseInterviewQuestions(_json([
        _q('1', category: 'B'),
        _q('2', category: 'A'),
        _q('3', category: 'B'),
      ]));
      expect(categoriesOf(list), ['B', 'A']);
    });
  });

  group('pickQuestions', () {
    test('returns at most count unique questions', () {
      final picked = pickQuestions(_pool(30), count: 10, random: Random(1));
      expect(picked.length, 10);
      expect(picked.map((q) => q.id).toSet().length, 10);
    });
    test('returns everything when the pool is small', () {
      expect(pickQuestions(_pool(4), count: 10).length, 4);
    });
  });

  group('QuizSession', () {
    test('scores correct, wrong and unanswered', () {
      final session = QuizSession(_pool(4)); // right answer is index 1
      session.answer(0, 1);
      session.answer(1, 0);
      session.answer(2, 1);
      expect(session.answeredCount, 3);
      expect(session.isComplete, false);
      session.answer(3, 2);
      expect(session.isComplete, true);
      expect(session.score, 2);
      expect(session.percent, 50);
      expect(session.wrongIndexes, [1, 3]);
    });

    test('an answer cannot be changed once given', () {
      final session = QuizSession(_pool(1));
      session.answer(0, 0);
      session.answer(0, 1);
      expect(session.answerAt(0), 0);
      expect(session.score, 0);
    });

    test('ignores invalid indexes and an empty session scores zero', () {
      final session = QuizSession(_pool(1));
      session.answer(5, 0);
      session.answer(0, 9);
      expect(session.answeredCount, 0);
      expect(QuizSession(const []).percent, 0);
      expect(QuizSession(const []).isComplete, false);
    });
  });

  group('QuizStats', () {
    test('afterRound tracks attempts, best and last', () {
      final stats = const QuizStats().afterRound(60).afterRound(90).afterRound(30);
      expect(stats.attempts, 3);
      expect(stats.best, 90);
      expect(stats.last, 30);
    });

    test('json round trip and bad input', () {
      final stats = const QuizStats().afterRound(70);
      final copy = QuizStats.fromJsonString(stats.toJsonString());
      expect(copy.attempts, 1);
      expect(copy.best, 70);
      expect(QuizStats.fromJsonString(null).attempts, 0);
      expect(QuizStats.fromJsonString('garbage').attempts, 0);
      expect(QuizStats.fromJsonString('[1,2]').attempts, 0);
      expect(QuizStats.fromJsonString('{"attempts":-4,"best":"x"}').attempts, 0);
    });
  });

  group('the real interview_questions.json', () {
    final source = File('assets/data/interview_questions.json').readAsStringSync();
    final parsed = parseInterviewQuestions(source);

    test('no question is silently dropped', () {
      final raw = (jsonDecode(source) as Map)['questions'] as List;
      expect(parsed.length, raw.length);
    });

    test('has the seven categories with at least six questions each', () {
      expect(categoriesOf(parsed), [
        'Flutter',
        'Web Development',
        'Python',
        'Java',
        'UI/UX Design',
        'Data Analysis',
        'HR and General',
      ]);
      for (final category in categoriesOf(parsed)) {
        expect(parsed.where((q) => q.category == category).length,
            greaterThanOrEqualTo(6));
      }
    });

    test('every question has an explanation and distinct options', () {
      for (final q in parsed) {
        expect(q.explanation, isNotEmpty, reason: q.id);
        expect(q.options.toSet().length, q.options.length, reason: q.id);
      }
    });
  });

  group('InterviewStatsRepository', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('starts empty, saves, and keeps accounts and categories apart', () async {
      final repository = InterviewStatsRepository();
      expect((await repository.load('u1', 'Java')).attempts, 0);
      await repository.save('u1', 'Java', const QuizStats().afterRound(80));
      await repository.save('u2', 'Java', const QuizStats().afterRound(10));
      await repository.save('u1', 'Python', const QuizStats().afterRound(50));
      expect((await repository.load('u1', 'Java')).best, 80);
      expect((await repository.load('u2', 'Java')).best, 10);
      expect((await repository.load('u1', 'Python')).best, 50);
    });
  });
}