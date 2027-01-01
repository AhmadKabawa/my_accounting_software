import '../pending_writes_fixture.dart';
import 'package:decimal/decimal.dart';
import 'package:dartz/dartz.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_payment_repository.dart';
import '../finance/owners_transfers_fixtures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/features/parties/owners/data/owner_payment_repository_impl.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_movement.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_payment.dart';
import 'package:accounting_software/app/features/finance/payments/data/models/payment_voucher_model.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher_draft.dart';

class _Api extends Mock implements IApiClient {}

const _create = AppEndpoint('/rest/v1/rpc/save_owner_payment_draft');
const _draft = ApiSuccess<Map<String, dynamic>>({
  'payment_id': 15, 'status': 'DRAFT', 'payload_matches': true, 'draft_matches': true,
});
const _headers = AppEndpoint('/rest/v1/payments');
const _lines = AppEndpoint('/rest/v1/payment_lines');
const _post = AppEndpoint('/rest/v1/rpc/post_payment');

void _eligible(_Api api, OwnerPaymentDraft draft) {
  when(() => api.get<List<OwnerPaymentReason>>(
    const AppEndpoint('/rest/v1/payment_reasons'), queryParameters: any(named: 'queryParameters'),
    fromJsonList: any(named: 'fromJsonList'),
  )).thenAnswer((_) async => ApiSuccess([draft.reason]));
  when(() => api.get<List<OwnerBankAccount>>(
    const AppEndpoint('/rest/v1/financial_accounts'), queryParameters: any(named: 'queryParameters'),
    fromJsonList: any(named: 'fromJsonList'),
  )).thenAnswer((_) async => ApiSuccess([draft.account]));
}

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
  test('scope loss after atomic save blocks post, keeps pending ID', () async {
    final api = _Api();
    final draft = sample(OwnerMovementKind.withdrawal);
    _eligible(api, draft);
    var authorized = true;
    when(() => api.post<Map<String, dynamic>>(_create, data: any(named: 'data'),
      fromJson: any(named: 'fromJson'),
    )).thenAnswer((_) async {
      authorized = false;
      return _draft;
    });
    final result = await OwnerPaymentRepositoryImpl(api, FixtureOwners(), writes: MemoryWrites().open())
      .createAndPost(draft, canContinue: () => authorized);
    final failure = result.fold((failure) => failure, (_) => null);
    expect(failure, isA<OwnerPaymentPending>());
    expect((failure as OwnerPaymentPending).id, 15);
    verifyNever(() => api.post<Unit>(_lines, data: any(named: 'data'),
      options: any(named: 'options'), fromJson: any(named: 'fromJson')));
    verifyNever(() => api.post<Map<String, dynamic>>(_post, data: any(named: 'data'),
      fromJson: any(named: 'fromJson')));
  });

  test('unknown atomic save is pending and never retried', () async {
    final api = _Api();
    final draft = sample(OwnerMovementKind.contribution);
    _eligible(api, draft);
    when(() => api.post<Map<String, dynamic>>(_create, data: any(named: 'data'),
      fromJson: any(named: 'fromJson'),
    )).thenAnswer((_) async => ApiFailure(ApiException.timeout()));
    final result = await OwnerPaymentRepositoryImpl(api, FixtureOwners(), writes: MemoryWrites().open())
      .createAndPost(draft, canContinue: () => true);
    expect(result.fold((f) => f, (_) => null), isA<OwnerPaymentPending>());
    verify(() => api.post<Map<String, dynamic>>(_create, data: any(named: 'data'),
      fromJson: any(named: 'fromJson'))).called(1);
    verifyNever(() => api.post<Unit>(_lines, data: any(named: 'data'),
      options: any(named: 'options'), fromJson: any(named: 'fromJson')));
  });

  test('lost post response re-reads known state, no second post', () async {
    final api = _Api();
    final draft = sample(OwnerMovementKind.contribution);
    _eligible(api, draft);
    when(() => api.post<Map<String, dynamic>>(_create, data: any(named: 'data'),
      fromJson: any(named: 'fromJson'),
    )).thenAnswer((_) async => _draft);
    var reads = 0;
    when(() => api.get<String>(_headers, queryParameters: any(named: 'queryParameters'),
      fromJsonList: any(named: 'fromJsonList'),
    )).thenAnswer((_) async => ApiSuccess(++reads == 1 ? 'DRAFT' : 'POSTED'));
    when(() => api.post<Map<String, dynamic>>(_post, data: any(named: 'data'),
      fromJson: any(named: 'fromJson'),
    )).thenAnswer((_) async => ApiFailure(ApiException.timeout()));
    final result = await OwnerPaymentRepositoryImpl(api, FixtureOwners(), writes: MemoryWrites().open())
      .createAndPost(draft, canContinue: () => true);
    expect(result.fold((_) => null, (id) => id), 15);
    expect(reads, 2);
    verify(() => api.post<Map<String, dynamic>>(_post, data: any(named: 'data'),
      fromJson: any(named: 'fromJson'))).called(1);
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
