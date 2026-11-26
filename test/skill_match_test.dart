import 'package:flutter_test/flutter_test.dart';
import 'package:jobconnect/features/career/skill_match.dart';

void main() {
  group('normalizeSkillName', () {
    test('ignores case and extra spaces', () {
      expect(normalizeSkillName('  Machine   Learning '), 'machine learning');
    });
    test('applies exact aliases only', () {
      expect(normalizeSkillName('JS'), 'javascript');
      expect(normalizeSkillName('React.js'), 'react');
      expect(normalizeSkillName('Java'), 'java');
    });
  });

  group('matchSkills', () {
    test('Java does not match JavaScript', () {
      final match = matchSkills(
        userSkills: ['Java'],
        requiredSkills: ['JavaScript'],
      );
      expect(match.matched, isEmpty);
      expect(match.missing, ['JavaScript']);
      expect(match.percent, 0);
    });

    test('matches ignoring case and aliases', () {
      final match = matchSkills(
        userSkills: ['flutter', 'js'],
        requiredSkills: ['Flutter', 'JavaScript', 'SQL'],
      );
      expect(match.matched, ['Flutter', 'JavaScript']);
      expect(match.missing, ['SQL']);
      expect(match.percent, 67);
    });

    test('duplicates in the required list count once', () {
      final match = matchSkills(
        userSkills: ['Dart'],
        requiredSkills: ['Dart', 'dart', 'Flutter'],
      );
      expect(match.matched.length + match.missing.length, 2);
      expect(match.percent, 50);
    });

    test('no required skills gives no score', () {
      final match = matchSkills(userSkills: ['Dart'], requiredSkills: []);
      expect(match.hasScore, false);
      expect(match.percent, isNull);
      expect(match.level, isNull);
    });

    test('no user skills gives zero and everything missing', () {
      final match =
          matchSkills(userSkills: [], requiredSkills: ['Dart', 'SQL']);
      expect(match.percent, 0);
      expect(match.missing, ['Dart', 'SQL']);
      expect(match.level, MatchLevel.low);
    });

    test('level boundaries', () {
      MatchLevel? levelFor(int have, int total) => matchSkills(
            userSkills: [for (var i = 0; i < have; i++) 's$i'],
            requiredSkills: [for (var i = 0; i < total; i++) 's$i'],
          ).level;
      expect(levelFor(3, 4), MatchLevel.strong); // 75
      expect(levelFor(2, 3), MatchLevel.partial); // 67
      expect(levelFor(2, 5), MatchLevel.partial); // 40
      expect(levelFor(1, 3), MatchLevel.low); // 33
      expect(levelFor(4, 4), MatchLevel.strong); // 100
    });
  });

  group('validateNewSkill', () {
    test('rejects empty, too long, duplicate and too many', () {
      expect(validateNewSkill([], '   '), isNotNull);
      expect(validateNewSkill([], 'x' * (maxSkillLength + 1)), isNotNull);
      expect(validateNewSkill(['Dart'], 'dart'), isNotNull);
      expect(validateNewSkill(['JavaScript'], 'js'), isNotNull);
      expect(
        validateNewSkill([for (var i = 0; i < maxSkillCount; i++) 's$i'], 'new'),
        isNotNull,
      );
    });
    test('accepts a new skill and cleanSkill tidies it', () {
      expect(validateNewSkill(['Dart'], 'Flutter'), isNull);
      expect(cleanSkill('  Machine    Learning '), 'Machine Learning');
    });
  });
}