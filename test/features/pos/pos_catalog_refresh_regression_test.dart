import 'dart:async';

import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/pos/data/pos_repository.dart';
import 'package:accounting_software/app/features/pos/domain/pos_final_models.dart';
import 'package:accounting_software/app/features/pos/domain/pos_keys.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_catalog.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_catalog_product_tile.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_catalog_results.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/localized_app.dart';
import 'pos_cashier_test_fixture.dart';

class _Api extends Mock implements IApiClient {}

class _Request {
  _Request(this.query, this.offset);
  final String query;
  final int offset;
  final result = Completer<List<PosCatalogProduct>>();
}

class _CatalogRepo extends PosRepository {
  _CatalogRepo() : super(_Api());
  final requests = <_Request>[];

  @override
  Future<List<PosCatalogCategory>> catalogCategories(int terminal) async => [];

  @override
  Future<List<PosCatalogProduct>> catalogProducts(
    int terminal,
    int priceList,
    int currency, {
    String query = '',
    int? category,
    bool onlyAvailable = true,
    PosCatalogSort sort = PosCatalogSort.name,
    int limit = 60,
    int offset = 0,
  }) {
    final request = _Request(query, offset);
    requests.add(request);
    return request.result.future;
  }
}

PosCatalogProduct _product(int id, String name) => PosCatalogProduct({
  'product_id': id,
  'name': name,
  'price_min': '12.50',
  'price_max': '12.50',
  'available': '100',
  'variant_count': 1,
  'single_variant_id': id,
});

Finder _button(PosKeys key) => find.byWidgetPredicate(
  (widget) => widget is AppButton && widget.labelKey == key,
);
Finder _plus() => find.byWidgetPredicate(
  (widget) => widget is AppIconButton && widget.tooltipKey == PosKeys.addItem,
);

Finder _loading() => find.byWidgetPredicate(
  (widget) => widget is AppText && widget.textKey == PosKeys.loading,
);

Future<void> _show(WidgetTester tester, _CatalogRepo repo) async {
  final controller = cashierController(repository: repo, lineCount: 0);
  final focus = FocusNode();
  addTearDown(focus.dispose);
  setScreenSize(tester, const Size(1280, 1000));
  await tester.pumpWidget(
    buildTestApp(
      direction: TextDirection.ltr,
      home: Scaffold(
        body: PosCatalog(
          controller: controller,
          focus: focus,
          onAdded: () {},
        ),
      ),
    ),
  );
  await tester.pump();
  expect(repo.requests, hasLength(1));
}

Future<void> _type(WidgetTester tester, String query) async {
  await tester.enterText(find.byType(EditableText), query);
  await tester.pump();
}

void main() {
  setUpAll(() => registerFallbackValue(const Permission('test')));
  setUp(() => useTranslations(const Locale('en')));

  testWidgets('keeps confirmed cards inert across debounce and ignores old replies',
      (tester) async {
    final repo = _CatalogRepo();
    await _show(tester, repo);
    repo.requests.single.result.complete([_product(10, 'Previously loaded')]);
    await tester.pumpAndSettle();
    expect(find.text('Previously loaded'), findsOneWidget);
    expect(tester.widget<AppIconButton>(_plus()).onPressed, isNotNull);

    await _type(tester, 'first');
    expect(repo.requests, hasLength(1));
    expect(find.text('Previously loaded'), findsOneWidget);
    expect(_loading(), findsOneWidget);
    expect(tester.widget<PosCatalogProductTile>(
      find.byType(PosCatalogProductTile),
    ).interactive, isFalse);
    expect(tester.widget<AppIconButton>(_plus()).onPressed, isNull);

    await tester.pump(const Duration(milliseconds: 250));
    expect(repo.requests.last.query, 'first');
    expect(repo.requests.last.offset, 0);
    expect(find.text('Previously loaded'), findsOneWidget);

    await _type(tester, 'latest');
    await tester.pump(const Duration(milliseconds: 250));
    expect(repo.requests.last.query, 'latest');
    repo.requests.last.result.complete([_product(20, 'Latest product')]);
    await tester.pumpAndSettle();
    expect(find.text('Latest product'), findsOneWidget);
    expect(find.text('Previously loaded'), findsNothing);
    expect(_loading(), findsNothing);
    expect(tester.widget<AppIconButton>(_plus()).onPressed, isNotNull);

    repo.requests[1].result.complete([_product(30, 'Obsolete response')]);
    await tester.pumpAndSettle();
    expect(find.text('Latest product'), findsOneWidget);
    expect(find.text('Obsolete response'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('replacement failure removes stale results and retry uses new query',
      (tester) async {
    final repo = _CatalogRepo();
    await _show(tester, repo);
    repo.requests.single.result.complete([_product(10, 'Previously loaded')]);
    await tester.pumpAndSettle();
    await _type(tester, 'replacement');
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Previously loaded'), findsOneWidget);
    repo.requests.last.result.completeError(StateError('Read failed'));
    await tester.pumpAndSettle();
    expect(find.text('Previously loaded'), findsNothing);
    expect(_button(PosKeys.retry), findsOneWidget);

    await tester.tap(_button(PosKeys.retry));
    await tester.pump();
    expect(repo.requests.last.query, 'replacement');
    expect(repo.requests.last.offset, 0);
    repo.requests.last.result.complete([]);
    await tester.pumpAndSettle();
    expect(find.byType(PosCatalogProductTile), findsNothing);
    expect(_button(PosKeys.showAllProducts), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('pagination appends without locking confirmed rows or duplicating loads',
      (tester) async {
    final repo = _CatalogRepo();
    await _show(tester, repo);
    repo.requests.single.result.complete([
      for (var id = 100; id < 160; id++) _product(id, 'Item $id'),
    ]);
    await tester.pumpAndSettle();
    final viewport = find.byKey(const PageStorageKey('pos.catalog.scroll'));
    final scroll = find.descendant(
      of: viewport,
      matching: find.byType(Scrollable),
    ).first;
    expect(find.byType(PosCatalogProductTile).evaluate().length, lessThan(60));
    await tester.drag(viewport, const Offset(0, -350));
    await tester.pumpAndSettle();
    final offset = tester.state<ScrollableState>(scroll).position.pixels;
    expect(offset, greaterThan(0));
    final results = find.byType(PosCatalogResults);
    tester.widget<PosCatalogResults>(results).onMore();
    tester.widget<PosCatalogResults>(results).onMore();
    await tester.pump();
    expect(repo.requests, hasLength(2));
    expect(repo.requests.last.offset, 60);
    expect(_loading(), findsNothing);
    expect(tester.widget<PosCatalogProductTile>(
      find.byType(PosCatalogProductTile).first,
    ).interactive, isTrue);
    repo.requests.last.result.complete([_product(200, 'Appended')]);
    await tester.pumpAndSettle();
    final rows = tester.widget<PosCatalogResults>(results).rows;
    expect(rows, hasLength(61));
    expect(rows.first.name, 'Item 100');
    expect(rows.last.name, 'Appended');
    expect(tester.state<ScrollableState>(scroll).position.pixels, offset);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
