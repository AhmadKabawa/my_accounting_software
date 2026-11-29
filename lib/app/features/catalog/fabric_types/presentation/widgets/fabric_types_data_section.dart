import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_status_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/value_or_dash.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/catalog/fabric_types/domain/entity/fabric_type.dart';
import 'package:accounting_software/app/features/catalog/fabric_types/domain/entity/fabric_type_list_query.dart';
import 'package:accounting_software/app/features/catalog/fabric_types/presentation/cubit/fabric_types_list_cubit.dart';
import 'package:accounting_software/app/features/catalog/fabric_types/presentation/localization/fabric_types_keys.dart';
import 'package:accounting_software/app/features/catalog/fabric_types/presentation/fabric_category_labels.dart';

const fabricTypesCrudLabels = CrudLabels(
  edit: FabricTypesKeys.edit,
  delete: FabricTypesKeys.delete,
  duplicate: FabricTypesKeys.duplicate,
  activate: FabricTypesKeys.activate,
  deactivate: FabricTypesKeys.deactivate,
  deleteConfirmationTitle: FabricTypesKeys.deleteTitle,
  deleteConfirmationMessage: FabricTypesKeys.deleteMessage,
  deactivateConfirmationTitle: FabricTypesKeys.deactivateTitle,
  deactivateConfirmationMessage: FabricTypesKeys.deactivateMessage,
);

Widget buildFabricTypesDataSection(
  CrudDataContext<CatalogFabricType, FabricTypeListQuery, FabricTypesListCubit>
  data,
) =>
    CrudDataSection<
      CatalogFabricType,
      FabricTypeListQuery,
      FabricTypesListCubit
    >(
      data: data,
      columns: [
        DataTableColumn(
          labelKey: FabricTypesKeys.fabricTypeName,
          sortKey: 'name',
          priority: DataTableColumnPriority.primary,
          flex: 3,
          cellBuilder: (_, item) => AppText.raw(item.name),
        ),
        DataTableColumn(
          labelKey: FabricTypesKeys.code,
          sortKey: 'code',
          priority: DataTableColumnPriority.secondary,
          flex: 2,
          cellBuilder: (_, item) => Directionality(
            textDirection: TextDirection.ltr,
            child: ValueOrDash(value: item.code),
          ),
        ),
        DataTableColumn(
          labelKey: FabricTypesKeys.productsUsed,
          numeric: true,
          priority: DataTableColumnPriority.secondary,
          cellBuilder: (_, item) =>
              ValueOrDash(value: item.productCount?.toString()),
        ),
        DataTableColumn(
          labelKey: FabricTypesKeys.category,
          priority: DataTableColumnPriority.hiddenOnMobile,
          flex: 2,
          cellBuilder: (_, item) =>
              AppText(fabricCategoryLabel(item.fabricCategory)),
        ),
      ],
      labels: fabricTypesCrudLabels,
      cardBuilder: (context, item) => CrudCard(
        title: item.name,
        subtitle: item.code,
        info: [
          CrudCardInfo(
            label: FabricTypesKeys.productsUsed,
            value:
                item.productCount?.toString() ??
                CommonKeys.noValue.tr(context: context),
          ),
          CrudCardInfo(
            label: FabricTypesKeys.category,
            value: fabricCategoryLabel(
              item.fabricCategory,
            ).tr(context: context),
          ),
        ],
        status: AppStatusBadge(
          isActive: item.isActive,
          activeLabel: FabricTypesKeys.active,
          inactiveLabel: FabricTypesKeys.inactive,
        ),
      ),
      gridBuilder: (context, item) => CrudCard(
        title: item.name,
        subtitle: item.code,
        info: [
          CrudCardInfo(
            label: FabricTypesKeys.category,
            value: fabricCategoryLabel(
              item.fabricCategory,
            ).tr(context: context),
          ),
        ],
        status: AppStatusBadge(
          isActive: item.isActive,
          activeLabel: FabricTypesKeys.active,
          inactiveLabel: FabricTypesKeys.inactive,
        ),
      ),
      statusColumn: CrudStatusColumnConfig<CatalogFabricType>(
        labelKey: FabricTypesKeys.status,
        sortKey: 'status',
        isActive: (item) => item.isActive,
        badgeBuilder: (_, item) => AppStatusBadge(
          isActive: item.isActive,
          activeLabel: FabricTypesKeys.active,
          inactiveLabel: FabricTypesKeys.inactive,
        ),
      ),
      icon: AppIcons.fabricTypes,
      emptyTitleKey: FabricTypesKeys.empty,
      emptyDescriptionKey: FabricTypesKeys.emptyDescription,
      noResultsTitleKey: FabricTypesKeys.noResults,
      noResultsDescriptionKey: FabricTypesKeys.noResultsDescription,
    );
