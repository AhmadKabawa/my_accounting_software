import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_status_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_formatter.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_logo_thumb/app_logo_thumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/value_or_dash.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/catalog/collections/domain/entity/collection.dart';
import 'package:accounting_software/app/features/catalog/collections/domain/entity/collection_list_query.dart';
import 'package:accounting_software/app/features/catalog/collections/presentation/cubit/collections_list_cubit.dart';
import 'package:accounting_software/app/features/catalog/collections/presentation/localization/collections_keys.dart';
import 'package:accounting_software/app/features/catalog/collections/presentation/collection_schedule_presentation.dart';

const collectionsCrudLabels = CrudLabels(
  edit: CollectionsKeys.edit,
  delete: CollectionsKeys.delete,
  duplicate: CollectionsKeys.duplicate,
  activate: CollectionsKeys.activate,
  deactivate: CollectionsKeys.deactivate,
  deleteConfirmationTitle: CollectionsKeys.deleteTitle,
  deleteConfirmationMessage: CollectionsKeys.deleteMessage,
  deactivateConfirmationTitle: CollectionsKeys.deactivateTitle,
  deactivateConfirmationMessage: CollectionsKeys.deactivateMessage,
);

Widget buildCollectionsDataSection(
  CrudDataContext<CatalogCollection, CollectionListQuery, CollectionsListCubit>
  data,
) =>
    CrudDataSection<
      CatalogCollection,
      CollectionListQuery,
      CollectionsListCubit
    >(
      data: data,
      columns: [
        DataTableColumn(
          labelKey: CollectionsKeys.collectionName,
          sortKey: 'name',
          priority: DataTableColumnPriority.primary,
          flex: 3,
          cellBuilder: (context, item) => Row(
            children: [
              AppLogoThumb(
                url: item.image,
                label: item.name,
                size: AppLogoSize.small,
                fallbackIcon: AppIcons.catalog,
              ),
              context.ui.spacing.gap(AppSpacing.md, axis: Axis.horizontal),
              Expanded(child: AppText.raw(item.name)),
            ],
          ),
        ),
        DataTableColumn(
          labelKey: CollectionsKeys.code,
          priority: DataTableColumnPriority.secondary,
          flex: 2,
          cellBuilder: (_, item) => Directionality(
            textDirection: TextDirection.ltr,
            child: ValueOrDash(value: item.code),
          ),
        ),
        DataTableColumn(
          labelKey: CollectionsKeys.startDate,
          sortKey: 'startDate',
          priority: DataTableColumnPriority.secondary,
          flex: 2,
          cellBuilder: (_, item) =>
              AppDateText(value: item.startDate, dateOnly: true),
        ),
        DataTableColumn(
          labelKey: CollectionsKeys.endDate,
          sortKey: 'endDate',
          priority: DataTableColumnPriority.secondary,
          flex: 2,
          cellBuilder: (_, item) =>
              AppDateText(value: item.endDate, dateOnly: true),
        ),
        DataTableColumn(
          labelKey: CollectionsKeys.status,
          priority: DataTableColumnPriority.secondary,
          cellBuilder: (_, item) =>
              AppText(item.scheduleAt(DateTime.now()).labelKey),
        ),
        DataTableColumn(
          labelKey: CollectionsKeys.productCount,
          numeric: true,
          priority: DataTableColumnPriority.secondary,
          cellBuilder: (_, item) =>
              ValueOrDash(value: item.productCount?.toString()),
        ),
      ],
      labels: collectionsCrudLabels,
      cardBuilder: (context, item) => CrudCard(
        title: item.name,
        subtitle: item.code,
        image: AppLogoThumb(
          url: item.image,
          label: item.name,
          size: AppLogoSize.small,
          fallbackIcon: AppIcons.catalog,
        ),
        info: [
          CrudCardInfo(
            label: CollectionsKeys.startDate,
            value: item.startDate == null
                ? CommonKeys.noValue.tr(context: context)
                : AppDateFormatter.formatDate(
                    item.startDate!,
                    localizations: MaterialLocalizations.of(context),
                  ),
          ),
          CrudCardInfo(
            label: CollectionsKeys.endDate,
            value: item.endDate == null
                ? CommonKeys.noValue.tr(context: context)
                : AppDateFormatter.formatDate(
                    item.endDate!,
                    localizations: MaterialLocalizations.of(context),
                  ),
          ),
          CrudCardInfo(
            label: CollectionsKeys.status,
            value: item
                .scheduleAt(DateTime.now())
                .labelKey
                .tr(context: context),
          ),
          CrudCardInfo(
            label: CollectionsKeys.productCount,
            value:
                item.productCount?.toString() ??
                CommonKeys.noValue.tr(context: context),
          ),
        ],
        status: AppStatusBadge(
          isActive: item.isActive,
          activeLabel: CollectionsKeys.active,
          inactiveLabel: CollectionsKeys.inactive,
        ),
      ),
      gridBuilder: (context, item) => CrudCard(
        title: item.name,
        subtitle: item.code,
        image: AppLogoThumb(
          url: item.image,
          label: item.name,
          size: AppLogoSize.small,
          fallbackIcon: AppIcons.catalog,
        ),
        info: [
          CrudCardInfo(
            label: CollectionsKeys.startDate,
            value: item.startDate == null
                ? CommonKeys.noValue.tr(context: context)
                : AppDateFormatter.formatDate(
                    item.startDate!,
                    localizations: MaterialLocalizations.of(context),
                  ),
          ),
          CrudCardInfo(
            label: CollectionsKeys.endDate,
            value: item.endDate == null
                ? CommonKeys.noValue.tr(context: context)
                : AppDateFormatter.formatDate(
                    item.endDate!,
                    localizations: MaterialLocalizations.of(context),
                  ),
          ),
          CrudCardInfo(
            label: CollectionsKeys.status,
            value: item
                .scheduleAt(DateTime.now())
                .labelKey
                .tr(context: context),
          ),
          CrudCardInfo(
            label: CollectionsKeys.productCount,
            value:
                item.productCount?.toString() ??
                CommonKeys.noValue.tr(context: context),
          ),
        ],
        status: AppStatusBadge(
          isActive: item.isActive,
          activeLabel: CollectionsKeys.active,
          inactiveLabel: CollectionsKeys.inactive,
        ),
      ),
      statusColumn: CrudStatusColumnConfig<CatalogCollection>(
        labelKey: CollectionsKeys.status,
        isActive: (item) => item.isActive,
        badgeBuilder: (_, item) =>
            AppText(item.scheduleAt(DateTime.now()).labelKey),
      ),
      icon: AppIcons.catalog,
      emptyTitleKey: CollectionsKeys.empty,
      emptyDescriptionKey: CollectionsKeys.emptyDescription,
      noResultsTitleKey: CollectionsKeys.noResults,
      noResultsDescriptionKey: CollectionsKeys.noResultsDescription,
    );
