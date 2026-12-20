import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_models.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_cubit.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_keys.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_list_actions.dart';

Widget financeMasterDataSection(
  CrudDataContext<
    FinanceMasterRow,
    FinanceMasterQuery,
    FinanceMasterCubit
  > data,
) => CrudDataSection<
    FinanceMasterRow,
    FinanceMasterQuery,
    FinanceMasterCubit
  >(
    data: data,
    labels: const CrudLabels(edit: FinanceMasterKeys.edit),
    icon: AppIcons.cash,
    emptyTitleKey: FinanceMasterKeys.empty,
    emptyDescriptionKey: FinanceMasterKeys.emptyDescription,
    noResultsTitleKey: FinanceMasterKeys.noResults,
    noResultsDescriptionKey: FinanceMasterKeys.emptyDescription,
    columns: [
      DataTableColumn<FinanceMasterRow>(
        labelKey: FinanceMasterKeys.name,
        sortKey: FinanceMasterSort.name.name,
        priority: DataTableColumnPriority.primary,
        cellBuilder: (_, row) => AppText.raw(row.name),
      ),
      DataTableColumn<FinanceMasterRow>(
        labelKey: FinanceMasterKeys.code,
        sortKey: FinanceMasterSort.code.name,
        cellBuilder: (_, row) => AppText.raw(
          row.code ?? FinanceMasterKeys.notSet.tr(),
        ),
      ),
      if (data.query.kind == FinanceMasterKind.paymentReason)
        DataTableColumn<FinanceMasterRow>(
          labelKey: FinanceMasterKeys.appliesTo,
          cellBuilder: (_, row) => AppText(
            financeMasterValueKey(row.appliesTo),
          ),
        ),
      if (data.query.kind == FinanceMasterKind.paymentReason)
        DataTableColumn<FinanceMasterRow>(
          labelKey: FinanceMasterKeys.paymentType,
          sortKey: FinanceMasterSort.paymentType.name,
          cellBuilder: (_, row) => AppText(
            financeMasterValueKey(row.paymentType),
          ),
        ),
      DataTableColumn<FinanceMasterRow>(
        labelKey: FinanceMasterKeys.status,
        sortKey: FinanceMasterSort.status.name,
        cellBuilder: (_, row) => AppBadge(
          label: row.active
              ? FinanceMasterKeys.active
              : FinanceMasterKeys.inactive,
          tone: row.active
              ? AppBadgeTone.success
              : AppBadgeTone.neutral,
        ),
      ),
      DataTableColumn<FinanceMasterRow>(
        labelKey: FinanceMasterKeys.glAccount,
        cellBuilder: (_, row) => AppText.raw(
          row.glCode ?? FinanceMasterKeys.notSet.tr(),
        ),
      ),
    ],
    cardBuilder: (_, row) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText.raw(row.name),
        AppText.raw(row.code ?? FinanceMasterKeys.notSet.tr()),
        if (row.appliesTo != null)
          AppText(financeMasterValueKey(row.appliesTo)),
        if (data.query.kind == FinanceMasterKind.paymentReason)
          AppText(financeMasterValueKey(row.paymentType)),
        AppText.raw(row.glCode ?? FinanceMasterKeys.notSet.tr()),
        AppBadge(
          label: row.active
              ? FinanceMasterKeys.active
              : FinanceMasterKeys.inactive,
        ),
      ],
    ),
    extraRowActions: (context, row) {
      final canManage = data.cubit.canManage;
      final canDelete = data.cubit.canDelete(row);
      return [
        AppRowAction(
          icon: AppIcons.edit,
          labelKey: FinanceMasterKeys.edit,
          onPressed: canManage
              ? () => editFinanceMaster(context, data.cubit, row)
              : null,
          disabledReasonKey: canManage ? null : FinanceMasterKeys.readOnly,
        ),
        AppRowAction(
          icon: row.active ? AppIcons.close : AppIcons.check,
          labelKey: row.active
              ? FinanceMasterKeys.deactivate
              : FinanceMasterKeys.activate,
          onPressed: canManage
              ? () => toggleFinanceMaster(context, data.cubit, row)
              : null,
          disabledReasonKey: canManage ? null : FinanceMasterKeys.readOnly,
        ),
        AppRowAction(
          icon: AppIcons.delete,
          labelKey: FinanceMasterKeys.delete,
          onPressed: null,
          destructive: true,
          disabledReasonKey: !canManage
              ? FinanceMasterKeys.readOnly
              : canDelete
              ? null
              : FinanceMasterKeys.deleteUnavailable,
        ),
      ];
    },
  );
