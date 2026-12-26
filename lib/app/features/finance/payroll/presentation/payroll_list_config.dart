import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/foundation/date/date_only.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_state.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_stats_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_breadcrumb.dart';

import '../domain/payroll.dart';
import '../domain/payroll_query.dart';
import 'payroll_access.dart';
import 'payroll_keys.dart';
import 'payroll_list_cubit.dart';
import 'payroll_row_actions.dart';
import 'payroll_values.dart';

part 'payroll_data_section.dart';

typedef _Slot =
    CrudSlotContext<PayrollEmployee, PayrollQuery, PayrollListCubit>;

CrudListConfig<
  PayrollEmployee,
  PayrollQuery,
  PayrollListCubit,
  PagedMutationKind
>
payrollListConfig(
  PayrollListCubit Function() create, {
  required Future<void> Function(BuildContext) addEmployee,
}) => CrudListConfig(
  screenId: 'finance.payroll',
  titleKey: PayrollKeys.title,
  manageAccess: PayrollAccess.read,
  addLabelKey: PayrollKeys.addEmployee,
  activeFilters: (_) => const [],
  searchHintKey: PayrollKeys.search,
  createCubit: create,
  rowId: (row) => row.id,
  itemLabel: (row) => row.name,
  capabilities: const CrudCapabilities(
    showAddAction: false,
    showRowActions: false,
    duplicate: false,
    bulkSelection: false,
  ),
  viewModes: const [AppViewMode.table, AppViewMode.cards],
  breadcrumb: (_) => const FinanceBreadcrumb(section: PayrollKeys.title),
  headerExtras: (slot) => [
    if (PayrollAccess.canAddEmployee(slot.context.watch<AccessCubit>()))
      AppButton(
        PayrollKeys.addEmployee,
        variant: AppButtonVariant.outlined,
        onPressed: () async {
          await addEmployee(slot.context);
          if (!slot.cubit.isClosed) await slot.cubit.refresh();
        },
      )
    else if (slot.cubit.data?.employees.isEmpty == true)
      const AppText(PayrollKeys.employeeManagePermission),
  ],
  filterControls: (slot) => [
    AppDatePickerField(
      label: PayrollKeys.month,
      value: slot.cubit.data?.month ?? slot.state.query.month,
      lastDate: slot.cubit.data?.today,
      onChanged: (value) {
        if (value != null) {
          slot.cubit.change(
            slot.state.query.copyWith(
              month: DateTime(value.year, value.month),
              page: 1,
            ),
          );
        }
      },
    ),
  ],
  statsBuilder: _stats,
  onPageSizeChanged: (cubit, size) =>
      cubit.change(cubit.state.query.copyWith(page: 1, pageSize: size)),
  sort: CrudSortConfig(
    options: const [
      FilterBarSortOption(key: 'name', label: PayrollKeys.employee),
      FilterBarSortOption(key: 'dueDate', label: PayrollKeys.dueDate),
      FilterBarSortOption(key: 'status', label: PayrollKeys.status),
    ],
    maxSorts: 1,
    tableKey: (q) => q.sort.name,
    tableAscending: (q) => q.ascending,
    current: (q) => [FilterBarSort(q.sort.name, q.ascending)],
    apply: (cubit, sorts) => _sort(cubit, sorts.firstOrNull),
    applyTable: (cubit, sort) =>
        _sort(cubit, FilterBarSort(sort.key, sort.ascending)),
  ),
  dataSection: _data,
);

void _sort(PayrollListCubit cubit, FilterBarSort? sort) => cubit.change(
  cubit.state.query.copyWith(
    page: 1,
    sort: PayrollSort.values.byName(sort?.key ?? 'name'),
    ascending: sort?.ascending ?? true,
  ),
);

Widget _stats(_Slot slot) {
  final cubit = slot.cubit;
  final payload = cubit.data;
  final query = slot.state.query;
  final counts = ListStatsBar<PayrollFilter>.standard(
    loading: payload == null && slot.state.status == PagedListStatus.loading,
    selected: query.filter,
    onSelected: (filter) => cubit.change(
      query.copyWith(
        page: 1,
        filter: filter,
        clearFilter: filter == query.filter,
      ),
    ),
    items: [
      StatItem(
        labelKey: PayrollKeys.accruedCount,
        icon: AppIcons.person,
        tone: AppBadgeTone.info,
        filter: PayrollFilter.accrued,
        value: payload?.accrualCount?.toString(),
      ),
      StatItem(
        labelKey: PayrollKeys.outstandingCount,
        icon: AppIcons.payment,
        tone: AppBadgeTone.warning,
        filter: PayrollFilter.outstanding,
        value: payload?.outstandingCount?.toString(),
      ),
    ],
  );
  final totals = payload?.currencyTotals ?? const [];
  if (totals.isEmpty) return counts;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: slot.context.ui.spacing.sm,
    children: [
      counts,
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: slot.context.ui.spacing.sm,
          children: [
            const AppText(PayrollKeys.totals, type: AppTextType.titleSmall),
            for (final total in totals)
              AppDetailFields(
                fields: [
                  AppDetailField(
                    PayrollKeys.accrual,
                    payrollMoney(payload, total.accrued),
                  ),
                  AppDetailField(
                    PayrollKeys.paid,
                    payrollMoney(payload, total.paid),
                  ),
                  AppDetailField(
                    PayrollKeys.remaining,
                    payrollMoney(payload, total.outstanding),
                  ),
                ],
              ),
          ],
        ),
      ),
    ],
  );
}
