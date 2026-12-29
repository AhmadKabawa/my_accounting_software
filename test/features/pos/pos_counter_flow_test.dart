import 'dart:async';

import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/features/pos/data/pos_repository.dart';
import 'package:accounting_software/app/features/pos/domain/pos_keys.dart';
import 'package:accounting_software/app/features/pos/domain/pos_models.dart';
import 'package:accounting_software/app/features/pos/presentation/localization/pos_counter_keys.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_catalog.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_catalog_preferences.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_payment.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_price_check.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../core/platform/scan/fake_scan_service.dart';
import '../../helpers/localized_app.dart';
import 'pos_cashier_test_fixture.dart';

class _Api extends Fake implements IApiClient {}

class _Repo extends PosRepository {
  _Repo() : super(_Api());
  final offsets = <int>[];
  final search = Completer<void>();
  final checkouts = <PosJson>[];
  bool mismatch = false;

  @override
  Future<List<PosJson>> rows(String name, PosJson args) async {
    if (name == 'pos_catalog_categories') return [];
    if (name != 'pos_catalog_products') throw StateError(name);
    final offset = args['p_offset'] as int;
    final limit = args['p_limit'] as int;
    final query = args['p_query'];
    if (query == 'slow') await search.future;
    offsets.add(offset);
    return [
      for (var id = offset; id < offset + limit && id < 5000; id++)
        {
          'product_id': id,
          'name': '${query}Item $id',
          'price_min': '5',
          'price_max': '5',
          'variant_count': 1,
          'single_variant_id': id,
          'available': '10',
        },
    ];
  }

  @override
  Future<PosJson> rpc(String name, PosJson args) async {
    if (name == 'pos_checkout') {
      checkouts.add(args);
      return {'status': 'POSTED', 'uuid': args['p_uuid']};
    }
    if (name != 'pos_payment_preview') throw StateError(name);
    final tender = (args['p_tenders'] as List<PosJson>).single;
    final plan = <String, dynamic>{
      'paid': '26.75',
      'change': null,
      'tenders': [
        {
          ...tender,
          'currency_id': 3,
          'settled': '26.75',
          'settlement_rate': '1',
        },
      ],
    };
    return {
      ...plan,
      'total': mismatch ? '27' : '26.75',
      'remaining': mismatch ? '0.25' : '0',
      'plan': plan,
    };
  }
}

void main() {
  setUpAll(() => registerFallbackValue(const Permission('test')));
  setUp(() => useTranslations(const Locale('en')));
  late _Repo repo;
  setUp(() => repo = _Repo());

  Future<void> catalog(WidgetTester tester) async {
    final c = cashierController(repository: repo, lineCount: 0);
    final prefs = PosCatalogPreferences(c)..favorites.add(4999);
    await prefs.save();
    final focus = FocusNode();
    addTearDown(focus.dispose);
    setScreenSize(tester, const Size(1280, 900));
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: PosCatalog(controller: c, focus: focus, onAdded: () {}),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a favorite on page 50 is reachable without More', (
    tester,
  ) async {
    await catalog(tester);
    await tester.tap(find.text(PosKeys.favorites.en));
    await tester.pumpAndSettle();
    expect(repo.offsets.last, 4900);
    expect(find.text('Item 4999'), findsOneWidget);
    expect(find.text('Item 1'), findsNothing);
  });
  testWidgets(
    'prior cards remain visible but inert until the newest query resolves',
    (tester) async {
      await catalog(tester);
      await tester.enterText(find.byType(EditableText), 'slow');
      await tester.pump(const Duration(milliseconds: 300));
      final old = find.text('Item 1');
      expect(old, findsOneWidget);
      expect(old.hitTestable(), findsNothing);
      await tester.enterText(find.byType(EditableText), 'new');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      repo.search.complete();
      await tester.pumpAndSettle();
      expect(find.text('newItem 1'), findsOneWidget);
      expect(find.text('slowItem 1'), findsNothing);
    },
  );

  Future<void> payment(WidgetTester tester) async {
    final c = cashierController(repository: repo, lineCount: 1);
    setScreenSize(tester, const Size(390, 850));
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => AppButton(
              PosKeys.select,
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => PosPayment(
                  controller: c,
                  preferExact: true,
                  accounts: const [
                    PosPaymentAccount(
                      accountId: 20,
                      currencyId: 3,
                      accountName: 'Drawer',
                      accountType: 'CASH',
                    ),
                    PosPaymentAccount(
                      accountId: 21,
                      currencyId: 3,
                      accountName: 'Terminal',
                      accountType: 'BANK',
                    ),
                  ],
                  draft: {
                    'uuid': c.basket!.uuid,
                    'currency_id': 3,
                    'total_amount': '26.75',
                    'tax': '1.75',
                    'rounding_amount': '0',
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text(PosKeys.select.en));
    await tester.pumpAndSettle();
    expect(repo.checkouts, isEmpty);
  }

  testWidgets('price check resolves a barcode without changing the sale', (
    tester,
  ) async {
    final c = cashierController(lineCount: 0);
    final before = c.basket;
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: PosPriceCheck(controller: c, scanner: FakeScanService()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText), 'SKU-10');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('Item 10'), findsOneWidget);
    expect(c.basket, same(before));
    expect(c.basket!.lines, isEmpty);
  });
  testWidgets('barcode suffix Enter cannot post an exact payment', (
    tester,
  ) async {
    await payment(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit3, character: '3');
    await tester.sendKeyEvent(LogicalKeyboardKey.digit5, character: '5');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(repo.checkouts, isEmpty);
    expect(find.byType(PosPayment), findsOneWidget);
  });
  testWidgets('Enter submits exactly one server plan including tax', (
    tester,
  ) async {
    await payment(tester);
    expect(find.text('Drawer'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    final request = repo.checkouts.single;
    expect(request['p_expected_total'], '26.75');
    expect(request['p_expected_plan']['paid'], '26.75');
    expect(request['p_tenders'].single['method'], 'CASH');
    expect(find.byType(PosPayment), findsNothing);
  });
  testWidgets('selecting card requotes before explicit confirmation', (
    tester,
  ) async {
    await payment(tester);
    await tester.tap(find.text(PosKeys.card.en));
    await tester.pumpAndSettle();
    expect(find.text('Terminal'), findsOneWidget);
    expect(repo.checkouts, isEmpty);
    await tester.tap(find.text(PosCounterKeys.exactCard.en));
    await tester.pumpAndSettle();
    expect(repo.checkouts.single['p_tenders'].single['method'], 'CARD');
    expect(repo.checkouts.single['p_tenders'].single['account_id'], 21);
  });
  testWidgets('mismatched quote blocks Enter and permits split review', (
    tester,
  ) async {
    repo.mismatch = true;
    await payment(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text(PosKeys.quoteChanged.en), findsOneWidget);
    await tester.tap(find.text(PosCounterKeys.split.en));
    await tester.pumpAndSettle();
    expect(find.text(PosCounterKeys.split.en), findsNothing);
    expect(repo.checkouts, isEmpty);
  });
}
