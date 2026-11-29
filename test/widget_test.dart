// Minimal widget_test – replaced by proper widget tests in later phases.
import 'package:flutter_test/flutter_test.dart';
import 'package:popmates/core/validators.dart';

void main() {
  test('placeholder – validators importable', () {
    expect(Validators.validateUsername('pop1'), isNull);
  });
}
