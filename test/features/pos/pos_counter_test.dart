import 'dart:async';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/pos/data/pos_repository.dart';
import 'package:accounting_software/app/features/pos/domain/pos_keys.dart';
import 'package:accounting_software/app/features/pos/domain/pos_models.dart';
import 'package:accounting_software/app/features/pos/presentation/localization/pos_counter_keys.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_close.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_controller.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_discount.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_print.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/localized_app.dart';
import 'pos_cashier_test_fixture.dart';

class _Repo extends Mock implements PosRepository {}

void main() {
  setUpAll(() => registerFallbackValue(const Permission('test')));
  setUp(() => useTranslations(const Locale('en')));
  late _Repo repo;
  late PosController c;
  setUp(() {
    repo = _Repo();
    c = cashierController(repository: repo);
  });

  test(
    'failed policy cannot publish new shift with old lines or stale undo',
    () async {
      final original = c.basket!;
      final next = PosShiftSession({...c.shift!.json, 'id': 9});
      when(() => repo.lists(1, 8)).thenAnswer(
        (_) async => [
          {'price_list_id': 42, 'currency_id': 3},
        ],
      );
      when(
        () => repo.rpc('pos_sale_policy', any()),
      ).thenThrow(const ServerFailure());
      await c.select(next);
      expect(c.session, 7);
      expect(c.basket, same(original));
      expect(c.priceLists.single['price_list_id'], 5);
      expect(c.busy, false);
      when(
        () => repo.rpc('pos_sale_policy', any()),
      ).thenAnswer((_) async => {});
      await c.select(next);
      expect(c.session, 9);
      expect(c.basket!.lines, isEmpty);
      expect(c.basket!.listId, 42);
      expect(c.removed, isNull);
    },
  );

  test(
    'late customer never crosses tabs, failure leaves original active',
    () async {
      final before = c.basket!;
      final response = Completer<PosJson>();
      c.basketTabs.addAll([
        before,
        PosBasket(uuid: 'other', listId: 5, currency: 3, customerId: 6),
      ]);
      when(
        () => repo.lists(1, 8, customer: 6),
      ).thenAnswer((_) async => List.of(c.priceLists));
      when(
        () => repo.customerContext(7, 6, 3),
      ).thenAnswer((_) => response.future);
      final transition = c.switchBasketTab(1);
      await Future<void>.delayed(Duration.zero);
      expect(c.busy, isTrue);
      expect(c.basket, same(before));
      await c.closeBasketTab(0);
      await c.switchBasketTab(0);
      response.completeError(const ServerFailure());
      await transition;
      expect(c.activeBasketTab, 0);
      expect(c.basketTabs.length, 2);
      expect(c.customerContext, isNull);
      when(
        () => repo.customerContext(7, 6, 3),
      ).thenAnswer((_) async => {'id': 6});
      await c.switchBasketTab(1);
      expect(c.customerContext?['id'], 6);
      expect(c.basket!.uuid, 'other');
    },
  );

  test(
    'unresolved checkout stays locked until status returns posted',
    () async {
      final uuid = c.basket!.uuid;
      final request = {'p_uuid': uuid, 'p_session': 7};
      when(() => repo.checkout(any())).thenThrow(const NetworkFailure());
      when(() => repo.status(uuid)).thenThrow(const NetworkFailure());
      await c.submit(request);
      expect(c.notice, PosKeys.uncertain);
      expect(c.basket!.pending, same(request));
      await c.addBasketTab();
      await c.newSale();
      expect(c.basket!.uuid, uuid);
      expect(c.editable, isFalse);
      when(
        () => repo.status(uuid),
      ).thenAnswer((_) async => {'status': 'POSTED', 'uuid': uuid});
      await c.checkNetwork();
      await c.recover();
      expect(c.basket!.pending, isNull);
      expect(c.basket!.receipt?['uuid'], uuid);
      verify(() => repo.checkout(any())).called(1);
    },
  );

  test('resume preserves current basket and never opens two copies', () async {
    final before = c.basket!;
    when(() => repo.rpc('pos_read_draft', any())).thenAnswer(
      (_) async => {
        'uuid': 'held',
        'currency_id': 3,
        'price_list_id': 5,
        'discount': '0',
        'items': [
          for (final l in before.lines) {...l.variant.json, ...l.toRequest()},
        ],
      },
    );
    await c.resumeHeld('held');
    await c.resumeHeld('held');
    expect(c.basketTabs.length, 2);
    expect(c.basket!.uuid, 'held');
    await c.switchBasketTab(0);
    expect(c.basket, same(before));
  });

  test('discount preview respects Arabic input, net line and cap', () {
    c.capPercent = posDecimal('10');
    expect(
      c.proposedDiscount('١٠', DiscountEntry.percent, 0),
      posDecimal('2.5'),
    );
    expect(
      c.proposedDiscount('22.50', DiscountEntry.net, 0),
      posDecimal('2.5'),
    );
    expect(c.proposedDiscount('20', DiscountEntry.net, 0), isNull);
    expect(c.proposedDiscount('-1', DiscountEntry.amount, null), isNull);
    expect(c.proposedDiscount('101', DiscountEntry.percent, null), isNull);
  });

  testWidgets('blind close retries initial load without revealing expected', (
    tester,
  ) async {
    when(() => repo.cashCurrencies(7)).thenAnswer(
      (_) async => [const PosCashCurrency(accountId: 1, currencyId: 3)],
    );
    when(() => repo.shiftSummary(7)).thenThrow(const ServerFailure());
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(body: PosClose(controller: c, session: 7)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(PosKeys.expected.en), findsNothing);
    when(() => repo.shiftSummary(7)).thenAnswer(
      (_) async => const PosShiftSummary(
        invoiceCount: 0,
        heldCount: 0,
        countRecorded: false,
        sales: null,
        tenders: null,
      ),
    );
    await tester.tap(find.text(PosKeys.retry.en));
    await tester.pumpAndSettle();
    expect(find.byType(EditableText), findsOneWidget);
    expect(find.text(PosKeys.expected.en), findsNothing);
    expect(find.text(PosKeys.retry.en), findsNothing);
  });

  testWidgets('print only saved amounts, label drafts, omit prices on gifts', (
    tester,
  ) async {
    await tester.pumpWidget(buildTestApp(home: const Scaffold()));
    final context = tester.element(find.byType(Scaffold));
    final snapshot = <String, dynamic>{
      'invoice_number': 'INV-5',
      'currency_id': 3,
      'discount': '2',
      'tax': '0',
      'rounding_amount': '0',
      'total_amount': '8',
      'paid': '8',
      'remaining': '0',
      'items': [
        {
          'product_name': 'Coat',
          'unit_price': '12',
          'quantity': '1',
          'discount': '2',
          'total_price': '10',
        },
      ],
    };
    final draft = posPrintLines(context, c, snapshot, draft: true);
    expect(draft.first, PosCounterKeys.draft.en);
    expect(draft.last, PosCounterKeys.draft.en);
    expect(draft.join(), isNot(contains('INV-5')));
    final receipt = posPrintLines(context, c, snapshot).join();
    expect(receipt, contains(PosKeys.lineDiscount.en));
    expect(receipt, contains(PosCounterKeys.invoice.en));
    final gift = posPrintLines(context, c, snapshot, gift: true).join();
    expect(gift, contains('Coat'));
    expect(gift, isNot(contains('BASE')));
    expect(gift, isNot(contains('12')));
    await c.rememberPaper(58);
    expect(await c.paperWidth(), 58);
  });
}
