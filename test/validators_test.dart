import 'package:flutter_test/flutter_test.dart';
import 'package:popmates/core/validators.dart';

void main() {
  group('Validators.validateUsername', () {
    // Valid cases
    test('valid: exactly 3 chars', () {
      expect(Validators.validateUsername('abc'), isNull);
    });
    test('valid: exactly 15 chars', () {
      expect(Validators.validateUsername('abcdefghij12345'), isNull);
    });
    test('valid: mixed lower+digit', () {
      expect(Validators.validateUsername('pop123'), isNull);
    });
    test('valid: uppercase input auto-lowercased before check', () {
      // normaliseUsername converts to lowercase; then regex passes
      final normalised = Validators.normaliseUsername('POPMATES');
      expect(normalised, 'popmates');
      expect(Validators.validateUsername('POPMATES'), isNull);
    });

    // Invalid cases
    test('invalid: empty string', () {
      expect(Validators.validateUsername(''), isNotNull);
    });
    test('invalid: null', () {
      expect(Validators.validateUsername(null), isNotNull);
    });
    test('invalid: 2 chars (too short)', () {
      expect(Validators.validateUsername('ab'), isNotNull);
    });
    test('invalid: 16 chars (too long)', () {
      expect(Validators.validateUsername('abcdefghij123456'), isNotNull);
    });
    test('invalid: contains underscore', () {
      expect(Validators.validateUsername('pop_mates'), isNotNull);
    });
    test('invalid: contains space', () {
      expect(Validators.validateUsername('pop mates'), isNotNull);
    });
    test('invalid: contains symbol', () {
      expect(Validators.validateUsername('pop@mates'), isNotNull);
    });
    test('invalid: contains hyphen', () {
      expect(Validators.validateUsername('pop-mates'), isNotNull);
    });
  });

  group('Validators.normaliseUsername', () {
    test('converts uppercase to lowercase', () {
      expect(Validators.normaliseUsername('PopMates'), 'popmates');
    });
    test('trims leading/trailing spaces', () {
      expect(Validators.normaliseUsername(' abc '), 'abc');
    });
  });

  group('Validators.validatePassword', () {
    test('valid: exactly 6 chars', () {
      expect(Validators.validatePassword('abc123'), isNull);
    });
    test('valid: longer password', () {
      expect(Validators.validatePassword('super\$ecurePass!'), isNull);
    });
    test('invalid: 5 chars', () {
      expect(Validators.validatePassword('12345'), isNotNull);
    });
    test('invalid: empty', () {
      expect(Validators.validatePassword(''), isNotNull);
    });
    test('invalid: null', () {
      expect(Validators.validatePassword(null), isNotNull);
    });
  });

  group('Validators.validateEmail', () {
    test('valid: basic email', () {
      expect(Validators.validateEmail('user@example.com'), isNull);
    });
    test('valid: email with dots and plus', () {
      expect(Validators.validateEmail('user.name+tag@domain.co.id'), isNull);
    });
    test('invalid: missing @', () {
      expect(Validators.validateEmail('userexample.com'), isNotNull);
    });
    test('invalid: missing domain', () {
      expect(Validators.validateEmail('user@'), isNotNull);
    });
    test('invalid: empty', () {
      expect(Validators.validateEmail(''), isNotNull);
    });
    test('invalid: null', () {
      expect(Validators.validateEmail(null), isNotNull);
    });
    test('invalid: no TLD', () {
      expect(Validators.validateEmail('user@domain'), isNotNull);
    });
  });
}
