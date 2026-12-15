import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_column_set.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_control_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_identity_column.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_table_row.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_tab_spec.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/localization/variants_keys.dart';


SalesUnitsTabSpec<SalesUnitsTableRow<ProductVariantPricing>>
    buildPriceSalesUnitsTabSpec({required bool canManage}) =>
        SalesUnitsTabSpec(
          tab: SalesUnitsTab.price,
          titleKey: SalesUnitsKeys.tabPrice,
          columns: buildPriceSalesUnitsColumnSet(),
          viewModeControl: const SalesUnitsControlState.disabled(
            SalesUnitsKeys.controlUnavailable,
          ),
          generateControl: const SalesUnitsControlState.disabled(
            SalesUnitsKeys.controlUnavailable,
          ),
          primaryActionControl: canManage
              ? const SalesUnitsControlState.enabled()
              : const SalesUnitsControlState.disabled(
                  SalesUnitsKeys.controlUnavailable,
                ),
          primaryActionLabelKey: SalesUnitsKeys.completePrices,
        );

/// Temporary read-only price columns for the P1 handoff. Pricing behavior
/// remains owned by ProductPricingCubit and its existing dialogs/actions.
SalesUnitsColumnSet<SalesUnitsTableRow<ProductVariantPricing>>
    buildPriceSalesUnitsColumnSet() =>
        SalesUnitsColumnSet(
          identityColumn: salesUnitsIdentityColumn<ProductVariantPricing>(),
          columns: [
            SalesUnitsColumn(
              id: 'price',
              titleKey: SalesUnitsKeys.sortPrice,
              width: 2,
              controlStateForRow: (row) => row.isDraft
                  ? const SalesUnitsControlState.disabled(
                      SalesUnitsKeys.bulkSkipDraftRequiresSave,
                    )
                  : const SalesUnitsControlState.enabled(),
              displayCellBuilder: (context, row) => AppText.raw(
                row.data?.effectivePrice ?? '—',
                type: AppTextType.bodySmall,
              ),
            ),
            SalesUnitsColumn(
              id: 'source',
              titleKey: SalesUnitsKeys.filterPriceSource,
              width: 2,
              controlStateForRow: (_) => const SalesUnitsControlState.enabled(),
              displayCellBuilder: (context, row) => AppText.raw(
                row.data?.priceSource ?? '—',
                type: AppTextType.bodySmall,
              ),
            ),
            SalesUnitsColumn(
              id: 'cost',
              titleKey: SalesUnitsKeys.sortCost,
              width: 2,
              controlStateForRow: (row) => row.isDraft
                  ? const SalesUnitsControlState.disabled(
                      SalesUnitsKeys.bulkSkipDraftRequiresSave,
                    )
                  : const SalesUnitsControlState.enabled(),
              displayCellBuilder: (context, row) => AppText.raw(
                row.data?.lastPurchaseCost ?? '—',
                type: AppTextType.bodySmall,
              ),
            ),
          ],
        );
