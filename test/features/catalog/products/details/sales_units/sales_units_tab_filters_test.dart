import 'package:flutter/material.dart';
import '../../../../../helpers/localized_app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/features/catalog/products/di/product_sales_units_toolbar_support.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/product_barcode_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/filters/sales_units_barcode_filters.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_pricing_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_price_filters.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variant_draft.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variants_section_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/filters/sales_units_variant_filters.dart';

void main() {
  setUpAll(() => useTranslations(const Locale('en')));
  group('SalesUnitsPriceFilters', () {
    const missingPrice = ProductVariantPricing(
      variantId: 1,
      sku: 'SKU-MISSING',
      isActive: true,
      quantityOnHand: '0',
      hasFuturePrice: false,
      priceSource: 'NONE',
      averageCost: '5',
    );
    const noRate = ProductVariantPricing(
      variantId: 2,
      sku: 'SKU-NO-RATE',
      isActive: true,
      quantityOnHand: '0',
      hasFuturePrice: false,
      priceSource: 'NO_RATE',
      averageCost: '5',
    );
    const belowCost = ProductVariantPricing(
      variantId: 3,
      sku: 'SKU-BELOW',
      isActive: true,
      quantityOnHand: '0',
      hasFuturePrice: false,
      priceSource: 'MANUAL',
      effectivePrice: '3',
      averageCost: '5',
      profitMargin: '-40',
    );
    const manual = ProductVariantPricing(
      variantId: 4,
      sku: 'SKU-MANUAL',
      isActive: true,
      quantityOnHand: '0',
      hasFuturePrice: false,
      priceSource: 'MANUAL',
      effectivePrice: '10',
      averageCost: '5',
      profitMargin: '50',
    );
    const rows = [missingPrice, noRate, belowCost, manual];

    test('distinguishes missing price, missing rate and cost issues', () {
      expect(
        SalesUnitsPriceFilters.applyRows(
          rows,
          query: const SalesUnitsQuery(
            priceIssue: SalesUnitsPriceIssueFilter.missingPrice,
          ),
          canViewCosts: true,
        ).map((row) => row.sku),
        ['SKU-MISSING'],
      );
      expect(
        SalesUnitsPriceFilters.applyRows(
          rows,
          query: const SalesUnitsQuery(
            priceIssue: SalesUnitsPriceIssueFilter.noRate,
          ),
          canViewCosts: true,
        ).map((row) => row.sku),
        ['SKU-NO-RATE'],
      );
      expect(
        SalesUnitsPriceFilters.applyRows(
          rows,
          query: const SalesUnitsQuery(
            priceIssue: SalesUnitsPriceIssueFilter.belowCost,
          ),
          canViewCosts: true,
        ).map((row) => row.sku),
        ['SKU-BELOW'],
      );
      expect(
        SalesUnitsPriceFilters.applyRows(
          rows,
          query: const SalesUnitsQuery(
            priceIssue: SalesUnitsPriceIssueFilter.missingCost,
          ),
          canViewCosts: true,
        ),
        isEmpty,
      );
    });

    test('hides cost-based filters without costs.view', () {
      expect(
        SalesUnitsPriceFilters.applyRows(
          rows,
          query: const SalesUnitsQuery(
            priceIssue: SalesUnitsPriceIssueFilter.belowCost,
          ),
          canViewCosts: false,
        ),
        isEmpty,
      );
    });
  });

  group('SalesUnitsBarcodeFilters', () {
    const factory = ProductBarcodeVariant(
      id: 1,
      sku: 'SKU-FACTORY',
      productColorId: 1,
      sizeId: 10,
      colorName: 'Red',
      sizeName: 'S',
      isActive: true,
    );
    const internal = ProductBarcodeVariant(
      id: 2,
      sku: 'SKU-INTERNAL',
      productColorId: 2,
      sizeId: 20,
      colorName: 'Blue',
      sizeName: 'M',
      isActive: true,
    );
    const missing = ProductBarcodeVariant(
      id: 3,
      sku: 'SKU-MISSING',
      productColorId: 1,
      sizeId: 10,
      colorName: 'Red',
      sizeName: 'S',
      isActive: false,
    );
    const entries = [
      ProductBarcodeEntry(
        id: 11,
        variantId: 1,
        barcode: '6291000000012',
        barcodeType: 'EAN13',
        source: 'factory',
        isPrimary: true,
        isActive: true,
      ),
      ProductBarcodeEntry(
        id: 12,
        variantId: 2,
        barcode: 'QR-002',
        barcodeType: 'QR',
        source: 'internal',
        isPrimary: false,
        isActive: true,
      ),
    ];

    test('filters missing primary, source, type and shared dimensions', () {
      const missingOnly = SalesUnitsQuery(
        barcodePresence: SalesUnitsBarcodePresenceFilter.missingOnly,
      );
      expect(
        SalesUnitsBarcodeFilters.matches(
          variant: factory,
          entries: entries,
          localSearch: '',
          query: missingOnly,
        ),
        isFalse,
      );
      expect(
        SalesUnitsBarcodeFilters.matches(
          variant: internal,
          entries: entries,
          localSearch: '',
          query: missingOnly,
        ),
        isTrue,
      );
      expect(
        SalesUnitsBarcodeFilters.matches(
          variant: missing,
          entries: entries,
          localSearch: '',
          query: missingOnly,
        ),
        isTrue,
      );
      expect(
        SalesUnitsBarcodeFilters.matches(
          variant: factory,
          entries: entries,
          localSearch: '',
          query: const SalesUnitsQuery(
            barcodeSource: SalesUnitsBarcodeSourceFilter.factory,
            barcodeType: 'EAN13',
            colorKey: 'id:1',
            sizeId: 10,
            status: SalesUnitsStatusFilter.active,
            search: '629100',
          ),
        ),
        isTrue,
      );
      expect(
        SalesUnitsBarcodeFilters.matches(
          variant: internal,
          entries: entries,
          localSearch: '',
          query: const SalesUnitsQuery(
            barcodeSource: SalesUnitsBarcodeSourceFilter.factory,
          ),
        ),
        isFalse,
      );
    });
  });

  group('SalesUnitsVariantFilters', () {
    const state = VariantsSectionState(
      colors: [
        VariantColorOption(key: 'id:1', id: 1, name: 'Red'),
        VariantColorOption(key: 'id:2', id: 2, name: 'Blue'),
      ],
      sizes: [
        VariantSizeOption(id: 10, name: 'S'),
        VariantSizeOption(id: 20, name: 'M'),
      ],
      rows: [
        VariantDraft(
          id: 1,
          productColorId: 1,
          sizeId: 10,
          sku: 'SKU-ACTIVE',
          isActive: true,
        ),
        VariantDraft(
          id: 2,
          productColorId: 2,
          sizeId: 20,
          sku: 'SKU-INACTIVE',
          isActive: false,
        ),
        VariantDraft(
          tempId: 'draft-1',
          productColorId: 1,
          sizeId: 10,
          sku: 'SKU-DRAFT',
          isActive: true,
        ),
        VariantDraft(
          id: 4,
          productColorId: 999,
          sizeId: 10,
          sku: 'SKU-BROKEN',
          isActive: true,
        ),
      ],
    );

    test(
      'applies status, color, size, record, search and broken-reference filters',
      () {
        expect(
          SalesUnitsVariantFilters.applyRows(
            state.rows,
            state,
            const SalesUnitsQuery(status: SalesUnitsStatusFilter.inactive),
          ).map((row) => row.sku),
          ['SKU-INACTIVE'],
        );
        expect(
          SalesUnitsVariantFilters.applyRows(
            state.rows,
            state,
            const SalesUnitsQuery(colorKey: 'id:1', sizeId: 10),
          ).map((row) => row.sku),
          ['SKU-ACTIVE', 'SKU-DRAFT'],
        );
        expect(
          SalesUnitsVariantFilters.applyRows(
            state.rows,
            state,
            const SalesUnitsQuery(
              variantRecord: SalesUnitsVariantRecordFilter.draft,
            ),
          ).map((row) => row.sku),
          ['SKU-DRAFT'],
        );
        expect(
          SalesUnitsVariantFilters.applyRows(
            state.rows,
            state,
            const SalesUnitsQuery(brokenReferenceOnly: true),
          ).map((row) => row.sku),
          ['SKU-BROKEN'],
        );
        expect(
          SalesUnitsVariantFilters.applyRows(
            state.rows,
            state,
            const SalesUnitsQuery(search: 'sku-inactive'),
          ).map((row) => row.sku),
          ['SKU-INACTIVE'],
        );
      },
    );
  });
  salesUnitsActiveFilterTests();
}

void salesUnitsActiveFilterTests() {
  testWidgets('exposes and removes tab-specific active filters', (
    tester,
  ) async {
    final controller = SalesUnitsViewController(
      initialTab: SalesUnitsTab.price,
    );
    controller
      ..setSearch('shirt')
      ..setPriceSourceFilter(SalesUnitsPriceSourceFilter.manual)
      ..setPriceIssueFilter(SalesUnitsPriceIssueFilter.missingPrice)
      ..setPriceListFilter({17});
    late List<FilterBarFilter> filters;
    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Builder(
          builder: (context) {
            filters = ProductSalesUnitsToolbarSupport.activeFilters(
              context,
              controller,
            );
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    expect(filters.map((filter) => filter.id).toList(), [
      'search',
      'priceListIds',
      'priceSource',
      'priceIssue',
    ]);
    for (final filter in filters) {
      if (filter.id == 'priceSource') filter.onRemove();
    }
    expect(controller.state.query.priceSource, SalesUnitsPriceSourceFilter.all);
    expect(
      controller.state.query.priceIssue,
      SalesUnitsPriceIssueFilter.missingPrice,
    );
    controller.dispose();
  });
}
