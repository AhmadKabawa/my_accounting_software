import 'package:accounting_software/app/features/catalog/shared/domain/manual_prices.dart';
import 'package:flutter/material.dart';
import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/allowed_price_list.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_price_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_variant_facts_repository.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_price_preview.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_pricing_contracts.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_context.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/variant_scope.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_price_panel.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_module.dart';
import '../../../../helpers/localized_app.dart';

class _Pricing extends Fake implements ProductPricingRepository {
  @override
  Future<Either<Failure, List<ProductPricingCurrency>>> getCurrencies() async =>
      const Right([
        ProductPricingCurrency(id: 4, label: 'Dollar', code: 'USD', isActive: true),
      ]);
}

class _Facts extends Fake implements ProductVariantFactsRepository, ManualPrices {
  @override
  Future<Either<Failure, Map<int, PriceQuote>>> preview(
    Set<int> ids, int priceList, String amount, int currency,
  ) async {
    list = priceList;
    return Right({
      for (final id in ids) id: (
        currency: currency, current: Decimal.fromInt(15),
        proposed: Decimal.parse(amount), difference: Decimal.parse(amount) - Decimal.fromInt(15),
        asOf: DateTime.utc(2026),
      ),
    });
  }

  int? list;
  @override
  Future<Either<Failure, Map<int, ProductVariantFacts>>> load(
    int productId, {
    required int? branchId,
    int? priceListId,
  }) async {
    list = priceListId;
    return Right({
      1: ProductVariantFacts(price: Decimal.fromInt(15), priceCurrencyId: 4),
    });
  }
}

void main() {
  test('preview requires exact scope, list, currency, branch and amount', () {
    final preview = ProductPricePreview(
      ids: {1, 2},
      listId: 3,
      currencyId: 4,
      branchId: 5,
      amount: Decimal.fromInt(20),
      facts: {
        1: ProductVariantFacts(price: Decimal.fromInt(15), priceCurrencyId: 4),
        2: ProductVariantFacts(price: Decimal.fromInt(10), priceCurrencyId: 99),
      },
    );
    bool matches({
      Set<int> ids = const {1, 2},
      int list = 3,
      int currency = 4,
      int branch = 5,
      int amount = 20,
    }) => preview.matches(
      ids: ids,
      listId: list,
      currencyId: currency,
      branchId: branch,
      amount: Decimal.fromInt(amount),
    );
    expect(matches(), isTrue);
    expect(matches(ids: {1}), isFalse);
    expect(matches(list: 8), isFalse);
    expect(matches(currency: 8), isFalse);
    expect(matches(branch: 8), isFalse);
    expect(matches(amount: 21), isFalse);
    expect(preview.difference(1), Decimal.fromInt(5));
    expect(preview.difference(2), isNull);
  });

  testWidgets('execute disabled before preview and after input changes', (
    tester,
  ) async {
    useTranslations(const Locale('en'));
    setScreenSize(tester, const Size(600, 900));
    final controller = WorkPanelController<VariantScope<int>>();
    addTearDown(controller.dispose);
    const scope = SingleVariant<int>(1);
    controller.open('price', 1, scope, WorkPanelMode.action);
    final facts = _Facts();
    await tester.pumpWidget(
      buildTestApp(
        locale: const Locale('en'),
        direction: TextDirection.ltr,
        theme: AppTheme.light(),
        home: Scaffold(
          body: ProductPricePanel(
            request: ProductModuleRequest(
              product: ProductContext(
                id: 1, name: 'Model', modelCode: 'M',
                status: 'published', activeCount: 1, inactiveCount: 0,
                colors: const [], sizes: const [],
                variants: const [
                  ProductContextVariant(id: 1, sku: 'M-1', active: true),
                ],
              ),
              initialScope: scope,
              readOnly: false,
              controller: controller,
              invalidate: () {},
              onClose: () {},
            ),
            pricing: _Pricing(),
            lists: const [
              AllowedPriceList(
                id: 3, name: 'Retail', code: 'R', currencyId: 4, isDefault: true,
              ),
            ],
            facts: facts, prices: facts,
            branchId: () => 5,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final picker = tester.widget<CoreEntityPickerField<int>>(
      find.byWidgetPredicate((widget) =>
          widget is CoreEntityPickerField<int> && widget.label == 'Price list'),
    );
    picker.onChanged([3]);
    await tester.pumpAndSettle();
    void amount(String text) {
      final field = tester.widget<AppTextField>(
        find.byWidgetPredicate((widget) =>
            widget is AppTextField && widget.labelKey == ProductPriceKeys.amount),
      );
      field.controller.text = text;
      field.onChanged!(text);
    }
    AppButton action(ProductPriceKeys key) => tester.widget<AppButton>(
      find.byWidgetPredicate((widget) =>
          widget is AppButton && widget.labelKey == key),
    );
    amount('20');
    await tester.pumpAndSettle();
    expect(action(ProductPriceKeys.apply).onPressed, isNull);
    action(ProductPriceKeys.preview).onPressed!();
    await tester.pumpAndSettle();
    expect(facts.list, 3);
    expect(find.byType(ProductPricePreviewTable), findsOneWidget);
    expect(action(ProductPriceKeys.apply).onPressed, isNotNull);
    amount('21');
    await tester.pumpAndSettle();
    expect(find.byType(ProductPricePreviewTable), findsNothing);
    expect(action(ProductPriceKeys.apply).onPressed, isNull);
    expect(tester.takeException(), isNull);
  });

  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final direction in TextDirection.values) {
      for (final dark in [false, true]) {
        testWidgets('price with empty allowed lists $width $direction $dark', (
          tester,
        ) async {
          final locale = Locale(direction == TextDirection.rtl ? 'ar' : 'en');
          useTranslations(locale);
          setScreenSize(tester, Size(width, 900));
          final controller = WorkPanelController<VariantScope<int>>();
          addTearDown(controller.dispose);
          controller.open(
            'price',
            1,
            const WholeProduct<int>(),
            WorkPanelMode.action,
          );
          final product = ProductContext(
            id: 1,
            name: 'Model',
            modelCode: 'ABC',
            status: 'published',
            activeCount: 1,
            inactiveCount: 0,
            colors: const [],
            sizes: const [],
            variants: const [
              ProductContextVariant(id: 1, sku: 'ABC-1', active: true),
            ],
          );
          await tester.pumpWidget(
            buildTestApp(
              locale: locale,
              direction: direction,
              theme: dark ? AppTheme.dark() : AppTheme.light(),
              home: Scaffold(
                body: ProductPricePanel(
                  request: ProductModuleRequest(
                    product: product,
                    initialScope: const WholeProduct<int>(),
                    readOnly: false,
                    controller: controller,
                    invalidate: () {},
                    onClose: () {},
                  ),
                  pricing: _Pricing(),
                  lists: const [],
                  facts: _Facts(),
                  branchId: () => null,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            find.text(
              direction == TextDirection.rtl
                  ? 'لا توجد قوائم أسعار مسموحة'
                  : 'No permitted price lists',
            ),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
}
