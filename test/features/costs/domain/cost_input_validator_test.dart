import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/costs/domain/cost_input_validator.dart';

void main() {
  group('CostInputValidator.validateCost', () {
    test('rejects empty input', () {
      expect(CostInputValidator.validateCost(' '), 'required');
    });
    test('rejects negative values', () {
      expect(CostInputValidator.validateCost('-1'), 'invalid_cost');
    });
    test('rejects more than four decimal places', () {
      expect(CostInputValidator.validateCost('1.23456'), 'invalid_cost');
    });
    test('accepts zero and up to four decimal places', () {
      expect(CostInputValidator.validateCost('0'), isNull);
      expect(CostInputValidator.validateCost('12.3400'), isNull);
    });
  });

  group('CostInputValidator.validateReason', () {
    test('requires a non-empty reason', () {
      expect(CostInputValidator.validateReason('  '), 'required');
    });
    test('rejects reasons longer than 500 characters', () {
      expect(CostInputValidator.validateReason('x' * 501), 'reason_too_long');
    });
    test('accepts a 500 character reason', () {
      expect(CostInputValidator.validateReason('x' * 500), isNull);
    });
  });
}
