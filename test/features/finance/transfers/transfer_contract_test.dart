import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/localization/keys/erp_error_keys.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/finance/transfers/data/transfer_mapping.dart';
import 'package:accounting_software/app/features/finance/transfers/data/transfer_repository_impl.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/money_transfer.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/transfer_draft.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/transfer_failure.dart';

class _Api extends Mock implements IApiClient {}

const source = TransferAccount(
  id: 1, name: 'Source', currencyId: 1, currencyCode: 'USD',
  decimalPlaces: 4, active: true, branchId: 1, glAccountId: 5,
);
const destination = TransferAccount(
  id: 2, name: 'Destination', currencyId: 2, currencyCode: 'EUR',
  decimalPlaces: 4, active: true, branchId: 1, glAccountId: 6,
);
const same = TransferAccount(
  id: 3, name: 'Same currency', currencyId: 1, currencyCode: 'USD',
  decimalPlaces: 4, active: true, branchId: 1, glAccountId: 7,
);
TransferDraft draft(TransferAccount to, String sent, String received) => TransferDraft(
  fromAccount: source, toAccount: to,
  sent: Money.parse(sent, 1), received: Money.parse(received, to.currencyId),
  date: DateTime.utc(2026, 12, 28),
);
MoneyTransfer transfer(TransferStatus status, {int id = 9, int? original}) => MoneyTransfer(
  id: id, reversalOfId: original, from: TransferLeg(1, Decimal.one, source),
  to: TransferLeg(2, Decimal.one, destination), date: DateTime.utc(2026, 12, 28),
  status: status, updatedAt: '2026-12-28T12:00:00Z',
);

void main() {
  const reverseRpc = AppEndpoint('/rest/v1/rpc/reverse_money_transfer');

  for (final found in [true, false]) {
    for (final offline in [true, false]) {
      test('reverse lost response offline=$offline found=$found', () async {
        final api = _Api();
        var reads = 0;
        when(() => api.get<List<MoneyTransfer>>(
          TransferRepositoryImpl.endpoint,
          queryParameters: any(named: 'queryParameters'),
          fromJsonList: any(named: 'fromJsonList'),
        )).thenAnswer((call) async {
          final query = call.namedArguments[#queryParameters] as Map;
          if (++reads == 1) {
            expect(query['id'], 'eq.9');
            return ApiSuccess([transfer(TransferStatus.posted)]);
          }
          expect(query['reversal_of_id'], 'eq.9');
          return ApiSuccess([
            if (found) transfer(TransferStatus.posted, id: 10, original: 9),
          ]);
        });
        when(() => api.post<int>(
          reverseRpc,
          data: any(named: 'data'),
          fromJson: any(named: 'fromJson'),
        )).thenAnswer((call) async {
          expect(reads, 1);
          expect(call.namedArguments[#data], {
            'p_transfer_id': 9,
            'p_reason': 'duplicate',
          });
          return ApiFailure(
            offline ? ApiException.noInternet() : ApiException.timeout(),
          );
        });
        final result = await TransferRepositoryImpl(api).reverse(
          9,
          ' duplicate ',
          canContinue: () => true,
        );
        expect(reads, 2);
        expect(
          result.fold<Object>((f) => f, (id) => id),
          found ? 10 : const TransferWritePending(9),
        );
        verify(() => api.post<int>(
          reverseRpc,
          data: any(named: 'data'),
          fromJson: any(named: 'fromJson'),
        )).called(1);
      });
    }
  }

  test('reverse stops if scope changes during the authoritative read', () async {
    final api = _Api();
    var allowed = true;
    when(() => api.get<List<MoneyTransfer>>(
      TransferRepositoryImpl.endpoint,
      queryParameters: any(named: 'queryParameters'),
      fromJsonList: any(named: 'fromJsonList'),
    )).thenAnswer((_) async {
      allowed = false;
      return ApiSuccess([transfer(TransferStatus.posted)]);
    });
    final result = await TransferRepositoryImpl(api).reverse(
      9,
      'duplicate',
      canContinue: () => allowed,
    );
    expect(result.isLeft(), isTrue);
    verifyNever(() => api.post<int>(
      reverseRpc,
      data: any(named: 'data'),
      fromJson: any(named: 'fromJson'),
    ));
  });

  test('reverse maps ERP failures without treating them as lost replies', () async {
    final api = _Api();
    when(() => api.get<List<MoneyTransfer>>(
      TransferRepositoryImpl.endpoint,
      queryParameters: any(named: 'queryParameters'),
      fromJsonList: any(named: 'fromJsonList'),
    )).thenAnswer((_) async => ApiSuccess([transfer(TransferStatus.posted)]));
    for (final code in ['ERP02', 'ERP08', 'ERP13', 'ERP16', 'ERP22']) {
      when(() => api.post<int>(
        reverseRpc,
        data: any(named: 'data'),
        fromJson: any(named: 'fromJson'),
      )).thenAnswer((_) async => ApiFailure(ApiException.erp(errorCode: code)));
      final result = await TransferRepositoryImpl(api).reverse(
        9,
        'duplicate',
        canContinue: () => true,
      );
      expect(result.fold((f) => f.messageKey, (_) => null), ErpErrorKeys.fromCode(code));
    }
  });

  test('same currency one exact amount, different currency two amounts; no manual rate', () {
    expect(draft(same, '4.0001', '4.0001').isValid, isTrue);
    expect(draft(same, '4.0001', '4.0002').isValid, isFalse);
    expect(draft(source, '4', '4').isValid, isFalse);
    final cross = draft(destination, '3', '2');
    expect(cross.isValid, isTrue);
    expect(cross.ratePreview, Decimal.parse('0.66666667'));
    expect(draft(same, '4', '4').ratePreview, isNull);
    final body = TransferMapping.draftBody(cross, create: true);
    expect(body['status'], 'DRAFT');
    expect(body['from_amount'], '3');
    expect(body['to_amount'], '2');
    expect(body['exchange_rate'], isNull);
    expect(body, isNot(contains('reason_id')));
    expect(TransferMapping.draftBody(cross, create: false), isNot(contains('status')));
  });

  test('list search, filtering, stable ordering and hidden independent account', () {
    final params = TransferMapping.listParameters(const TransferQuery(
      search: '9', status: TransferStatus.posted, fromAccount: 1,
      toAccount: 2, sort: TransferSort.sent,
    ));
    expect(params['order'], 'from_amount.desc,id.asc');
    expect(params['or'], '(notes.ilike."*9*",id.eq.9)');
    expect(params['status'], 'eq.POSTED');
    expect(params['from_account_id'], 'eq.1');
    expect(params['to_account_id'], 'eq.2');
    final decoded = TransferMapping.decode({
      'id': 9, 'from_account_id': 1, 'to_account_id': 2,
      'from_amount': '12', 'to_amount': '5', 'transfer_date': '2026-12-28T12:00:00Z',
      'status': 'POSTED', 'updated_at': '2026-12-28T12:00:00Z',
      'source': null, 'destination': {
        'id': 2, 'name': 'Destination', 'currency_id': 2, 'is_active': true,
        'branch_id': 1, 'gl_account_id': 6,
        'currency': {'code': 'EUR', 'decimal_places': 4},
      },
    });
    expect(decoded.from.account, isNull);
    expect(decoded.from.money, isNull);
    expect(decoded.from.amount, Decimal.fromInt(12));
    expect(decoded.to.money, Money.parse('5', 2));
  });

  test('lost posting response re-reads known ID once; never posts twice', () async {
    final api = _Api();
    var reads = 0;
    when(() => api.get<List<MoneyTransfer>>(
      TransferRepositoryImpl.endpoint,
      queryParameters: any(named: 'queryParameters'),
      fromJsonList: any(named: 'fromJsonList'),
    )).thenAnswer((_) async => ApiSuccess([
      transfer(++reads == 1 ? TransferStatus.draft : TransferStatus.posted),
    ]));
    when(() => api.post<TransferPostReceipt>(
      const AppEndpoint('/rest/v1/rpc/post_money_transfer'),
      data: any(named: 'data'),
      fromJson: any(named: 'fromJson'),
    )).thenAnswer((_) async => ApiFailure(ApiException.timeout()));
    final result = await TransferRepositoryImpl(api).post(9, canContinue: () => true);
    final receipt = result.fold((failure) => throw failure, (value) => value);
    expect(receipt.reconciled, isTrue);
    expect(receipt.fxDifferenceBase, isNull);
    expect(reads, 2);
    verify(() => api.post<TransferPostReceipt>(
      const AppEndpoint('/rest/v1/rpc/post_money_transfer'),
      data: any(named: 'data'), fromJson: any(named: 'fromJson'),
    )).called(1);
  });

  test('scope loss during authoritative read stops the transfer RPC', () async {
    final api = _Api();
    var authorized = true;
    when(() => api.get<List<MoneyTransfer>>(
      TransferRepositoryImpl.endpoint,
      queryParameters: any(named: 'queryParameters'),
      fromJsonList: any(named: 'fromJsonList'),
    )).thenAnswer((_) async {
      authorized = false;
      return ApiSuccess([transfer(TransferStatus.draft)]);
    });
    final result = await TransferRepositoryImpl(api).post(9, canContinue: () => authorized);
    expect(result.isLeft(), isTrue);
    verifyNever(() => api.post<TransferPostReceipt>(
      const AppEndpoint('/rest/v1/rpc/post_money_transfer'),
      data: any(named: 'data'), fromJson: any(named: 'fromJson'),
    ));
  });

  test('unknown create response is pending, not retried or guessed', () async {
    final api = _Api();
    when(() => api.post<List<MoneyTransfer>>(
      TransferRepositoryImpl.endpoint,
      data: any(named: 'data'),
      options: any(named: 'options'),
      queryParameters: any(named: 'queryParameters'),
      fromJsonList: any(named: 'fromJsonList'),
    )).thenAnswer((_) async => ApiFailure(ApiException.timeout()));
    final result = await TransferRepositoryImpl(api).saveDraft(draft(destination, '3', '2'));
    expect(result.fold((f) => f, (_) => null), const TransferWritePending(null));
    verify(() => api.post<List<MoneyTransfer>>(
      TransferRepositoryImpl.endpoint,
      data: any(named: 'data'), options: any(named: 'options'),
      queryParameters: any(named: 'queryParameters'), fromJsonList: any(named: 'fromJsonList'),
    )).called(1);
  });

  test('posting ERP codes retain the central localized error keys', () async {
    for (final code in ['ERP02', 'ERP08', 'ERP13', 'ERP15', 'ERP16', 'ERP20', 'ERP22']) {
      final result = ApiFailure<TransferPostReceipt>(ApiException.erp(errorCode: code)).toEither();
      expect(result.fold((f) => f.messageKey, (_) => null), ErpErrorKeys.fromCode(code));
    }
  });
}
