import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_pricing_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_read_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_summary_calculator.dart';

void main() {
  group('SalesUnitsSummaryCalculator', () {
    test(
      'treats amount and currency together when checking uniform prices',
      () {
        final report = _calculate(
          ids: const {1, 2},
          lists: [_list(1)],
          rows: {
            1: [
              _row(1, price: '5', currencyId: 1),
              _row(2, price: '5', currencyId: 2),
            ],
          },
        );

        final summary = report.priceListRows.single;
        expect(summary.kind, PriceListUniformityKind.varied);
        expect(summary.distinctValueCount, 2);
        expect(summary.currencyCount, 2);
        expect(summary.minimum, isNull);
        expect(summary.maximum, isNull);
      },
    );

    test(
      'collapses identical values and currencies across active price lists',
      () {
        final report = _calculate(
          ids: const {1, 2},
          lists: [_list(2), _list(1, isDefault: true)],
          rows: {
            1: [_row(1, price: '5'), _row(2, price: '5')],
            2: [_row(1, price: '5'), _row(2, price: '5')],
          },
        );

        expect(report.allPriceListsSame, isTrue);
        expect(report.sharedPrice!.amount, Decimal.parse('5'));
        expect(report.priceListRows.first.priceList.isDefault, isTrue);
      },
    );

    test('reports one identical amount and currency as one shared value', () {
      final report = _calculate(
        ids: const {1, 2, 3},
        lists: [_list(1)],
        rows: {
          1: [
            _row(1, price: '5.00'),
            _row(2, price: '5'),
            _row(3, price: '5.000'),
          ],
        },
      );

      final summary = report.priceListRows.single;
      expect(summary.kind, PriceListUniformityKind.unified);
      expect(summary.groups, hasLength(1));
      expect(summary.groups.single.variantCount, 3);
      expect(summary.groups.single.money.amount, Decimal.parse('5'));
    });

    test('reports one shared value and groups small exceptions', () {
      final report = _calculate(
        ids: const {1, 2, 3, 4},
        lists: [_list(1)],
        rows: {
          1: [
            _row(1, price: '5'),
            _row(2, price: '5'),
            _row(3, price: '5'),
            _row(4, price: '7', color: 'Red', size: 'XL'),
          ],
        },
      );

      final summary = report.priceListRows.single;
      expect(summary.kind, PriceListUniformityKind.unifiedExcept);
      expect(summary.dominantGroup!.money.amount, Decimal.parse('5'));
      expect(summary.dominantGroup!.variantCount, 3);
      expect(summary.exceptionGroups.single.labels, ['Red / XL']);
    });

    test('groups same-price variants by their shared color', () {
      final report = _calculate(
        ids: const {1, 2, 3},
        lists: [_list(1)],
        rows: {
          1: [
            _row(1, price: '6', color: 'Red', size: 'S'),
            _row(2, price: '6', color: 'Red', size: 'M'),
            _row(3, price: '5', color: 'Blue', size: 'S'),
          ],
        },
      );

      final groups = report.priceListRows.single.groups;
      expect(groups.first.variantCount, 2);
      expect(groups.first.labels, ['Red']);
      expect(
        report.priceListRows.single.kind,
        PriceListUniformityKind.unifiedExcept,
      );
    });

    test('reports range and distinct value count for varied prices', () {
      final report = _calculate(
        ids: const {1, 2, 3, 4},
        lists: [_list(1)],
        rows: {
          1: [
            _row(1, price: '4'),
            _row(2, price: '5'),
            _row(3, price: '6'),
            _row(4, price: '8'),
          ],
        },
      );

      final summary = report.priceListRows.single;
      expect(summary.kind, PriceListUniformityKind.varied);
      expect(summary.minimum!.amount, Decimal.parse('4'));
      expect(summary.maximum!.amount, Decimal.parse('8'));
      expect(summary.distinctValueCount, 4);
    });

    test('counts missing price and missing FX separately from valued rows', () {
      final report = _calculate(
        ids: const {1, 2, 3},
        lists: [_list(1)],
        selectedListId: 1,
        rows: {
          1: [
            _row(1, price: null, source: 'NONE'),
            _row(2, price: null, source: 'NO_RATE'),
            _row(3, price: '5'),
          ],
        },
      );

      final summary = report.priceListRows.single;
      expect(summary.missingCount, 1);
      expect(summary.noRateCount, 1);
      expect(report.noRateCount, 1);
      expect(summary.groups.single.variantCount, 1);
    });

    test(
      'counts no-rate variants once per price list and selects the current list count',
      () {
        final report = _calculate(
          ids: const {1, 2},
          lists: [_list(1), _list(2)],
          selectedListId: 2,
          rows: {
            1: [_row(1, price: null, source: 'NO_RATE'), _row(2, price: '5')],
            2: [_row(1, price: '5'), _row(2, price: null, source: 'NO_RATE')],
          },
        );

        expect(report.priceListRows.map((row) => row.noRateCount), [1, 1]);
        expect(report.noRateCount, 1);
      },
    );

    test('deduplicates cost issues by variant across price lists', () {
      final report = _calculate(
        ids: const {1, 2},
        lists: [_list(1, isDefault: true), _list(2)],
        selectedListId: 1,
        rows: {
          1: [
            _row(1, price: '5', averageCost: null, lastCost: null),
            _row(2, price: '5', margin: '-2'),
          ],
          2: [
            _row(1, price: '6', averageCost: null, lastCost: null),
            _row(2, price: '6', margin: '-3'),
          ],
        },
      );

      expect(report.missingCostCount, 1);
      expect(report.belowCostCount, 1);
      expect(report.priceListRows.map((row) => row.belowCostCount), [1, 1]);
    });

    test('keeps the global below-cost count scoped to the selected list', () {
      final report = _calculate(
        ids: const {1, 2},
        lists: [_list(1, isDefault: true), _list(2)],
        selectedListId: 2,
        rows: {
          1: [
            _row(1, price: '5', margin: '-1'),
            _row(2, price: '5', margin: '10'),
          ],
          2: [
            _row(1, price: '6', margin: '10'),
            _row(2, price: '6', margin: '-2'),
          ],
        },
      );

      expect(report.belowCostCount, 1);
      expect(report.priceListRows.map((row) => row.belowCostCount), [1, 1]);
    });

    test(
      'uses available per-variant cost fields across lists without counting twice',
      () {
        final report = _calculate(
          ids: const {1},
          lists: [_list(1, isDefault: true), _list(2)],
          selectedListId: 2,
          rows: {
            1: [
              _row(
                1,
                price: '5',
                averageCost: null,
                lastCost: null,
                margin: null,
              ),
            ],
            2: [
              _row(
                1,
                price: '6',
                averageCost: '3',
                lastCost: '2',
                margin: '-1',
              ),
            ],
          },
          costCurrencyId: 1,
        );

        expect(report.missingCostCount, 0);
        expect(
          report.averageCostGroups.single.money.amount,
          Decimal.parse('3'),
        );
        expect(
          report.lastPurchaseCostGroups.single.money.amount,
          Decimal.parse('2'),
        );
        expect(report.belowCostCount, 1);
      },
    );

    test(
      'counts active variants missing a row in a price list as missing price',
      () {
        final report = _calculate(
          ids: const {1, 2},
          lists: [_list(1)],
          rows: {
            1: [_row(1, price: '5')],
          },
        );

        expect(report.priceListRows.single.missingCount, 1);
        expect(report.costsAvailable, isFalse);
        expect(report.missingCostCount, isNull);
      },
    );

    test(
      'keeps complete cost data when one list fails but another covers all variants',
      () {
        final report = _calculate(
          ids: const {1, 2},
          lists: [_list(1, isDefault: true), _list(2)],
          selectedListId: 2,
          failures: const {1},
          costCurrencyId: 1,
          rows: {
            2: [
              _row(1, price: '5', averageCost: '3', lastCost: '2'),
              _row(2, price: '6', averageCost: null, lastCost: '4'),
            ],
          },
        );

        expect(
          report.priceListRows.first.kind,
          PriceListUniformityKind.loadFailed,
        );
        expect(report.costsAvailable, isTrue);
        expect(report.missingCostCount, 0);
        expect(
          report.averageCostGroups.single.money.amount,
          Decimal.parse('3'),
        );
      },
    );

    test('does not fall back to inactive rows when active rows are absent', () {
      final report = _calculate(
        ids: const {},
        lists: [_list(1)],
        rows: {
          1: [_row(1, price: '99', active: false)],
        },
      );

      final summary = report.priceListRows.single;
      expect(summary.groups, isEmpty);
      expect(summary.missingCount, 0);
      expect(summary.kind, PriceListUniformityKind.unified);
    });

    test('marks a failed list unavailable instead of treating it as zero', () {
      final report = _calculate(
        ids: const {1},
        lists: [_list(1)],
        selectedListId: 1,
        rows: const {},
        failures: const {1},
      );

      expect(
        report.priceListRows.single.kind,
        PriceListUniformityKind.loadFailed,
      );
      expect(report.noRateCount, isNull);
      expect(report.attentionAvailable, isFalse);
      expect(report.priceAlertsAvailable, isFalse);
    });

    test(
      'groups average and last purchase costs independently in base currency',
      () {
        final report = _calculate(
          ids: const {1, 2},
          lists: [_list(1)],
          rows: {
            1: [
              _row(
                1,
                price: '5',
                averageCost: '3',
                lastCost: '2',
                margin: '20',
              ),
              _row(
                2,
                price: '5',
                averageCost: '4',
                lastCost: '3',
                margin: '30',
              ),
            ],
          },
          costCurrencyId: 1,
        );

        expect(report.costsAvailable, isTrue);
        expect(
          report.averageCostGroups.map((group) => group.money.amount).toSet(),
          {Decimal.parse('3'), Decimal.parse('4')},
        );
        expect(
          report.lastPurchaseCostGroups
              .map((group) => group.money.amount)
              .toSet(),
          {Decimal.parse('2'), Decimal.parse('3')},
        );
        expect(report.marginMinimum, Decimal.parse('20'));
        expect(report.marginMaximum, Decimal.parse('30'));
        expect(report.marginDistinctValueCount, 2);
      },
    );

    test('uses the selected list for rules and price alerts only', () {
      final report = SalesUnitsSummaryCalculator.compute(
        source: SalesUnitsSummaryRead(
          priceLists: [_list(1), _list(2)],
          pricesByPriceList: {
            1: [_row(1, price: '5')],
            2: [_row(2, price: '6', winningRuleId: 9)],
          },
          activePersistedVariantIds: const {1, 2},
          selectedPriceListId: 2,
          applicableRules: const [
            ProductApplicableRule(
              ruleId: 9,
              ruleName: 'Wholesale markup',
              method: 'markup',
              percentage: '20',
              priority: 1,
              rank: 1,
              isWinning: true,
              scopeType: 'product',
            ),
          ],
          priceAlerts: const [
            ProductPriceAlert(
              priceListId: 1,
              variantId: 1,
              alertType: 'margin',
              status: 'warning',
            ),
            ProductPriceAlert(
              priceListId: 2,
              variantId: 2,
              alertType: 'margin',
              status: 'warning',
            ),
            ProductPriceAlert(
              priceListId: 2,
              variantId: 2,
              alertType: 'floor',
              status: 'warning',
            ),
          ],
        ),
        canViewCatalog: true,
        canViewCosts: true,
        canViewPricing: true,
      );

      expect(report.rules?.priceListName, 'List 2');
      expect(report.rules?.appliedVariantCount, 1);
      expect(report.priceAlertCount, 1);
    });

    test('calculates margin only from the selected price list', () {
      final report = _calculate(
        ids: const {1, 2},
        lists: [_list(1, isDefault: true), _list(2)],
        selectedListId: 2,
        costCurrencyId: 1,
        rows: {
          1: [
            _row(1, price: '5', margin: '-10'),
            _row(2, price: '5', margin: '-20'),
          ],
          2: [
            _row(1, price: '8', margin: '20'),
            _row(2, price: '9', margin: '30'),
          ],
        },
      );

      expect(report.marginPriceListName, 'List 2');
      expect(report.marginAvailable, isTrue);
      expect(report.marginMinimum, Decimal.parse('20'));
      expect(report.marginMaximum, Decimal.parse('30'));
      expect(report.marginMissingCount, 0);
    });

    test(
      'hides cost and margin values when base currency metadata is unavailable',
      () {
        final report = _calculate(
          ids: const {1},
          lists: [_list(1)],
          rows: {
            1: [
              _row(
                1,
                price: '5',
                averageCost: '3',
                lastCost: '2',
                margin: '20',
              ),
            ],
          },
        );

        expect(report.costsAvailable, isFalse);
        expect(report.averageCostGroups, isEmpty);
        expect(report.lastPurchaseCostGroups, isEmpty);
        expect(report.marginMinimum, isNull);
        expect(report.marginMaximum, isNull);
      },
    );

    test('does not expose cost issue counts without costs.view', () {
      final report = _calculate(
        ids: const {1},
        lists: [_list(1)],
        rows: {
          1: [
            _row(
              1,
              price: '5',
              averageCost: null,
              lastCost: null,
              margin: '-1',
            ),
          ],
        },
        canViewCosts: false,
      );

      expect(report.missingCostCount, isNull);
      expect(report.belowCostCount, isNull);
      expect(report.costsAvailable, isFalse);
    });

    test(
      'deduplicates quantity across lists and separates different units',
      () {
        final report = _calculate(
          ids: const {1, 2, 3},
          lists: [_list(1), _list(2)],
          selectedListId: 1,
          rows: {
            1: [
              _row(1, price: '5', quantity: '5'),
              _row(2, price: '5', quantity: '7'),
              _row(3, price: '5', quantity: '0'),
            ],
            2: [
              _row(1, price: '6', quantity: '5'),
              _row(2, price: '6', quantity: '7'),
              _row(3, price: '6', quantity: '0'),
            ],
          },
          variants: const [
            SalesUnitsVariantRead(id: 1, sku: 'A', unitId: 10),
            SalesUnitsVariantRead(id: 2, sku: 'B', unitId: 10),
            SalesUnitsVariantRead(id: 3, sku: 'C', unitId: 20),
          ],
          units: const [
            SalesUnitsUnitRead(id: 10, name: 'Piece', symbol: 'pc'),
            SalesUnitsUnitRead(id: 20, name: 'Box'),
          ],
        );

        final quantities = report.quantitySummaries;
        expect(quantities, hasLength(2));
        final pieces = quantities.singleWhere(
          (item) => item.unitLabel == 'Piece (pc)',
        );
        final boxes = quantities.singleWhere((item) => item.unitLabel == 'Box');
        expect(pieces.total, Decimal.parse('12'));
        expect(boxes.total, Decimal.zero);
        expect(boxes.outOfStockCount, 1);
      },
    );

    test(
      'does not aggregate quantity when a persisted variant has no known unit',
      () {
        final report = _calculate(
          ids: const {1, 2},
          lists: [_list(1)],
          selectedListId: 1,
          rows: {
            1: [
              _row(1, price: '5', quantity: '4'),
              _row(2, price: '5', quantity: '8'),
            ],
          },
          variants: const [
            SalesUnitsVariantRead(id: 1, sku: 'A', unitId: 10),
            SalesUnitsVariantRead(id: 2, sku: 'B'),
          ],
          units: const [SalesUnitsUnitRead(id: 10, name: 'Piece')],
        );

        expect(report.quantitiesAvailable, isFalse);
        expect(report.quantitySummaries, isEmpty);
      },
    );

    test(
      'does not claim quantity or barcode coverage for unsaved active variants',
      () {
        final report = _calculate(
          ids: const {},
          lists: [_list(1)],
          rows: const {1: []},
          variants: const [
            SalesUnitsVariantRead(tempId: 'draft-1', sku: 'DRAFT'),
          ],
        );

        expect(report.activeVariantCount, 1);
        expect(report.unpersistedActiveVariantCount, 1);
        expect(report.attentionAvailable, isFalse);
        expect(report.barcodeTotalCount, isNull);
        expect(report.quantitiesAvailable, isFalse);
      },
    );

    test(
      'does not publish partial quantity totals when a value is missing',
      () {
        final report = _calculate(
          ids: const {1, 2},
          lists: [_list(1)],
          selectedListId: 1,
          rows: {
            1: [
              _row(1, price: '5', quantity: '4'),
              _row(2, price: '5', quantity: null),
            ],
          },
          variants: const [
            SalesUnitsVariantRead(id: 1, sku: 'A', unitId: 10),
            SalesUnitsVariantRead(id: 2, sku: 'B', unitId: 10),
          ],
          units: const [SalesUnitsUnitRead(id: 10, name: 'Piece')],
        );

        final quantity = report.quantitySummaries.single;
        expect(quantity.complete, isFalse);
        expect(quantity.minimum, isNull);
        expect(quantity.maximum, isNull);
        expect(quantity.outOfStockCount, 0);
      },
    );
  });
}

SalesUnitsSummaryReport _calculate({
  required Set<int> ids,
  required List<ProductPricingPriceList> lists,
  required Map<int, List<ProductVariantPricing>> rows,
  int? selectedListId,
  Set<int> failures = const {},
  List<SalesUnitsVariantRead> variants = const [],
  List<SalesUnitsUnitRead> units = const [],
  bool canViewCosts = true,
  int? costCurrencyId,
}) => SalesUnitsSummaryCalculator.compute(
  source: SalesUnitsSummaryRead(
    priceLists: lists,
    pricesByPriceList: rows,
    priceListLoadFailures: failures,
    activePersistedVariantIds: ids,
    activeVariants: variants,
    units: units,
    selectedPriceListId: selectedListId,
    costCurrencyId: costCurrencyId,
    priceAlerts: const [],
  ),
  canViewCatalog: true,
  canViewCosts: canViewCosts,
  canViewPricing: true,
);

ProductPricingPriceList _list(int id, {bool isDefault = false}) =>
    ProductPricingPriceList(
      id: id,
      name: 'List $id',
      currencyId: 1,
      currencyCode: 'USD',
      currencyName: 'US Dollar',
      priceType: 'retail',
      isDefault: isDefault,
      isActive: true,
    );

ProductVariantPricing _row(
  int id, {
  required String? price,
  int currencyId = 1,
  bool active = true,
  String source = 'MANUAL',
  String? averageCost = '3',
  String? lastCost = '3',
  String? margin,
  String? quantity = '1',
  String color = 'Red',
  String size = 'S',
  int? winningRuleId,
}) => ProductVariantPricing(
  variantId: id,
  sku: 'SKU-$id',
  colorName: color,
  sizeName: size,
  isActive: active,
  quantityOnHand: quantity,
  hasFuturePrice: false,
  effectivePrice: price,
  effectiveCurrencyId: currencyId,
  priceSource: source,
  averageCost: averageCost,
  lastPurchaseCost: lastCost,
  profitMargin: margin,
  winningRuleId: winningRuleId,
);
