import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_status_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_formatter.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/value_or_dash.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/catalog/seasons/domain/entity/season.dart';
import 'package:accounting_software/app/features/catalog/seasons/domain/entity/season_list_query.dart';
import 'package:accounting_software/app/features/catalog/seasons/presentation/cubit/seasons_list_cubit.dart';
import 'package:accounting_software/app/features/catalog/seasons/presentation/localization/seasons_keys.dart';
import 'package:accounting_software/app/features/catalog/seasons/presentation/season_type_presentation.dart';

const seasonsCrudLabels = CrudLabels(
  edit: SeasonsKeys.edit,
  delete: SeasonsKeys.delete,
  duplicate: SeasonsKeys.duplicate,
  activate: SeasonsKeys.activate,
  deactivate: SeasonsKeys.deactivate,
  deleteConfirmationTitle: SeasonsKeys.deleteTitle,
  deleteConfirmationMessage: SeasonsKeys.deleteMessage,
  deactivateConfirmationTitle: SeasonsKeys.deactivateTitle,
  deactivateConfirmationMessage: SeasonsKeys.deactivateMessage,
);

Widget buildSeasonsDataSection(
  CrudDataContext<CatalogSeason, SeasonListQuery, SeasonsListCubit> data,
) => CrudDataSection<CatalogSeason, SeasonListQuery, SeasonsListCubit>(
  data: data,
  columns: [
    DataTableColumn(
      labelKey: SeasonsKeys.seasonName,
      sortKey: 'name',
      priority: DataTableColumnPriority.primary,
      flex: 3,
      cellBuilder: (_, item) => AppText.raw(item.name),
    ),
    DataTableColumn(
      labelKey: SeasonsKeys.startDate,
      sortKey: 'startDate',
      priority: DataTableColumnPriority.secondary,
      flex: 2,
      cellBuilder: (_, item) =>
          AppDateText(value: item.startDate, dateOnly: true),
    ),
    DataTableColumn(
      labelKey: SeasonsKeys.productsUsed,
      numeric: true,
      priority: DataTableColumnPriority.secondary,
      cellBuilder: (_, item) =>
          ValueOrDash(value: item.productCount?.toString()),
    ),
    DataTableColumn(
      labelKey: SeasonsKeys.type,
      priority: DataTableColumnPriority.hiddenOnMobile,
      flex: 2,
      cellBuilder: (_, item) =>
          AppText(item.seasonType?.labelKey ?? SeasonsKeys.notSpecified),
    ),
    DataTableColumn(
      labelKey: SeasonsKeys.code,
      priority: DataTableColumnPriority.hiddenOnMobile,
      flex: 2,
      cellBuilder: (_, item) => ValueOrDash(value: item.code),
    ),
  ],
  labels: seasonsCrudLabels,
  cardBuilder: (context, item) => CrudCard(
    title: item.name,
    subtitle: item.code,
    info: [
      CrudCardInfo(
        label: SeasonsKeys.productsUsed,
        value:
            item.productCount?.toString() ??
            CommonKeys.noValue.tr(context: context),
      ),
      CrudCardInfo(
        label: SeasonsKeys.type,
        value: (item.seasonType?.labelKey ?? SeasonsKeys.notSpecified).tr(
          context: context,
        ),
      ),
      CrudCardInfo(
        label: SeasonsKeys.startDate,
        value: item.startDate == null
            ? CommonKeys.noValue.tr(context: context)
            : AppDateFormatter.formatDate(
                item.startDate!,
                localizations: MaterialLocalizations.of(context),
              ),
      ),
    ],
    status: AppStatusBadge(
      isActive: item.isActive,
      activeLabel: SeasonsKeys.active,
      inactiveLabel: SeasonsKeys.inactive,
    ),
  ),
  gridBuilder: (context, item) => CrudCard(
    title: item.name,
    subtitle: item.code,
    info: [
      CrudCardInfo(
        label: SeasonsKeys.type,
        value: (item.seasonType?.labelKey ?? SeasonsKeys.notSpecified).tr(
          context: context,
        ),
      ),
      CrudCardInfo(
        label: SeasonsKeys.startDate,
        value: item.startDate == null
            ? CommonKeys.noValue.tr(context: context)
            : AppDateFormatter.formatDate(
                item.startDate!,
                localizations: MaterialLocalizations.of(context),
              ),
      ),
    ],
    status: AppStatusBadge(
      isActive: item.isActive,
      activeLabel: SeasonsKeys.active,
      inactiveLabel: SeasonsKeys.inactive,
    ),
  ),
  statusColumn: CrudStatusColumnConfig<CatalogSeason>(
    labelKey: SeasonsKeys.status,
    isActive: (item) => item.isActive,
    badgeBuilder: (_, item) => AppStatusBadge(
      isActive: item.isActive,
      activeLabel: SeasonsKeys.active,
      inactiveLabel: SeasonsKeys.inactive,
    ),
  ),
  icon: AppIcons.seasons,
  emptyTitleKey: SeasonsKeys.empty,
  emptyDescriptionKey: SeasonsKeys.emptyDescription,
  noResultsTitleKey: SeasonsKeys.noResults,
  noResultsDescriptionKey: SeasonsKeys.noResultsDescription,
);
