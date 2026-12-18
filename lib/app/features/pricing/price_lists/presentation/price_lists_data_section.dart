import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_status_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/pricing/price_lists/domain/price_list.dart';
import 'package:accounting_software/app/features/pricing/price_lists/domain/price_list_query.dart';
import 'package:accounting_software/app/features/pricing/price_lists/presentation/price_list_list_cubit.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';

Widget buildPriceListsDataSection(
  CrudDataContext<PriceList, PriceListQuery, PriceListListCubit> data,
) => CrudDataSection<PriceList, PriceListQuery, PriceListListCubit>(
  data: data,
  columns: [
    DataTableColumn(
      labelKey: PricingKeys.entityName,
      sortKey: 'name',
      priority: DataTableColumnPriority.primary,
      cellBuilder: (_, row) => AppText.raw(row.name),
    ),
    DataTableColumn(
      labelKey: PricingKeys.code,
      sortKey: 'code',
      priority: DataTableColumnPriority.secondary,
      cellBuilder: (_, row) => AppText.raw(row.code),
    ),
    DataTableColumn(
      labelKey: PricingKeys.baseCurrency,
      priority: DataTableColumnPriority.secondary,
      cellBuilder: (_, row) => AppText.raw(row.currencyCode),
    ),
    DataTableColumn(
      labelKey: PricingKeys.type,
      sortKey: 'price_type',
      priority: DataTableColumnPriority.secondary,
      cellBuilder: (context, row) => AppText(_typeKey(row.priceType)),
    ),
    DataTableColumn(
      labelKey: PricingKeys.defaultList,
      priority: DataTableColumnPriority.secondary,
      cellBuilder: (_, row) => row.isDefault
          ? const AppText(PricingKeys.defaultList)
          : const AppText(PricingKeys.notAvailable),
    ),
  ],
  labels: const CrudLabels(
    edit: PricingKeys.edit,
    activate: PricingKeys.activate,
    deactivate: PricingKeys.deactivate,
    deactivateConfirmationTitle: PricingKeys.deactivateTitle,
    deactivateConfirmationMessage: PricingKeys.deactivateMessage,
  ),
  statusColumn: CrudStatusColumnConfig<PriceList>(
    labelKey: PricingKeys.status,
    isActive: (row) => row.isActive,
    canToggleStatus: (row) => row.mergedIntoId == null && !row.isDefault,
    badgeBuilder: (_, row) => row.mergedIntoId != null
        ? const AppBadge(label: PricingKeys.merged, tone: AppBadgeTone.neutral)
        : AppStatusBadge(
            isActive: row.isActive,
            activeLabel: PricingKeys.active,
            inactiveLabel: PricingKeys.inactive,
          ),
  ),
  extraRowActions: (context, row) => [
    if (data.showRowActions &&
        row.mergedIntoId == null &&
        !row.isDefault &&
        row.isActive)
      AppRowAction(
        icon: AppIcons.star,
        labelKey: PricingKeys.setDefault,
        onPressed: () => data.cubit.setDefault(row),
      ),
  ],
  cardBuilder: (_, row) => _card(row),
  gridBuilder: (_, row) => _card(row),
  icon: AppIcons.sale,
  emptyTitleKey: PricingKeys.listEmpty,
  emptyDescriptionKey: PricingKeys.listEmptyDescription,
  noResultsTitleKey: PricingKeys.noResults,
  noResultsDescriptionKey: PricingKeys.noResultsDescription,
);

AppKey _typeKey(String value) => switch (value) {
  'retail' => PricingKeys.retail,
  'wholesale' => PricingKeys.wholesale,
  _ => PricingKeys.special,
};

Widget _card(PriceList row) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    AppText.raw(row.name),
    AppText.raw(row.code),
    const AppText(PricingKeys.baseCurrency),
    AppText.raw(row.currencyCode),
    AppText(_typeKey(row.priceType)),
    if (row.mergedIntoId != null)
      const AppBadge(label: PricingKeys.merged, tone: AppBadgeTone.neutral),
    if (row.isDefault) const AppText(PricingKeys.defaultList),
    if (row.mergedIntoId == null)
      AppStatusBadge(
        isActive: row.isActive,
        activeLabel: PricingKeys.active,
        inactiveLabel: PricingKeys.inactive,
      ),
  ],
);
