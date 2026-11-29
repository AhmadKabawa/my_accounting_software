import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_status_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/features/catalog/attributes/domain/entity/catalog_attribute.dart';
import 'package:accounting_software/app/features/catalog/attributes/domain/entity/attribute_list_query.dart';
import 'package:accounting_software/app/features/catalog/attributes/presentation/cubit/attributes_list/attributes_list_cubit.dart';
import 'package:accounting_software/app/features/catalog/attributes/presentation/localization/attributes_keys.dart';
import 'package:accounting_software/app/features/catalog/attributes/presentation/widgets/attributes_filter_bar.dart';

const _labels = CrudLabels(
  edit: AttributesKeys.edit,
  duplicate: AttributesKeys.duplicate,
  activate: AttributesKeys.activate,
  deactivate: AttributesKeys.deactivate,
  deactivateConfirmationTitle: AttributesKeys.deactivate,
  deactivateConfirmationMessage: AttributesKeys.confirmDeactivate,
);

AppKey _typeLabel(BuildContext context, AttributeDataType type) =>
    AttributesFilterBar.typeLabel(type);

Widget buildAttributesDataSection(
  CrudDataContext<CatalogAttribute, AttributeListQuery, AttributesListCubit>
  data,
) => CrudDataSection<
  CatalogAttribute,
  AttributeListQuery,
  AttributesListCubit
>(
  data: data,
  columns: [
    DataTableColumn(
      labelKey: AttributesKeys.attributeName,
      sortKey: 'name',
      priority: DataTableColumnPriority.primary,
      flex: 3,
      cellBuilder: (context, item) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText.raw(item.name),
          AppText.raw(item.code),
          Wrap(
            spacing: context.ui.spacing.xs,
            runSpacing: context.ui.spacing.xs,
            children: [
              if (item.isRequired)
                const AppBadge(
                  label: AttributesKeys.requiredBadge,
                  tone: AppBadgeTone.warning,
                  size: AppBadgeSize.small,
                ),
              if (item.isVariantOption)
                const AppBadge(
                  label: AttributesKeys.variantOptionBadge,
                  tone: AppBadgeTone.info,
                  size: AppBadgeSize.small,
                ),
            ],
          ),
        ],
      ),
    ),
    DataTableColumn(
      labelKey: AttributesKeys.dataType,
      sortKey: 'type',
      priority: DataTableColumnPriority.primary,
      cellBuilder: (context, item) =>
          AppText(_typeLabel(context, item.dataType)),
    ),
    DataTableColumn(
      labelKey: AttributesKeys.unitOrOptionSet,
      priority: DataTableColumnPriority.secondary,
      cellBuilder: (context, item) => AppText.raw(
        item.dataType == AttributeDataType.option
            ? item.optionSetName ??
                  AttributesKeys.unknown.tr(context: context)
            : item.unitName ?? AttributesKeys.unknown.tr(context: context),
      ),
    ),
    DataTableColumn(
      labelKey: AttributesKeys.filterable,
      priority: DataTableColumnPriority.secondary,
      cellBuilder: (_, item) => AppText(
        item.isFilterable
            ? AttributesKeys.filterableOn
            : AttributesKeys.notFilterable,
      ),
    ),
    DataTableColumn(
      labelKey: AttributesKeys.valueCount,
      sortKey: 'usage',
      numeric: true,
      priority: DataTableColumnPriority.secondary,
      cellBuilder: (context, item) => AppText.raw(
        item.valueCount?.toString() ??
            AttributesKeys.unknown.tr(context: context),
      ),
    ),
    DataTableColumn(
      labelKey: AttributesKeys.linkedProductTypes,
      numeric: true,
      priority: DataTableColumnPriority.secondary,
      cellBuilder: (context, item) => AppText.raw(
        item.linkedProductTypesCount?.toString() ??
            AttributesKeys.unknown.tr(context: context),
      ),
    ),
  ],
  labels: _labels,
  statusColumn: CrudStatusColumnConfig<CatalogAttribute>(
    labelKey: AttributesKeys.status,
    isActive: (item) => item.isActive,
    badgeBuilder: (_, item) => AppStatusBadge(
      isActive: item.isActive,
      activeLabel: AttributesKeys.active,
      inactiveLabel: AttributesKeys.inactive,
    ),
  ),
  cardBuilder: (context, item) => CrudCard(
    title: item.name,
    subtitle:
        '${item.code} • ${_typeLabel(context, item.dataType).tr(context: context)}',
    status: AppStatusBadge(
      isActive: item.isActive,
      activeLabel: AttributesKeys.active,
      inactiveLabel: AttributesKeys.inactive,
    ),
    info: [
      if (item.isRequired)
        CrudCardInfo(
          label: AttributesKeys.requiredBadge,
          value: AttributesKeys.yes.tr(context: context),
        ),
      if (item.isVariantOption)
        CrudCardInfo(
          label: AttributesKeys.variantOptionBadge,
          value: AttributesKeys.yes.tr(context: context),
        ),
    ],
  ),
  gridBuilder: (context, item) => CrudCard(
    title: item.name,
    subtitle: item.code,
    status: AppStatusBadge(
      isActive: item.isActive,
      activeLabel: AttributesKeys.active,
      inactiveLabel: AttributesKeys.inactive,
    ),
    info: [
      if (item.isRequired)
        CrudCardInfo(
          label: AttributesKeys.requiredBadge,
          value: AttributesKeys.yes.tr(context: context),
        ),
      if (item.isVariantOption)
        CrudCardInfo(
          label: AttributesKeys.variantOptionBadge,
          value: AttributesKeys.yes.tr(context: context),
        ),
    ],
  ),
  icon: AppIcons.attributes,
  emptyTitleKey: AttributesKeys.empty,
  emptyDescriptionKey: AttributesKeys.emptyDescription,
  noResultsTitleKey: AttributesKeys.noResults,
  noResultsDescriptionKey: AttributesKeys.noResultsDescription,
);
