import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/features/parties/owners/data/owner_payment_repository_impl.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_movement.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_payment.dart';
import 'package:accounting_software/app/features/finance/payments/data/models/payment_voucher_model.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher_draft.dart';

const account = OwnerBankAccount(3, 'Bank', 1, 'USD', 2, 1, 42);
OwnerPaymentDraft sample(OwnerMovementKind kind, {String amount = '2.25', int branch = 1,
  OwnerMovementKind? reasonKind}) => OwnerPaymentDraft(ownerId: 7, partyId: 9, branchId: branch,
    kind: kind, date: DateTime.utc(2026, 12, 28), reason: OwnerPaymentReason(8, 'Reason', reasonKind ?? kind, 42),
    account: account, amount: Money(Decimal.parse(amount), 1), method: OwnerPaymentMethod.bankTransfer);

void main() {
  test('owner operation uses DRAFT header then directional line with no allocations', () {
    for (final kind in OwnerMovementKind.values) {
      final draft = sample(kind);
      expect(draft.isValid, isTrue);
      final header = OwnerPaymentRepositoryImpl.header(draft);
      final line = OwnerPaymentRepositoryImpl.line(15, draft);
      expect(header['status'], 'DRAFT');
      expect(header['payment_context'], 'REGULAR_PAYMENT');
      expect(header['payment_type'], kind.code);
      expect(line['direction'], kind == OwnerMovementKind.withdrawal ? 'OUT' : 'IN');
      expect(line['amount'], '2.25');
      expect(line['currency_id'], 1);
      expect(line['payment_method'], 'BANK_TRANSFER');
      expect(header, isNot(contains('allocations')));
      expect(line, isNot(contains('allocations')));
    }
  });
  test('owner draft rejects wrong reason, wrong branch and invalid scale', () {
    expect(sample(OwnerMovementKind.withdrawal, reasonKind: OwnerMovementKind.contribution).isValid, isFalse);
    expect(sample(OwnerMovementKind.contribution, amount: '2.251').isValid, isFalse);
    expect(sample(OwnerMovementKind.contribution, amount: '0').isValid, isFalse);
    expect(sample(OwnerMovementKind.contribution, branch: 2).isValid, isFalse);
  });
  test('voucher reader understands both owner types without enabling generic editor', () {
    for (final kind in OwnerMovementKind.values) {
      final voucher = PaymentVoucherModel.fromJson({
        'id': 8, 'branch_id': 1, 'party_id': 9, 'status': 'POSTED',
        'payment_type': kind.code, 'payment_date': '2026-12-28T00:00:00Z',
      }).voucher;
      expect(voucher.type.isOwner, isTrue);
      expect(voucher.type.genericEditable, isFalse);
      final draft = PaymentVoucherDraft(type: voucher.type, context: PaymentVoucherContext.regularPayment,
        branchId: 1, partyId: 9, paymentDate: DateTime.utc(2026), lines: [], allocations: []);
      expect(draft.validate, throwsArgumentError);
    }
  });
}
