import 'dart:math';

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
    test('invalid: trailing spaces', () {
      expect(Validators.validateUsername('pop123 '), isNotNull);
      expect(Validators.validateUsername('pop123   '), isNotNull);
    });
    test('invalid: leading spaces', () {
      expect(Validators.validateUsername(' pop123'), isNotNull);
    });
    test('invalid: spaces only', () {
      expect(Validators.validateUsername('   '), isNotNull);
    });
    test('invalid: contains symbol', () {
      expect(Validators.validateUsername('pop@mates'), isNotNull);
    });
    test('invalid: contains hyphen', () {
      expect(Validators.validateUsername('pop-mates'), isNotNull);
    });
  });

  group('Validators.normaliseUsername & sanitizeUsernameInput', () {
    test('converts uppercase to lowercase', () {
      expect(Validators.normaliseUsername('PopMates'), 'popmates');
    });
    test('trims leading/trailing spaces', () {
      expect(Validators.normaliseUsername(' abc '), 'abc');
    });
    test('sanitizeUsernameInput removes all whitespace and lowercases', () {
      expect(Validators.sanitizeUsernameInput(' Pop 123  '), 'pop123');
      expect(Validators.sanitizeUsernameInput('   '), '');
    });
  });

  group('suggestUsername (SRS v2.1 FR-39)', () {
    test('pads short local part with pop', () {
      expect(suggestUsername('a@gmail.com'), 'apop');
      expect(suggestUsername('ab@gmail.com'), 'abpop');
      expect(suggestUsername('..@gmail.com'), 'pop');
    });

    test('strips dots, plus, and symbols while keeping lowercase letters and digits', () {
      expect(suggestUsername('John.Doe+film99@gmail.com'), 'johndoefilm99');
    });

    test('truncates email local part longer than 15 chars', () {
      final res = suggestUsername('verylongusernameexample@gmail.com');
      expect(res, 'verylongusernam');
      expect(res.length, 15);
      expect(Validators.validateUsername(res), isNull);
    });
  });

  group('suggestUsernameWithSuffix', () {
    test('appends 2-3 digits and keeps total length <= 15 without hyphens', () {
      final r = Random(42);
      for (var i = 0; i < 20; i++) {
        final suggested = suggestUsernameWithSuffix('abcdefghijklmno', random: r);
        expect(suggested.length, lessThanOrEqualTo(15));
        expect(suggested.length, greaterThanOrEqualTo(3));
        expect(suggested.contains('-'), isFalse);
        expect(suggested.contains('_'), isFalse);
        expect(Validators.validateUsername(suggested), isNull);
      }
    });
  });
}
