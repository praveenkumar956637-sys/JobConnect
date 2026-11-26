import 'package:flutter_test/flutter_test.dart';
import 'package:jobconnect/core/utils/skills.dart';

void main() {
  group('normalizeSkill', () {
    test('ignores case and extra spaces', () {
      expect(normalizeSkill('  REST   API '), 'rest api');
      expect(normalizeSkill('Flutter'), normalizeSkill('flutter'));
    });
    test('does not treat different skills as the same', () {
      expect(normalizeSkill('Java') == normalizeSkill('JavaScript'), false);
    });
  });

  group('parseSkills', () {
    test('splits on commas and new lines and trims', () {
      expect(parseSkills('Flutter, Dart\nFirebase ,  Git'),
          ['Flutter', 'Dart', 'Firebase', 'Git']);
    });
    test('removes empty items and case-insensitive duplicates', () {
      expect(parseSkills('Flutter,, flutter , FLUTTER, Dart'),
          ['Flutter', 'Dart']);
    });
    test('returns an empty list for empty input', () {
      expect(parseSkills(''), isEmpty);
      expect(parseSkills(' , ,\n'), isEmpty);
    });
  });
}