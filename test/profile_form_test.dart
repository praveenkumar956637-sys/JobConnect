import 'package:flutter_test/flutter_test.dart';
import 'package:jobconnect/features/user/profile/profile_form_logic.dart';

void main() {
  group('validateFullName', () {
    test('rejects empty, blank and one-letter names', () {
      expect(validateFullName(null), isNotNull);
      expect(validateFullName('   '), isNotNull);
      expect(validateFullName('A'), isNotNull);
    });
    test('accepts normal names and rejects very long ones', () {
      expect(validateFullName('Praveen Kumar M'), isNull);
      expect(validateFullName('x' * 81), isNotNull);
    });
  });

  group('validatePhone', () {
    test('is optional', () {
      expect(validatePhone(''), isNull);
      expect(validatePhone(null), isNull);
    });
    test('accepts digits, spaces, dashes and a leading plus', () {
      expect(validatePhone('9876543210'), isNull);
      expect(validatePhone('+91 98765-43210'), isNull);
    });
    test('rejects letters and too-short numbers', () {
      expect(validatePhone('abc12345'), isNotNull);
      expect(validatePhone('123'), isNotNull);
    });
  });

  group('validateOptionalLink', () {
    test('empty is fine', () {
      expect(validateOptionalLink(''), isNull);
    });
    test('needs a full http or https address', () {
      expect(validateOptionalLink('https://example.com/cv.pdf'), isNull);
      expect(validateOptionalLink('http://example.com/a.png'), isNull);
      expect(validateOptionalLink('example.com/cv.pdf'), isNotNull);
      expect(validateOptionalLink('ftp://example.com/cv.pdf'), isNotNull);
      expect(validateOptionalLink('https://'), isNotNull);
      expect(validateOptionalLink('https://a.com/${'x' * 1000}'), isNotNull);
    });
  });

  group('validateRequired and validateMaxLength', () {
    test('required', () {
      expect(validateRequired('', 'your degree', 10), 'Enter your degree');
      expect(validateRequired('BSc', 'your degree', 10), isNull);
      expect(validateRequired('x' * 11, 'your degree', 10), isNotNull);
    });
    test('max length', () {
      expect(validateMaxLength('abc', 5, 'Year'), isNull);
      expect(validateMaxLength('abcdef', 5, 'Year'), isNotNull);
      expect(validateMaxLength(null, 5, 'Year'), isNull);
    });
  });

  group('addSkills', () {
    test('adds several comma-separated skills', () {
      expect(addSkills(['Flutter'], 'dart, FLUTTER , ,Firebase'),
          ['Flutter', 'dart', 'Firebase']);
    });
    test('ignores blank input and over-long skills', () {
      expect(addSkills(['A'], '   '), ['A']);
      expect(addSkills([], 'x' * 41), isEmpty);
    });
    test('stops at the limit', () {
      final full = [for (var i = 0; i < maxSkills; i++) 's$i'];
      expect(addSkills(full, 'extra'), full);
    });
  });

  test('mergeSkills combines without duplicates, ignoring case', () {
    expect(mergeSkills(['Flutter', 'Dart'], ['dart', 'SQL']),
        ['Flutter', 'Dart', 'SQL']);
    expect(mergeSkills([], []), isEmpty);
  });
}