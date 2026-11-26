import 'package:flutter_test/flutter_test.dart';
import 'package:jobconnect/core/utils/validators.dart';

void main() {
  group('Validators.requiredText', () {
    test('rejects empty and too-long text', () {
      expect(Validators.requiredText('', 'a name'), isNotNull);
      expect(Validators.requiredText('   ', 'a name'), isNotNull);
      expect(Validators.requiredText('a' * 11, 'a name', max: 10), isNotNull);
    });
    test('accepts normal text', () {
      expect(Validators.requiredText('Acme', 'a name'), isNull);
    });
  });

  group('Validators.optionalUrl', () {
    test('allows empty', () {
      expect(Validators.optionalUrl(''), isNull);
      expect(Validators.optionalUrl(null), isNull);
    });
    test('accepts http and https links', () {
      expect(Validators.optionalUrl('https://example.com/logo.png'), isNull);
      expect(Validators.optionalUrl('http://example.com'), isNull);
    });
    test('rejects other values', () {
      expect(Validators.optionalUrl('example.com'), isNotNull);
      expect(Validators.optionalUrl('ftp://example.com'), isNotNull);
      expect(Validators.optionalUrl('javascript:alert(1)'), isNotNull);
      expect(Validators.optionalUrl('https://localhost'), isNotNull);
    });
    test('rejects links longer than the limit', () {
      expect(
        Validators.optionalUrl('https://example.com/${'a' * 400}'),
        isNotNull,
      );
    });
  });
}