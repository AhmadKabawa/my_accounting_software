import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_text_styles.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_column_set.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_column_widths.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_control_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_identity_column.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_tab_spec.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_table_row.dart';

SalesUnitsTabSpec<SalesUnitsTableRow<Object>> buildPriceSalesUnitsTabSpec({
  required bool canManage,
  required bool canViewCosts,
}) => SalesUnitsTabSpec(
  tab: SalesUnitsTab.price,
  titleKey: SalesUnitsKeys.tabPrice,
  columns: buildPriceSalesUnitsColumnSet(canViewCosts: canViewCosts),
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
SalesUnitsColumnSet<SalesUnitsTableRow<Object>> buildPriceSalesUnitsColumnSet({
  required bool canViewCosts,
}) => SalesUnitsColumnSet(
  identityColumn: salesUnitsIdentityColumn<Object>(),
  columns: [
    SalesUnitsColumn(
      id: 'price',
      titleKey: SalesUnitsKeys.sortPrice,
      width: SalesUnitsColumnWidths.compact,
      controlStateForRow: (row) => row.isDraft
          ? const SalesUnitsControlState.disabled(
              SalesUnitsKeys.bulkSkipDraftRequiresSave,
            )
          : const SalesUnitsControlState.enabled(),
      displayCellBuilder: (context, row) => AppText.raw(
        row.price ?? SalesUnitsKeys.valueUnavailable.tr(context: context),
        style: salesUnitsNumberStyle(context),
      ),
    ),
    SalesUnitsColumn(
      id: 'source',
      priority: DataTableColumnPriority.hiddenOnMobile,
      titleKey: SalesUnitsKeys.priceSourceColumn,
      width: SalesUnitsColumnWidths.compact,
      controlStateForRow: (_) => const SalesUnitsControlState.enabled(),
      displayCellBuilder: (context, row) => AppText.raw(
        row.priceSource ?? SalesUnitsKeys.valueUnavailable.tr(context: context),
        type: SalesUnitsTextStyles.description,
      ),
    ),
    if (canViewCosts)
      SalesUnitsColumn(
        id: 'cost',
        priority: DataTableColumnPriority.hiddenOnMobile,
        titleKey: SalesUnitsKeys.costColumn,
        width: SalesUnitsColumnWidths.compact,
        controlStateForRow: (row) => row.isDraft
            ? const SalesUnitsControlState.disabled(
                SalesUnitsKeys.bulkSkipDraftRequiresSave,
              )
            : const SalesUnitsControlState.enabled(),
        displayCellBuilder: (context, row) => AppText.raw(
          row.cost ?? SalesUnitsKeys.valueUnavailable.tr(context: context),
          style: salesUnitsNumberStyle(context),
        ),
      ),
  ],
);
