import 'package:flutter_test/flutter_test.dart';
import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/erp_error_keys.dart';
import 'package:accounting_software/app/features/pos/domain/pos_checkout_recovery.dart';
import 'package:accounting_software/app/features/pos/domain/pos_models.dart';

void main() {
  group('POS backend contract models', () {
    test('shift summary keeps sales and tenders null before first count', () {
      final summary = PosShiftSummary.fromJson({
        'invoice_count': 4,
        'held_count': 2,
        'count_recorded': false,
        'sales': null,
        'tenders': null,
      });
      expect(summary.invoiceCount, 4);
      expect(summary.heldCount, 2);
      expect(summary.countRecorded, isFalse);
      expect(summary.sales, isNull);
      expect(summary.tenders, isNull);
    });

    test('shift summary parses counted totals as decimal text', () {
      final summary = PosShiftSummary.fromJson({
        'invoice_count': 4,
        'held_count': 0,
        'count_recorded': true,
        'sales': [{'currency_id': 3, 'amount': '125.40'}],
        'tenders': [{
          'currency_id': 3,
          'payment_method': 'CASH',
          'amount': '125.40',
        }],
      });
      expect(summary.sales!.single.amount, '125.40');
      expect(summary.tenders!.single.paymentMethod, 'CASH');
      expect(summary.tenders!.single.amount, '125.40');
    });

    test('held draft is parsed into a typed record', () {
      final held = PosHeldDraft.fromJson({
        'uuid': 'draft-1',
        'invoice_number': 'POS-1',
        'updated_at': '2026-12-26T12:00:00Z',
        'customer_name': 'Customer',
        'piece_count': '2.5',
        'total_amount': '30.00',
        'currency_id': 3,
        'cashier': 'cashier',
      });
      expect(held.uuid, 'draft-1');
      expect(held.pieceCount, '2.5');
      expect(held.totalAmount, '30.00');
      expect(held.currencyId, 3);
    });

    test('payment preview preserves canonical server plan and decimal strings', () {
      final plan = {
        'paid': '12.00',
        'tenders': [
          {'account_id': 8, 'currency_id': 3, 'method': 'CASH', 'amount': '12.00'},
        ],
        'change': null,
      };
      final preview = PosPaymentPreview.fromJson({
        ...plan,
        'plan': plan,
        'total': '12.00',
        'remaining': '0.00',
      });
      expect(preview.total, '12.00');
      expect(preview.remaining, '0.00');
      expect(preview.plan.json, plan);
      expect(preview.plan.tenders.single['amount'], '12.00');
    });

    test('remaining tender treats settled as a decimal amount', () {
      final result = PosRemainingTender.fromJson({
        'amount': '12.34',
        'currency_id': 3,
        'settled': '12.34',
        'plan': {'paid': '12.34', 'tenders': [], 'change': null},
      });
      expect(result.amount, '12.34');
      expect(result.settled, '12.34');
      expect(result.currencyId, 3);
    });

    test('cash count response keeps account and currency identities', () {
      final result = PosCashCountResult.fromJson({
        'account_id': 8,
        'currency_id': 3,
        'counted_amount': '10.00',
        'expected_amount': '12.00',
        'difference': '-2.00',
      });
      expect(result.accountId, 8);
      expect(result.currencyId, 3);
      expect(result.expectedAmount, '12.00');
      expect(result.difference, '-2.00');
    });

    test('line request contains no client-computed tax or total', () {
      final line = PosLine(
        variant: PosVariant({
          'variant_id': 7,
          'warehouse_id': 2,
          'currency_id': 3,
          'unit_price': '12.50',
          'available': '4',
        }),
        quantity: Decimal.parse('2'),
        discount: Decimal.zero,
      );
      final request = line.toRequest();
      expect(request.containsKey('tax_amount'), isFalse);
      expect(request.containsKey('total_price'), isFalse);
    });

    test('cashier-facing ERP codes have localized mappings', () {
      const codes = [
        'ERP01', 'ERP02', 'ERP04', 'ERP10', 'ERP11', 'ERP12', 'ERP16',
        'ERP18', 'ERP20', 'ERP22', 'ERP23', 'ERP24', 'ERP25', 'ERP26',
      ];
      for (final code in codes) {
        expect(ErpErrorKeys.fromCode(code), isNot(ErpErrorKeys.unknown), reason: code);
      }
      expect(ErpErrorKeys.fromCode('ERP24'), ErpErrorKeys.priceMismatch);
      expect(ErpErrorKeys.fromCode('ERP22'), ErpErrorKeys.invalidState);
    });

    test('basket persistence keeps its existing shape and frozen request', () {
      final frozen = <String, dynamic>{
        'p_uuid': 'frozen-uuid',
        'p_expected_total': '25.00',
        'p_expected_plan': {'paid': '25.00', 'tenders': [], 'change': null},
      };
      final basket = PosBasket(
        uuid: 'basket-uuid', listId: 2, currency: 3, pending: frozen,
      );
      final saved = basket.toJson();
      expect(saved.keys, containsAll([
        'uuid', 'list_id', 'currency', 'customer_id', 'customer_name',
        'due_date', 'discount', 'updated_at', 'lines', 'pending', 'receipt',
      ]));
      expect(PosBasket.fromJson(saved).pending, frozen);
    });
  });


    test('same cash count retry reuses its UUID and recount requires a new UUID and reason', () {
      final counts = [{'currency_id': 3, 'counted_amount': '10.00'}];
      final first = PosCashCountAttempt(uuid: 'attempt-1', counts: counts);
      final retry = first.retry();
      expect(retry.uuid, 'attempt-1');
      expect(retry.matches(counts), isTrue);

      final recount = first.recount(
        newUuid: 'attempt-2',
        counts: [{'currency_id': 3, 'counted_amount': '11.00'}],
        reason: 'Second physical count',
      );
      expect(recount.uuid, 'attempt-2');
      expect(recount.recountReason, 'Second physical count');
      expect(recount.matches(counts), isFalse);
      expect(first.uuid, 'attempt-1');
      expect(() => first.recount(
        newUuid: 'attempt-3', counts: counts, reason: '  ',
      ), throwsArgumentError);
    });

  group('POS checkout recovery', () {
    test('NOT_FOUND is checked before retry and exact frozen request is reused', () async {
      final request = <String, dynamic>{
        'p_uuid': 'stable-uuid',
        'p_expected_total': '25.00',
        'p_expected_plan': {'paid': '25.00', 'tenders': [], 'change': null},
      };
      var statusCalls = 0;
      PosJson? submitted;
      final recovery = PosCheckoutRecovery(
        status: (uuid) async {
          statusCalls++;
          expect(uuid, 'stable-uuid');
          return {'status': 'NOT_FOUND'};
        },
        submit: (value) async {
          submitted = value;
          return {'status': 'POSTED', 'invoice_number': 'POS-1'};
        },
      );

      final result = await recovery.retry(request);
      expect(statusCalls, 1);
      expect(identical(submitted, request), isTrue);
      expect(submitted, request);
      expect(result['status'], 'POSTED');
    });

    test('posted status returns receipt without submitting again', () async {
      var submitCalls = 0;
      final recovery = PosCheckoutRecovery(
        status: (_) async => {'status': 'POSTED', 'invoice_number': 'POS-2'},
        submit: (_) async {
          submitCalls++;
          return {'status': 'POSTED'};
        },
      );
      final result = await recovery.retry({'p_uuid': 'already-posted'});
      expect(result['invoice_number'], 'POS-2');
      expect(submitCalls, 0);
    });

    test('price mismatch rejection is classified after NOT_FOUND status', () async {
      final failure = ValidationFailure(messageKey: ErpErrorKeys.priceMismatch);
      final recovery = PosCheckoutRecovery(
        status: (_) async => {'status': 'NOT_FOUND'},
        submit: (_) async => throw failure,
      );
      await expectLater(
        recovery.first({'p_uuid': 'changed-price'}),
        throwsA(isA<PosCheckoutRejected>()),
      );
    });
  });
}
