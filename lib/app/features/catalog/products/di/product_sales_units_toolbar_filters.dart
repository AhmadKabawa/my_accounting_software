import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variants_section_state.dart';

/// One dropdown per filter. Each one listens to the controller itself, so it
/// stays current inside the phone filter sheet too.
abstract final class ProductSalesUnitsToolbarFilters {
  static List<Widget> build(
    SalesUnitsViewController controller,
    VariantsSectionState? variants,
    bool canViewCosts,
  ) {
    Widget filter<T extends Object>({
      required String id,
      required AppKey labelKey,
      required List<T> options,
      required String Function(BuildContext context, T option) label,
      required T? Function(SalesUnitsQuery query) value,
      required ValueChanged<T?> onChanged,
    }) => AnimatedBuilder(
      key: ValueKey('sales-units-filter-$id'),
      animation: controller,
      builder: (context, _) => SearchableDropdown<T>(
        options: options,
        labelKey: labelKey,
        optionLabel: (option) => label(context, option),
        value: value(controller.state.query),
        mode: SearchableDropdownMode.panel,
        onChanged: onChanged,
      ),
    );

    String tr(BuildContext context, AppKey key) => key.tr(context: context);
    final colors = <String, String>{
      if (variants != null)
        for (final color in variants.colors) color.key: color.name,
    };
    final sizes = <int, String>{
      if (variants != null)
        for (final size in variants.sizes) size.id: size.name,
    };

    return [
      if (colors.isNotEmpty)
        filter<String>(
          id: 'color',
          labelKey: SalesUnitsKeys.filterColor,
          options: colors.keys.toList(growable: false),
          label: (_, key) => colors[key] ?? key,
          value: (query) => query.colorKey,
          onChanged: controller.setColorFilter,
        ),
      if (sizes.isNotEmpty)
        filter<int>(
          id: 'size',
          labelKey: SalesUnitsKeys.filterSize,
          options: sizes.keys.toList(growable: false),
          label: (_, id) => sizes[id] ?? '$id',
          value: (query) => query.sizeId,
          onChanged: controller.setSizeFilter,
        ),
      filter<SalesUnitsStatusFilter>(
        id: 'status',
        labelKey: SalesUnitsKeys.filterStatus,
        options: const [
          SalesUnitsStatusFilter.active,
          SalesUnitsStatusFilter.inactive,
        ],
        label: (context, option) => tr(
          context,
          option == SalesUnitsStatusFilter.active
              ? SalesUnitsKeys.statusActive
              : SalesUnitsKeys.statusInactive,
        ),
        value: (query) =>
            query.status == SalesUnitsStatusFilter.all ? null : query.status,
        onChanged: (value) =>
            controller.setStatusFilter(value ?? SalesUnitsStatusFilter.all),
      ),
      ...switch (controller.state.activeTab) {
        SalesUnitsTab.variants => [
          filter<SalesUnitsVariantRecordFilter>(
            id: 'record',
            labelKey: SalesUnitsKeys.filterRecordState,
            options: const [
              SalesUnitsVariantRecordFilter.draft,
              SalesUnitsVariantRecordFilter.saved,
            ],
            label: (context, option) => tr(
              context,
              option == SalesUnitsVariantRecordFilter.draft
                  ? SalesUnitsKeys.recordDraft
                  : SalesUnitsKeys.recordSaved,
            ),
            value: (query) =>
                query.variantRecord == SalesUnitsVariantRecordFilter.all
                ? null
                : query.variantRecord,
            onChanged: (value) => controller.setVariantRecordFilter(
              value ?? SalesUnitsVariantRecordFilter.all,
            ),
          ),
          filter<bool>(
            id: 'broken-reference',
            labelKey: SalesUnitsKeys.tabVariants,
            options: const [true],
            label: (context, _) => tr(context, SalesUnitsKeys.filterBrokenRef),
            value: (query) => query.brokenReferenceOnly ? true : null,
            onChanged: (value) =>
                controller.setBrokenReferenceOnly(value ?? false),
          ),
        ],
        SalesUnitsTab.price => [
          filter<SalesUnitsPriceSourceFilter>(
            id: 'price-source',
            labelKey: SalesUnitsKeys.filterPriceSource,
            options: const [
              SalesUnitsPriceSourceFilter.manual,
              SalesUnitsPriceSourceFilter.rule,
            ],
            label: (context, option) => tr(
              context,
              option == SalesUnitsPriceSourceFilter.manual
                  ? SalesUnitsKeys.sourceManual
                  : SalesUnitsKeys.sourceRule,
            ),
            value: (query) =>
                query.priceSource == SalesUnitsPriceSourceFilter.all
                ? null
                : query.priceSource,
            onChanged: (value) => controller.setPriceSourceFilter(
              value ?? SalesUnitsPriceSourceFilter.all,
            ),
          ),
          filter<SalesUnitsPriceIssueFilter>(
            id: 'price-issue',
            labelKey: SalesUnitsKeys.tabPrice,
            options: [
              SalesUnitsPriceIssueFilter.missingPrice,
              if (canViewCosts) ...[
                SalesUnitsPriceIssueFilter.belowCost,
                SalesUnitsPriceIssueFilter.missingCost,
              ],
              SalesUnitsPriceIssueFilter.noRate,
              SalesUnitsPriceIssueFilter.priceAlerts,
            ],
            label: (context, option) => tr(context, switch (option) {
              SalesUnitsPriceIssueFilter.all ||
              SalesUnitsPriceIssueFilter.missingPrice =>
                SalesUnitsKeys.filterMissingPrice,
              SalesUnitsPriceIssueFilter.belowCost =>
                SalesUnitsKeys.filterBelowCost,
              SalesUnitsPriceIssueFilter.missingCost =>
                SalesUnitsKeys.filterMissingCost,
              SalesUnitsPriceIssueFilter.noRate => SalesUnitsKeys.filterNoRate,
              SalesUnitsPriceIssueFilter.priceAlerts =>
                SalesUnitsKeys.filterPriceAlerts,
            }),
            value: (query) => query.priceIssue == SalesUnitsPriceIssueFilter.all
                ? null
                : query.priceIssue,
            onChanged: (value) => controller.setPriceIssueFilter(
              value ?? SalesUnitsPriceIssueFilter.all,
            ),
          ),
        ],
        SalesUnitsTab.barcode => [
          filter<SalesUnitsBarcodePresenceFilter>(
            id: 'barcode-presence',
            labelKey: SalesUnitsKeys.tabBarcode,
            options: const [SalesUnitsBarcodePresenceFilter.missingOnly],
            label: (context, _) => tr(context, SalesUnitsKeys.filterNoBarcode),
            value: (query) =>
                query.barcodePresence == SalesUnitsBarcodePresenceFilter.all
                ? null
                : query.barcodePresence,
            onChanged: (value) => controller.setBarcodePresenceFilter(
              value ?? SalesUnitsBarcodePresenceFilter.all,
            ),
          ),
          filter<SalesUnitsBarcodeSourceFilter>(
            id: 'barcode-source',
            labelKey: SalesUnitsKeys.filterBarcodeSource,
            options: const [
              SalesUnitsBarcodeSourceFilter.factory,
              SalesUnitsBarcodeSourceFilter.internal,
            ],
            label: (context, option) => tr(
              context,
              option == SalesUnitsBarcodeSourceFilter.factory
                  ? SalesUnitsKeys.sourceFactory
                  : SalesUnitsKeys.sourceInternal,
            ),
            value: (query) =>
                query.barcodeSource == SalesUnitsBarcodeSourceFilter.all
                ? null
                : query.barcodeSource,
            onChanged: (value) => controller.setBarcodeSourceFilter(
              value ?? SalesUnitsBarcodeSourceFilter.all,
            ),
          ),
        ],
        SalesUnitsTab.quantity => [
          filter<SalesUnitsQuantityFilter>(
            id: 'quantity',
            labelKey: SalesUnitsKeys.availableQtyColumn,
            options: const [
              SalesUnitsQuantityFilter.outOfStock,
              SalesUnitsQuantityFilter.inStock,
            ],
            label: (context, option) => tr(
              context,
              option == SalesUnitsQuantityFilter.outOfStock
                  ? SalesUnitsKeys.filterOutOfStock
                  : SalesUnitsKeys.filterInStock,
            ),
            value: (query) => query.quantity == SalesUnitsQuantityFilter.all
                ? null
                : query.quantity,
            onChanged: (value) => controller.setQuantityFilter(
              value ?? SalesUnitsQuantityFilter.all,
            ),
          ),
        ],
        SalesUnitsTab.print || SalesUnitsTab.summary => const <Widget>[],
      },
    ];
  }
}
