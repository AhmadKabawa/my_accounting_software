import 'package:flutter/material.dart' hide MaterialType;
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_status_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/value_or_dash.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/catalog/materials/domain/entity/material.dart';
import 'package:accounting_software/app/features/catalog/materials/domain/entity/material_list_query.dart';
import 'package:accounting_software/app/features/catalog/materials/presentation/cubit/materials_list_cubit.dart';
import 'package:accounting_software/app/features/catalog/materials/presentation/localization/materials_keys.dart';

const materialsCrudLabels = CrudLabels(
  edit: MaterialsKeys.edit,
  delete: MaterialsKeys.delete,
  duplicate: MaterialsKeys.duplicate,
  activate: MaterialsKeys.activate,
  deactivate: MaterialsKeys.deactivate,
  deleteConfirmationTitle: MaterialsKeys.deleteTitle,
  deleteConfirmationMessage: MaterialsKeys.deleteMessage,
  deactivateConfirmationTitle: MaterialsKeys.deactivateTitle,
  deactivateConfirmationMessage: MaterialsKeys.deactivateMessage,
);

AppKey _materialTypeLabel(MaterialType? type) => switch (type) {
  MaterialType.natural => MaterialsKeys.natural,
  MaterialType.synthetic => MaterialsKeys.synthetic,
  MaterialType.blended => MaterialsKeys.blended,
  null => MaterialsKeys.notSpecified,
};

Widget buildMaterialsDataSection(
  CrudDataContext<CatalogMaterial, MaterialListQuery, MaterialsListCubit> data,
) => CrudDataSection<CatalogMaterial, MaterialListQuery, MaterialsListCubit>(
  data: data,
  columns: [
    DataTableColumn(
      labelKey: MaterialsKeys.materialName,
      sortKey: 'name',
      priority: DataTableColumnPriority.primary,
      flex: 3,
      cellBuilder: (_, item) => AppText.raw(item.name),
    ),
    DataTableColumn(
      labelKey: MaterialsKeys.code,
      sortKey: 'code',
      priority: DataTableColumnPriority.secondary,
      flex: 2,
      cellBuilder: (_, item) => Directionality(
        textDirection: TextDirection.ltr,
        child: ValueOrDash(value: item.code),
      ),
    ),
    DataTableColumn(
      labelKey: MaterialsKeys.type,
      priority: DataTableColumnPriority.hiddenOnMobile,
      flex: 2,
      cellBuilder: (_, item) => AppText(_materialTypeLabel(item.materialType)),
    ),
    DataTableColumn(
      labelKey: MaterialsKeys.productCount,
      numeric: true,
      priority: DataTableColumnPriority.secondary,
      cellBuilder: (_, item) =>
          ValueOrDash(value: item.productCount?.toString()),
    ),
  ],
  labels: materialsCrudLabels,
  cardBuilder: (context, item) => CrudCard(
    title: item.name,
    subtitle: item.code,
    info: [
      CrudCardInfo(
        label: MaterialsKeys.type,
        value: _materialTypeLabel(item.materialType).tr(context: context),
      ),
      CrudCardInfo(
        label: MaterialsKeys.productCount,
        value:
            item.productCount?.toString() ??
            CommonKeys.noValue.tr(context: context),
      ),
    ],
    status: AppStatusBadge(
      isActive: item.isActive,
      activeLabel: MaterialsKeys.active,
      inactiveLabel: MaterialsKeys.inactive,
    ),
  ),
  gridBuilder: (context, item) => CrudCard(
    title: item.name,
    subtitle: item.code,
    info: [
      CrudCardInfo(
        label: MaterialsKeys.type,
        value: _materialTypeLabel(item.materialType).tr(context: context),
      ),
      CrudCardInfo(
        label: MaterialsKeys.productCount,
        value:
            item.productCount?.toString() ??
            CommonKeys.noValue.tr(context: context),
      ),
    ],
    status: AppStatusBadge(
      isActive: item.isActive,
      activeLabel: MaterialsKeys.active,
      inactiveLabel: MaterialsKeys.inactive,
    ),
  ),
  statusColumn: CrudStatusColumnConfig<CatalogMaterial>(
    labelKey: MaterialsKeys.status,
    sortKey: 'status',
    isActive: (item) => item.isActive,
    badgeBuilder: (_, item) => AppStatusBadge(
      isActive: item.isActive,
      activeLabel: MaterialsKeys.active,
      inactiveLabel: MaterialsKeys.inactive,
    ),
  ),
  icon: AppIcons.materials,
  emptyTitleKey: MaterialsKeys.empty,
  emptyDescriptionKey: MaterialsKeys.emptyDescription,
  noResultsTitleKey: MaterialsKeys.noResults,
  noResultsDescriptionKey: MaterialsKeys.noResultsDescription,
);
