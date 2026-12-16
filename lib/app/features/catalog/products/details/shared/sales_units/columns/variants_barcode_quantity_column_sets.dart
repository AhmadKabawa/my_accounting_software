import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_column_set.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_column_widths.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_control_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_identity_column.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_tab_spec.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_table_row.dart';

/// Temporary presentation-only columns for the parallel variants, barcode,
/// and quantity implementations. Owner-specific editors are injected through
/// callbacks; this shared file deliberately imports no sibling feature.
abstract final class VariantsBarcodeQuantityColumnSets {
  static SalesUnitsTabSpec<SalesUnitsTableRow<Object>> variantsSpec({
    required bool matrixAvailable,
    required bool canManage,
    Widget Function(BuildContext, SalesUnitsTableRow<Object>)? colorNameEditor,
  }) =>
      SalesUnitsTabSpec(
        tab: SalesUnitsTab.variants,
        titleKey: SalesUnitsKeys.tabVariants,
        columns: variants(
          canManage: canManage,
          colorNameEditor: colorNameEditor,
        ),
        viewModeControl: matrixAvailable
            ? const SalesUnitsControlState.enabled()
            : const SalesUnitsControlState.disabled(SalesUnitsKeys.matrixUnavailable),
        generateControl: matrixAvailable && canManage
            ? const SalesUnitsControlState.enabled()
            : const SalesUnitsControlState.disabled(SalesUnitsKeys.matrixUnavailable),
        primaryActionControl: canManage
            ? const SalesUnitsControlState.enabled()
            : const SalesUnitsControlState.disabled(SalesUnitsKeys.controlUnavailable),
        primaryActionLabelKey: SalesUnitsKeys.addNewVariant,
      );

  static SalesUnitsColumnSet<SalesUnitsTableRow<Object>> variants({
    required bool canManage,
    Widget Function(BuildContext, SalesUnitsTableRow<Object>)? colorNameEditor,
  }) =>
      SalesUnitsColumnSet(
        identityColumn: salesUnitsIdentityColumn<Object>(),
        columns: [
          SalesUnitsColumn(
            id: 'colorName',
            titleKey: SalesUnitsKeys.colorColumn,
            width: SalesUnitsColumnWidths.compact,
            controlStateForRow: (_) => canManage
                ? const SalesUnitsControlState.enabled()
                : const SalesUnitsControlState.disabled(SalesUnitsKeys.controlUnavailable),
            displayCellBuilder: (context, row) =>
                AppText.raw(row.colorName ?? '', type: AppTextType.bodySmall),
            editCellBuilder: colorNameEditor,
          ),
          SalesUnitsColumn(
            id: 'variantName',
            titleKey: SalesUnitsKeys.variantNameColumn,
            width: SalesUnitsColumnWidths.standard,
            controlStateForRow: (_) => const SalesUnitsControlState.enabled(),
            displayCellBuilder: (context, row) =>
                AppText.raw(row.variantName ?? '', type: AppTextType.bodySmall),
          ),
          SalesUnitsColumn(
            id: 'sku',
            titleKey: SalesUnitsKeys.skuColumn,
            width: SalesUnitsColumnWidths.compact,
            controlStateForRow: (_) => const SalesUnitsControlState.enabled(),
            displayCellBuilder: (context, row) => Directionality(
              textDirection: TextDirection.ltr,
              child: AppText.raw(row.sku ?? '', type: AppTextType.bodySmall),
            ),
          ),
          SalesUnitsColumn(
            id: 'size',
            titleKey: SalesUnitsKeys.sizeColumn,
            width: SalesUnitsColumnWidths.compact,
            controlStateForRow: (_) => const SalesUnitsControlState.enabled(),
            displayCellBuilder: (context, row) =>
                AppText.raw(row.sizeName ?? '', type: AppTextType.bodySmall),
          ),
          SalesUnitsColumn(
            id: 'unit',
            titleKey: SalesUnitsKeys.unitColumn,
            width: SalesUnitsColumnWidths.compact,
            controlStateForRow: (_) => const SalesUnitsControlState.enabled(),
            displayCellBuilder: (context, row) =>
                AppText.raw(row.unitName ?? '', type: AppTextType.bodySmall),
          ),
          SalesUnitsColumn(
            id: 'status',
            titleKey: SalesUnitsKeys.activeColumn,
            width: SalesUnitsColumnWidths.narrow,
            controlStateForRow: (_) => const SalesUnitsControlState.enabled(),
            displayCellBuilder: (context, row) => AppText(
              row.isActive ? SalesUnitsKeys.activeVariant : SalesUnitsKeys.inactiveVariant,
              type: AppTextType.bodySmall,
            ),
          ),
          SalesUnitsColumn(
            id: 'default',
            titleKey: SalesUnitsKeys.defaultColumn,
            width: SalesUnitsColumnWidths.narrow,
            controlStateForRow: (_) => const SalesUnitsControlState.enabled(),
            displayCellBuilder: (context, row) => row.isDefault
                ? const AppText(
                    SalesUnitsKeys.defaultColumn,
                    type: AppTextType.bodySmall,
                  )
                : const AppText.raw(
                    '—',
                    type: AppTextType.bodySmall,
                  ),
          ),
        ],
      );

  static SalesUnitsTabSpec<SalesUnitsTableRow<Object>> barcodeSpec({
    required bool canManage,
  }) =>
      SalesUnitsTabSpec(
        tab: SalesUnitsTab.barcode,
        titleKey: SalesUnitsKeys.tabBarcode,
        columns: barcode(),
        viewModeControl: const SalesUnitsControlState.disabled(SalesUnitsKeys.controlUnavailable),
        generateControl: const SalesUnitsControlState.disabled(SalesUnitsKeys.controlUnavailable),
        primaryActionControl: canManage
            ? const SalesUnitsControlState.enabled()
            : const SalesUnitsControlState.disabled(SalesUnitsKeys.controlUnavailable),
        primaryActionLabelKey: SalesUnitsKeys.generateInternalBarcode,
      );

  static SalesUnitsColumnSet<SalesUnitsTableRow<Object>> barcode() =>
      SalesUnitsColumnSet(
        identityColumn: salesUnitsIdentityColumn<Object>(),
        columns: [
          SalesUnitsColumn(
            id: 'sku',
            titleKey: SalesUnitsKeys.skuColumn,
            width: SalesUnitsColumnWidths.compact,
            controlStateForRow: (row) => row.isDraft
                ? const SalesUnitsControlState.disabled(SalesUnitsKeys.bulkSkipDraftRequiresSave)
                : const SalesUnitsControlState.enabled(),
            displayCellBuilder: (context, row) => Directionality(
              textDirection: TextDirection.ltr,
              child: AppText.raw(row.sku ?? '', type: AppTextType.bodySmall),
            ),
          ),
          SalesUnitsColumn(
            id: 'barcode',
            titleKey: SalesUnitsKeys.barcodeColumn,
            width: SalesUnitsColumnWidths.standard,
            controlStateForRow: (row) => row.isDraft
                ? const SalesUnitsControlState.disabled(SalesUnitsKeys.bulkSkipDraftRequiresSave)
                : const SalesUnitsControlState.enabled(),
            displayCellBuilder: (context, row) => Directionality(
              textDirection: TextDirection.ltr,
              child: AppText.raw(row.barcode ?? '', type: AppTextType.bodySmall),
            ),
          ),
          SalesUnitsColumn(
            id: 'status',
            titleKey: SalesUnitsKeys.activeColumn,
            width: SalesUnitsColumnWidths.narrow,
            controlStateForRow: (_) => const SalesUnitsControlState.enabled(),
            displayCellBuilder: (context, row) => AppText(
              row.isActive
                  ? SalesUnitsKeys.activeVariant
                  : SalesUnitsKeys.inactiveVariant,
              type: AppTextType.bodySmall,
            ),
          ),
        ],
      );

  static SalesUnitsTabSpec<SalesUnitsTableRow<Object>> quantitySpec() =>
      SalesUnitsTabSpec(
        tab: SalesUnitsTab.quantity,
        titleKey: SalesUnitsKeys.tabQuantity,
        columns: quantity(),
        viewModeControl: const SalesUnitsControlState.enabled(),
        generateControl: const SalesUnitsControlState.disabled(SalesUnitsKeys.readOnlyTabNotice),
        primaryActionControl: const SalesUnitsControlState.disabled(SalesUnitsKeys.readOnlyTabNotice),
        primaryActionLabelKey: SalesUnitsKeys.primaryActionQuantity,
      );

  static SalesUnitsColumnSet<SalesUnitsTableRow<Object>> quantity() =>
      SalesUnitsColumnSet(
        identityColumn: salesUnitsIdentityColumn<Object>(),
        columns: [
          SalesUnitsColumn(
            id: 'quantity',
            titleKey: SalesUnitsKeys.availableQtyColumn,
            width: SalesUnitsColumnWidths.compact,
            controlStateForRow: (row) => row.isDraft
                ? const SalesUnitsControlState.disabled(SalesUnitsKeys.bulkSkipDraftRequiresSave)
                : const SalesUnitsControlState.enabled(),
            displayCellBuilder: (context, row) => AppText.raw(
              row.quantity ?? '—',
              type: AppTextType.bodySmall,
            ),
          ),
          SalesUnitsColumn(
            id: 'sku',
            titleKey: SalesUnitsKeys.skuColumn,
            width: SalesUnitsColumnWidths.compact,
            controlStateForRow: (_) => const SalesUnitsControlState.enabled(),
            displayCellBuilder: (context, row) => Directionality(
              textDirection: TextDirection.ltr,
              child: AppText.raw(row.sku ?? '', type: AppTextType.bodySmall),
            ),
          ),
        ],
      );
}
