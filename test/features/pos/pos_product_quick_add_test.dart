import 'dart:async';

import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/features/pos/data/pos_repository.dart';
import 'package:accounting_software/app/features/pos/domain/pos_final_models.dart';
import 'package:accounting_software/app/features/pos/domain/pos_models.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_catalog_preferences.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_catalog_product_tile.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_catalog_variant_dialog.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/localized_app.dart';
import 'pos_cashier_test_fixture.dart';

class _Api extends Mock implements IApiClient {}

class _Catalog extends PosRepository {
  _Catalog() : super(_Api());
  final lookup = Completer<List<PosVariant>>();
  int calls = 0;
  bool ambiguous = false;

  @override
  Future<List<PosProductVariant>> productVariants(
    int terminal, int priceList, int currency, int product,
  ) async => [
    for (final id in [21, if (ambiguous) 22, 23, 24])
      PosProductVariant({
        'variant_id': id,
        'size': id == 23 ? 'L' : id == 24 ? 'XL' : 'M',
        'price': id == 23 ? null : '5',
        'available': id == 24 ? '0' : '4',
        'barcode': 'CODE-$id',
      }),
  ];

  @override
  Future<List<PosVariant>> catalog(
    int session, int list, String query, {
    bool barcode = false,
    bool available = true,
    int? category,
    String? color,
    String? size,
    int offset = 0,
    int? product,
    int? invoiceCurrency,
  }) {
    calls++;
    return lookup.future;
  }

  void resolve() => lookup.complete([
    for (final id in [21, 22])
      PosVariant({
        'variant_id': id,
        'product_id': 10,
        'warehouse_id': 2,
        'currency_id': 3,
        'unit_price': '5',
        'available': '4',
      }),
  ]);
}

Future<PosController> _show(WidgetTester tester, _Catalog repo, {
  bool single = false,
}) async {
  final c = cashierController(repository: repo, lineCount: 0);
  addTearDown(c.close);
  setScreenSize(tester, const Size(450, 900));
  await tester.pumpWidget(buildTestApp(
    home: Scaffold(
      body: ListView(children: [
        PosCatalogProductTile(
          controller: c,
          view: PosCatalogView.images,
          item: PosCatalogProduct({
            'name': 'Shirt',
            'product_id': 10,
            'variant_count': single ? 1 : 3,
            'single_variant_id': single ? 21 : null,
            'price_min': '5',
            'available': '4',
          }),
          favorite: false,
          onFavorite: () {},
          onAdded: () {},
        ),
      ]),
    ),
  ));
  if (!single) await tester.tap(find.text('Shirt'));
  await tester.pumpAndSettle();
  return c;
}

void main() {
  setUpAll(() => registerFallbackValue(const Permission('test')));
  setUp(() => useTranslations(const Locale('en')));
  final medium = find.byKey(const ValueKey('pos.size.M'));

  testWidgets('one size tap resolves once and blocks unavailable choices', (
    tester,
  ) async {
    final repo = _Catalog();
    final c = await _show(tester, repo);
    for (final size in ['L', 'XL']) {
      final key = find.byKey(ValueKey('pos.size.$size'));
      expect(tester.widget<AppButton>(key).onPressed, isNull);
    }
    await tester.tap(medium);
    await tester.tap(medium);
    await tester.pump();
    expect(repo.calls, 1);
    repo.resolve();
    await tester.pumpAndSettle();
    expect(c.basket!.lines.single.variant.id, 21);
    expect(c.basket!.lines.single.quantity.toString(), '1');
  });

  testWidgets('late size lookup cannot mutate another basket', (tester) async {
    final repo = _Catalog();
    final c = await _show(tester, repo);
    await tester.tap(medium);
    await tester.pump();
    expect(repo.calls, 1);
    c.basket = PosBasket(uuid: 'replacement', listId: 5, currency: 3);
    repo.resolve();
    await tester.pumpAndSettle();
    expect(c.basket!.lines, isEmpty);
  });

  testWidgets('ambiguous sizes require an explicit inline choice', (tester) async {
    final repo = _Catalog()..ambiguous = true;
    final c = await _show(tester, repo);
    await tester.tap(medium);
    await tester.pumpAndSettle();
    expect(repo.calls, 0);
    expect(find.byType(PosVariantPicker), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    final target = find.textContaining('CODE-22');
    await tester.ensureVisible(target);
    await tester.tap(target);
    repo.resolve();
    await tester.pumpAndSettle();
    expect(c.basket!.lines.single.variant.id, 22);
  });

  testWidgets('single product plus needs no expansion', (tester) async {
    final repo = _Catalog();
    final c = await _show(tester, repo, single: true);
    await tester.tap(find.byKey(const ValueKey('pos.plus.10')));
    repo.resolve();
    await tester.pumpAndSettle();
    expect(c.basket!.lines.single.variant.id, 21);
    expect(repo.calls, 1);
    expect(medium, findsNothing);
  });
}
