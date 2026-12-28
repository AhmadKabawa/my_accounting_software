import 'dart:async';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/finance/opening_balances/data/opening_rpc.dart';
import 'package:accounting_software/app/features/finance/opening_balances/domain/opening_command.dart';
import 'package:accounting_software/app/features/finance/opening_balances/domain/opening_models.dart';
import 'package:accounting_software/app/features/finance/opening_balances/domain/opening_repository.dart';
import 'package:accounting_software/app/features/finance/opening_balances/presentation/opening_cubit.dart';
import 'package:accounting_software/app/features/finance/opening_balances/presentation/opening_draft.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';

import 'opening_fixture.dart';

void main() {
  final day = DateTime(2026, 12, 28);
  final timestamp = DateTime.utc(2026, 12, 27, 21);

  OpeningCubit flow(OpeningFixture fixture, {OpeningWriter? writer}) {
    final result = OpeningCubit(fixture, testedScope, writer: writer);
    addTearDown(result.close);
    return result;
  }

  Future<OpeningCommand> cash(OpeningCubit flow) async {
    await flow.goTo(OpeningStep.cash);
    flow.edit(
      (draft) => draft
        ..targetId = 2
        ..date = day
        ..amount = '١٢٫٥٠',
    );
    return flow.makePreview()!;
  }

  test(
    'stock requires every entered line to have a positive quantity and cost',
    () async {
      final cubit = flow(OpeningFixture());
      await cubit.load(OpeningStep.stock);
      cubit.edit((draft) {
        draft
          ..targetId = 1
          ..date = day;
        draft.stockCurrencies[8] = 7;
        draft.stock[8] = [(variant: variant, quantity: '2.25', cost: '0')];
      });
      expect(cubit.makePreview(), isNull);
      expect(cubit.errors(OpeningStep.stock), {OpeningField.stock});
      cubit.edit(
        (draft) => draft.stock[8] = [
          (variant: variant, quantity: '2.25', cost: '0.0025'),
        ],
      );
      final command = cubit.makePreview()! as OpeningStock;
      final request = openingWriteRequest(command, timestamp);
      expect(command.totals[7]!.amount.toString(), '0.005625');
      expect(request.name, 'post_opening_stock');
      expect(request.arguments, {
        'p_warehouse': 1,
        'p_date': '2026-12-27T21:00:00.000Z',
        'p_items': [
          {
            'variant_id': 31,
            'quantity': '2.25',
            'unit_cost': '0.0025',
            'currency_id': 7,
          },
        ],
      });
      await cubit.submit(command);
      expect(cubit.operation, OpeningOperation.idle);
    },
  );

  test(
    'cash and parties use verified argument names, currency and role',
    () async {
      final cubit = flow(OpeningFixture());
      final request = openingWriteRequest(await cash(cubit), timestamp);
      expect(request.name, 'post_opening_cash');
      expect(request.arguments, {
        'p_financial_account': 2,
        'p_date': '2026-12-27T21:00:00.000Z',
        'p_amount': '12.5',
        'p_notes': null,
      });
      await cubit.goTo(OpeningStep.suppliers);
      cubit.edit(
        (draft) => draft
          ..targetId = 4
          ..date = day
          ..currencyId = 7
          ..kind = OpeningKind.customerAdvance
          ..amount = '1.001',
      );
      expect(cubit.makePreview(), isNull);
      expect(cubit.errors(OpeningStep.suppliers), {
        OpeningField.kind,
        OpeningField.amount,
      });
      cubit.edit(
        (draft) => draft
          ..kind = OpeningKind.supplierAdvance
          ..amount = '4',
      );
      final party = openingWriteRequest(cubit.makePreview()!, timestamp);
      expect(party.name, 'post_opening_party_balance');
      expect(party.arguments, {
        'p_party': 4,
        'p_date': '2026-12-27T21:00:00.000Z',
        'p_kind': 'SUPPLIER_ADVANCE',
        'p_currency': 7,
        'p_amount': '4',
      });
    },
  );

  test(
    'single flight locks unknown and partial outcomes until existence is verified',
    () async {
      final fixture = OpeningFixture();
      final response = Completer<OpeningResult>();
      var count = 0;
      final cubit = flow(
        fixture,
        writer: (_) {
          count++;
          return response.future;
        },
      );
      final command = await cash(cubit);
      final pending = cubit.submit(command);
      expect(cubit.operation, OpeningOperation.submitting);
      await cubit.submit(command);
      expect(count, 1);
      response.complete(OpeningResult.unknown);
      await pending;
      await cubit.reconcile();
      expect(fixture.evidenceRequests, [command]);
      expect(cubit.operation, OpeningOperation.unknown);
      expect(cubit.canSubmit(cubit.makePreview()!), isFalse);
      fixture.result = OpeningEvidence.partial;
      await cubit.reconcile();
      expect(cubit.operation, OpeningOperation.partial);
      fixture.result = OpeningEvidence.found;
      await cubit.reconcile();
      expect(cubit.operation, OpeningOperation.found);
      await cubit.submit(await cash(cubit));
      expect(count, 1);
    },
  );

  test(
    'same-scope refresh keeps the draft and ignores the cancelled reply',
    () async {
      final fixture = OpeningFixture();
      final cubit = flow(fixture);
      await cash(cubit);
      final previous = Completer<Either<Failure, OpeningLookups>>();
      fixture.lookupReply = (_) => previous.future;
      final pending = cubit.load(OpeningStep.cash);
      final read = fixture.lookupRequests.last.$3;
      cubit.suspend();
      expect(read.cancelled, isTrue);
      expect(cubit.makePreview(), isNull);
      fixture.lookupReply = null;
      cubit.resume();
      await Future<void>.delayed(Duration.zero);
      previous.complete(
        const Right(OpeningLookups([OpeningOption(80, 'Stale')], [])),
      );
      await pending;
      expect(cubit.lookups!.targets.single.id, 2);
      expect(cubit.draft.amount, '١٢٫٥٠');
    },
  );

  test(
    'warehouse switch cancels the old product request and clears its draft',
    () async {
      final fixture = OpeningFixture();
      final cubit = flow(fixture);
      await cubit.load(OpeningStep.stock);
      final pending = Completer<Either<Failure, List<OpeningVariant>>>();
      late OpeningRead oldRequest;
      fixture.variantReply = (read) {
        oldRequest = read;
        return pending.future;
      };
      cubit.chooseTarget(1);
      cubit.chooseProduct(8);
      cubit.edit(
        (draft) =>
            draft.stock[8] = [(variant: variant, quantity: '1', cost: '2')],
      );
      cubit.chooseTarget(5);
      expect(oldRequest.cancelled, isTrue);
      expect(cubit.draft.stock, isEmpty);
      expect(cubit.draft.productId, isNull);
      pending.complete(const Right([variant]));
      await Future<void>.delayed(Duration.zero);
      expect(cubit.variants(8), isNull);
    },
  );

  test('readiness refuses missing, malformed and inconsistent counters', () {
    const json = <String, dynamic>{
      'require_cost_on_sale': 'N',
      'variants_total': 19,
      'variants_without_cost': 4,
      'variants_with_stock_without_cost': 2,
      'financial_accounts_without_opening': 3,
      'opening_stock_movements': 5,
    };
    expect(decodeOpeningReadiness(json).financialAccountsWithoutOpening, 3);
    expect(
      () =>
          decodeOpeningReadiness({...json}..remove('opening_stock_movements')),
      throwsFormatException,
    );
    expect(
      () => decodeOpeningReadiness({...json, 'variants_total': '19'}),
      throwsFormatException,
    );
    expect(
      () => decodeOpeningReadiness({...json, 'variants_total': 2}),
      throwsFormatException,
    );
    expect(
      () => decodeOpeningReadiness({...json, 'require_cost_on_sale': true}),
      throwsFormatException,
    );
  });
}
