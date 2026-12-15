import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/product_barcode_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_column_set.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_control_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_identity_column.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_table_row.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variant_draft.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variants_section_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variants_section_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/localization/variants_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/sales_units/product_color_rename_cell.dart';

abstract final class VariantsBarcodeQuantityColumnSets {
  static SalesUnitsColumnSet<SalesUnitsTableRow<VariantDraft>> variants({
    required VariantsSectionCubit cubit,
    required VariantsSectionState state,
  }) =>
      SalesUnitsColumnSet(
        identityColumn: salesUnitsIdentityColumn<VariantDraft>(),
        columns: [
          SalesUnitsColumn(
            id: 'colorName',
            titleKey: ProductVariantsKeys.productColorName,
            width: 2,
            controlStateForRow: (_) => const SalesUnitsControlState.enabled(),
            displayCellBuilder: (context, row) =>
                AppText.raw(row.colorName ?? '', type: AppTextType.bodySmall),
            editCellBuilder: (context, row) => ProductColorRenameCell(
              row: row,
              state: state,
              cubit: cubit,
            ),
          ),
          SalesUnitsColumn(
            id: 'variantName',
            titleKey: ProductVariantsKeys.variantName,
            width: 3,
            controlStateForRow: (_) => const SalesUnitsControlState.enabled(),
            displayCellBuilder: (context, row) =>
                AppText.raw(row.data?.variantName ?? '', type: AppTextType.bodySmall),
          ),
          SalesUnitsColumn(
            id: 'sku',
            titleKey: ProductVariantsKeys.manualSku,
            width: 2,
            controlStateForRow: (_) => const SalesUnitsControlState.enabled(),
            displayCellBuilder: (context, row) => Directionality(
              textDirection: TextDirection.ltr,
              child: AppText.raw(row.data?.sku ?? '', type: AppTextType.bodySmall),
            ),
          ),
          SalesUnitsColumn(
            id: 'default',
            titleKey: ProductVariantsKeys.defaultVariant,
            width: 1,
            controlStateForRow: (_) => const SalesUnitsControlState.enabled(),
            displayCellBuilder: (context, row) => AppText(
              row.data?.isDefault == true
                  ? ProductVariantsKeys.defaultVariant
                  : ProductVariantsKeys.notSelected,
              type: AppTextType.bodySmall,
            ),
          ),
        ],
      );

  static SalesUnitsColumnSet<SalesUnitsTableRow<ProductBarcodeVariant>> barcode() =>
      SalesUnitsColumnSet(
        identityColumn: salesUnitsIdentityColumn<ProductBarcodeVariant>(),
        columns: [
          SalesUnitsColumn(
            id: 'sku',
            titleKey: ProductVariantsKeys.manualSku,
            width: 2,
            controlStateForRow: (row) => row.isDraft
                ? const SalesUnitsControlState.disabled(SalesUnitsKeys.bulkSkipDraftRequiresSave)
                : const SalesUnitsControlState.enabled(),
            displayCellBuilder: (context, row) => Directionality(
              textDirection: TextDirection.ltr,
              child: AppText.raw(row.data?.sku ?? '', type: AppTextType.bodySmall),
            ),
          ),
          SalesUnitsColumn(
            id: 'status',
            titleKey: ProductVariantsKeys.activeVariant,
            width: 1,
            controlStateForRow: (_) => const SalesUnitsControlState.enabled(),
            displayCellBuilder: (context, row) => AppText(
              row.isActive
                  ? ProductVariantsKeys.activeVariant
                  : ProductVariantsKeys.inactiveVariant,
              type: AppTextType.bodySmall,
            ),
          ),
        ],
      );

  static SalesUnitsColumnSet<SalesUnitsTableRow<ProductVariantPricing>> quantity() =>
      SalesUnitsColumnSet(
        identityColumn: salesUnitsIdentityColumn<ProductVariantPricing>(),
        columns: [
          SalesUnitsColumn(
            id: 'quantity',
            titleKey: SalesUnitsKeys.availableQtyColumn,
            width: 2,
            controlStateForRow: (row) => row.isDraft
                ? const SalesUnitsControlState.disabled(SalesUnitsKeys.bulkSkipDraftRequiresSave)
                : const SalesUnitsControlState.enabled(),
            displayCellBuilder: (context, row) => AppText.raw(
              row.data?.quantityOnHand ?? '—',
              type: AppTextType.bodySmall,
            ),
          ),
          SalesUnitsColumn(
            id: 'sku',
            titleKey: ProductVariantsKeys.manualSku,
            width: 2,
            controlStateForRow: (_) => const SalesUnitsControlState.enabled(),
            displayCellBuilder: (context, row) => Directionality(
              textDirection: TextDirection.ltr,
              child: AppText.raw(row.data?.sku ?? '', type: AppTextType.bodySmall),
            ),
          ),
        ],
      );
}
