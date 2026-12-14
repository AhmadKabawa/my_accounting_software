import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variants_section_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_type_options.dart';

abstract final class ProductSalesUnitsToolbarFilters {
static Widget build(
  BuildContext context,
  SalesUnitsViewController controller,
  VariantsSectionState? variants,
  bool canViewCosts,
) {
  final query = controller.state.query;
  final controls = <Widget>[
    if (variants?.colors.isNotEmpty ?? false) ...[
      const AppText(SalesUnitsKeys.filterColor),
      AppChipSelect<String>(
        multiple: false,
        options: [
          for (final color in variants!.colors)
            AppChipOption(value: color.key, label: color.name),
        ],
        selected: query.colorKey == null ? {} : {query.colorKey!},
        onChanged: (selected) {
          if (selected.isEmpty) {
            controller.setColorFilter(null);
            return;
          }
          final color = variants!.colors.firstWhere(
            (option) => option.key == selected.first,
          );
          controller.setColorFilter(
            color.key,
            colorName: color.name,
          );
        },
      ),
    ],
    if (variants?.sizes.isNotEmpty ?? false) ...[
      const AppText(SalesUnitsKeys.filterSize),
      AppChipSelect<int>(
        multiple: false,
        options: [
          for (final size in variants!.sizes)
            AppChipOption(value: size.id, label: size.name),
        ],
        selected: query.sizeId == null ? {} : {query.sizeId!},
        onChanged: (selected) {
          if (selected.isEmpty) {
            controller.setSizeFilter(null);
            return;
          }
          final size = variants!.sizes.firstWhere(
            (option) => option.id == selected.first,
          );
          controller.setSizeFilter(
            size.id,
            sizeName: size.name,
          );
        },
      ),
    ],
    const AppText(SalesUnitsKeys.filterStatus),
    AppChipSelect<SalesUnitsStatusFilter>(
      multiple: false,
      options: [
        AppChipOption(
          value: SalesUnitsStatusFilter.active,
          label: SalesUnitsKeys.statusActive.tr(context: context),
        ),
        AppChipOption(
          value: SalesUnitsStatusFilter.inactive,
          label: SalesUnitsKeys.statusInactive.tr(context: context),
        ),
      ],
      selected: query.status == SalesUnitsStatusFilter.all
          ? {}
          : {query.status},
      onChanged: (selected) => controller.setStatusFilter(
        selected.isEmpty ? SalesUnitsStatusFilter.all : selected.first,
      ),
    ),
  ];
  switch (controller.state.activeTab) {
    case SalesUnitsTab.variants:
      controls.addAll([
        const AppText(SalesUnitsKeys.filterRecordState),
        AppChipSelect<SalesUnitsVariantRecordFilter>(
          multiple: false,
          options: [
            AppChipOption(
              value: SalesUnitsVariantRecordFilter.draft,
              label: SalesUnitsKeys.recordDraft.tr(context: context),
            ),
            AppChipOption(
              value: SalesUnitsVariantRecordFilter.saved,
              label: SalesUnitsKeys.recordSaved.tr(context: context),
            ),
          ],
          selected: query.variantRecord == SalesUnitsVariantRecordFilter.all
              ? {}
              : {query.variantRecord},
          onChanged: (selected) => controller.setVariantRecordFilter(
            selected.isEmpty
                ? SalesUnitsVariantRecordFilter.all
                : selected.first,
          ),
        ),
        AppChipSelect<bool>(
          multiple: false,
          options: [
            AppChipOption(
              value: true,
              label: SalesUnitsKeys.filterBrokenRef.tr(context: context),
            ),
          ],
          selected: query.brokenReferenceOnly ? {true} : {},
          onChanged: (selected) =>
              controller.setBrokenReferenceOnly(selected.contains(true)),
        ),
      ]);
    case SalesUnitsTab.price:
      controls.addAll([
        const AppText(SalesUnitsKeys.filterPriceSource),
        AppChipSelect<SalesUnitsPriceSourceFilter>(
          multiple: false,
          options: [
            AppChipOption(
              value: SalesUnitsPriceSourceFilter.manual,
              label: SalesUnitsKeys.sourceManual.tr(context: context),
            ),
            AppChipOption(
              value: SalesUnitsPriceSourceFilter.rule,
              label: SalesUnitsKeys.sourceRule.tr(context: context),
            ),
          ],
          selected: query.priceSource == SalesUnitsPriceSourceFilter.all
              ? {}
              : {query.priceSource},
          onChanged: (selected) => controller.setPriceSourceFilter(
            selected.isEmpty
                ? SalesUnitsPriceSourceFilter.all
                : selected.first,
          ),
        ),
        const AppText(SalesUnitsKeys.filterMissingPrice),
        AppChipSelect<SalesUnitsPriceIssueFilter>(
          multiple: false,
          options: [
            AppChipOption(
              value: SalesUnitsPriceIssueFilter.missingPrice,
              label: SalesUnitsKeys.filterMissingPrice.tr(context: context),
            ),
            if (canViewCosts) ...[
              AppChipOption(
                value: SalesUnitsPriceIssueFilter.belowCost,
                label: SalesUnitsKeys.filterBelowCost.tr(context: context),
              ),
              AppChipOption(
                value: SalesUnitsPriceIssueFilter.missingCost,
                label: SalesUnitsKeys.filterMissingCost.tr(context: context),
              ),
            ],
            AppChipOption(
              value: SalesUnitsPriceIssueFilter.noRate,
              label: SalesUnitsKeys.filterNoRate.tr(context: context),
            ),
          ],
          selected: query.priceIssue == SalesUnitsPriceIssueFilter.all
              ? {}
              : {query.priceIssue},
          onChanged: (selected) => controller.setPriceIssueFilter(
            selected.isEmpty
                ? SalesUnitsPriceIssueFilter.all
                : selected.first,
          ),
        ),
      ]);
    case SalesUnitsTab.barcode:
      controls.addAll([
        const AppText(SalesUnitsKeys.filterNoBarcode),
        AppChipSelect<SalesUnitsBarcodePresenceFilter>(
          multiple: false,
          options: [
            AppChipOption(
              value: SalesUnitsBarcodePresenceFilter.missingOnly,
              label: SalesUnitsKeys.filterNoBarcode.tr(context: context),
            ),
          ],
          selected: query.barcodePresence ==
                  SalesUnitsBarcodePresenceFilter.missingOnly
              ? {query.barcodePresence}
              : {},
          onChanged: (selected) => controller.setBarcodePresenceFilter(
            selected.isEmpty
                ? SalesUnitsBarcodePresenceFilter.all
                : selected.first,
          ),
        ),
        const AppText(SalesUnitsKeys.filterBarcodeSource),
        AppChipSelect<SalesUnitsBarcodeSourceFilter>(
          multiple: false,
          options: [
            AppChipOption(
              value: SalesUnitsBarcodeSourceFilter.factory,
              label: SalesUnitsKeys.sourceFactory.tr(context: context),
            ),
            AppChipOption(
              value: SalesUnitsBarcodeSourceFilter.internal,
              label: SalesUnitsKeys.sourceInternal.tr(context: context),
            ),
          ],
          selected: query.barcodeSource == SalesUnitsBarcodeSourceFilter.all
              ? {}
              : {query.barcodeSource},
          onChanged: (selected) => controller.setBarcodeSourceFilter(
            selected.isEmpty
                ? SalesUnitsBarcodeSourceFilter.all
                : selected.first,
          ),
        ),
        const AppText(SalesUnitsKeys.filterBarcodeEncoding),
        AppChipSelect<String>(
          multiple: false,
          options: [
            for (final type in productBarcodeTypeOptions)
              AppChipOption(value: type, label: type),
          ],
          selected: query.barcodeType == null ? {} : {query.barcodeType!},
          onChanged: (selected) => controller.setBarcodeTypeFilter(
            selected.isEmpty ? null : selected.first,
          ),
        ),
      ]);
    case SalesUnitsTab.quantity:
      controls.add(
        AppChipSelect<SalesUnitsQuantityFilter>(
          multiple: false,
          options: [
            AppChipOption(
              value: SalesUnitsQuantityFilter.outOfStock,
              label: SalesUnitsKeys.filterOutOfStock.tr(context: context),
            ),
            AppChipOption(
              value: SalesUnitsQuantityFilter.inStock,
              label: SalesUnitsKeys.filterInStock.tr(context: context),
            ),
          ],
          selected: query.quantity == SalesUnitsQuantityFilter.all
              ? {}
              : {query.quantity},
          onChanged: (selected) => controller.setQuantityFilter(
            selected.isEmpty
                ? SalesUnitsQuantityFilter.all
                : selected.first,
          ),
        ),
      );
    case SalesUnitsTab.summary:
      break;
  }
  return Wrap(
    spacing: context.ui.spacing.sm,
    runSpacing: context.ui.spacing.sm,
    children: controls,
  );
}
}
