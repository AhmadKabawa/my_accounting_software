import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_models.dart';

void main() {
  group('FinanceMasterDraft', () {
    test('expense category accepts nullable code', () {
      const draft = FinanceMasterDraft(
        kind: FinanceMasterKind.expenseCategory,
        name: 'Office supplies',
      );
      expect(draft.valid, isTrue);
      expect(draft.json['code'], isNull);
    });

    test('payment reason accepts only documented applies_to and payment_type', () {
      const valid = FinanceMasterDraft(
        kind: FinanceMasterKind.paymentReason,
        name: 'Supplier settlement',
        code: 'SUPPLIER_SETTLEMENT',
        appliesTo: 'PAYMENT',
        paymentType: 'SUPPLIER_PAYMENT',
      );
      expect(valid.valid, isTrue);
      const invalidApplies = FinanceMasterDraft(
        kind: FinanceMasterKind.paymentReason,
        name: 'Unknown reason',
        code: 'UNKNOWN',
        appliesTo: 'PAYOUT',
      );
      expect(invalidApplies.valid, isFalse);
      const invalidType = FinanceMasterDraft(
        kind: FinanceMasterKind.paymentReason,
        name: 'Unknown reason',
        code: 'UNKNOWN',
        appliesTo: 'PAYMENT',
        paymentType: 'CASH',
      );
      expect(invalidType.valid, isFalse);
    });

    test('payment reason requires code and applies_to', () {
      const missingCode = FinanceMasterDraft(
        kind: FinanceMasterKind.paymentReason,
        name: 'Supplier settlement',
        appliesTo: 'PAYMENT',
      );
      expect(missingCode.valid, isFalse);
    });

    test('rejects overlong names', () {
      final category = FinanceMasterDraft(
        kind: FinanceMasterKind.expenseCategory,
        name: 'x' * 101,
      );
      expect(category.valid, isFalse);
    });
  });
}
