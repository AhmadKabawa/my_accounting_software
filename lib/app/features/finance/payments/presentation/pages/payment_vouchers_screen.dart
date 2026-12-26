import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_body/app_page_body.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/value_or_dash.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_menu/app_menu.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher_list_query.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/cubit/payment_vouchers_list_cubit.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/localization/payment_voucher_keys.dart';
import 'package:accounting_software/app/features/finance/payments/data/payment_lookups.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';

typedef K = PaymentVoucherKeys;
typedef V = PaymentVoucher;
typedef Q = PaymentVoucherListQuery;
typedef C = PaymentVouchersListCubit;

class PaymentVouchersScreen extends StatelessWidget {
  const PaymentVouchersScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final access = context.watch<AccessCubit>();
    if (!access.state.isReady ||
        !access.can(Permissions.finance.payments) ||
        access.state.snapshot!.viewableBranches.isEmpty) {
      return const AppPageBody(
        child: InlineBanner(
          messageKey: ErrorKeys.permission,
          variant: InlineBannerVariant.error,
        ),
      );
    }
    return CrudListScreen(
      key: ValueKey(access.state.snapshot),
      config: _config,
    );
  }
}

K _label(Enum type) => K.values.byName(type.name);
Widget _amount(V v) {
  final sums = <int, Money>{};
  final codes = <int, String>{};
  for (final l in v.lines) {
    final id = l.currencyId;
    sums[id] =
        (sums[id] ?? Money.zero(id)) +
        (l.lineType == PaymentLineType.changeGiven ? -l.amount : l.amount);
    codes[id] = l.currencyCode ?? '';
  }
  return AppText.raw(
    [for (final e in sums.entries) '${e.value.toPlainString()} ${codes[e.key]}']
        .join(' · '),
  );
}

void _open(BuildContext context, V v) =>
    context.push('/finance/payments/${v.id}');
final _config = CrudListConfig<V, Q, C, PaymentVouchersListEffect>(
  screenId: 'finance.payments',
  titleKey: K.title,
  manageAccess: Permissions.finance.payments,
  searchHintKey: K.search,
  addLabelKey: K.supplierPayment,
  onAdd: (context) => context.push('/finance/payments/new'),
  addMenuEntries: (s) => [
    for (final t in PaymentVoucherType.values)
      AppMenuEntry(
        label: _label(t),
        onSelected: () =>
            s.context.push('/finance/payments/new?type=${t.name}'),
      ),
  ],
  createCubit: () => sl<C>(),
  rowId: (v) => v.id,
  itemLabel: (v) => v.partyName ?? '',
  capabilities: const CrudCapabilities(
    showRowActions: false,
    duplicate: false,
    bulkSelection: false,
  ),
  viewModes: const [AppViewMode.table, AppViewMode.cards],
  sort: CrudSortConfig(
    current: (_) => [],
    tableKey: (_) => null,
    tableAscending: (_) => false,
    apply: (_, _) {},
    applyTable: (_, _) {},
  ),
  filterControls: _filters,
  activeFilters: (_) => [],
  breadcrumb: (_) =>
      const AppBreadcrumb(items: [AppBreadcrumbItem(label: K.title)]),
  dataSection: (d) => CrudDataSection<V, Q, C>(
    data: d,
    columns: [
      for (final e in _cells.entries)
        DataTableColumn<V>(labelKey: e.key, cellBuilder: (_, v) => e.value(v)),
    ],
    labels: const CrudLabels(edit: K.title),
    cardBuilder: (context, v) => AppCard(
      onTap: () => _open(context, v),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: context.ui.spacing.xs,
        children: [for (final cell in _cells.values) cell(v)],
      ),
    ),
    icon: AppIcons.payment,
    emptyTitleKey: K.noResults,
    emptyDescriptionKey: K.description,
    noResultsTitleKey: K.noResults,
    noResultsDescriptionKey: K.clear,
    onRowTap: (v) => _open(d.context!, v),
  ),
);
final _cells = <K, Widget Function(V)>{
  K.paymentDate: (v) => AppDateText(value: v.paymentDate, dateOnly: true),
  K.type: (v) => AppBadge(label: _label(v.type), tone: AppBadgeTone.info),
  K.party: (v) => ValueOrDash(value: v.partyName),
  K.amount: _amount,
  K.status: (v) => AppBadge(
    label: _label(v.status),
    tone: v.status == PaymentVoucherStatus.posted
        ? AppBadgeTone.success
        : AppBadgeTone.neutral,
  ),
  K.branch: (v) => ValueOrDash(value: v.branchName),
  K.reference: (v) => ValueOrDash(value: v.referenceNumber),
};

List<Widget> _filters(CrudSlotContext<V, Q, C> s) {
  final c = s.cubit, q = s.state.query;
  final branches = s.context
      .watch<AccessCubit>()
      .state
      .snapshot!
      .viewableBranches;
  Widget choose<T extends Enum>(
    K key,
    List<T> values,
    T current,
    ValueChanged<T> update,
  ) => SearchableDropdown<T>(
    labelKey: key,
    options: values.skip(1).toList(),
    optionLabel: (v) => _label(v).tr(context: s.context),
    value: current == values.first ? null : current,
    onChanged: (v) => update(v ?? values.first),
    mode: SearchableDropdownMode.panel,
    searchable: false,
  );
  return [
    choose(K.type, PaymentVoucherTypeFilter.values, q.type, c.setType),
    choose(K.status, PaymentVoucherStatusFilter.values, q.status, c.setStatus),
    _LookupFilter(c, q.partyId, K.party, c.setParty),
    paymentPicker(
      s.context,
      K.branch,
      {for (final b in branches) b.id: b.name},
      q.branchId,
      c.setBranch,
    ),
    _LookupFilter(c, q.financialAccountId, K.account, c.setFinancialAccount),
    AppDatePickerField(
      label: K.from,
      clearable: true,
      value: q.dateFrom,
      lastDate: q.dateTo,
      onChanged: (v) => c.setDates(from: v, to: q.dateTo),
    ),
    AppDatePickerField(
      label: K.to,
      clearable: true,
      value: q.dateTo,
      firstDate: q.dateFrom,
      onChanged: (v) => c.setDates(from: q.dateFrom, to: v),
    ),
  ];
}

Widget paymentPicker(
  BuildContext context,
  K key,
  Map<int, String> names,
  int? value,
  ValueChanged<int?> change, {
  bool enabled = true,
}) => CoreEntityPickerField<int>(
  label: key.tr(context: context),
  enabled: enabled,
  options: [
    for (final e in names.entries)
      AppEntityOption(value: e.key, label: e.value),
  ],
  selected: [if (value != null) value],
  onChanged: (v) => change(v.firstOrNull),
);

class _LookupFilter extends StatelessWidget {
  const _LookupFilter(this.c, this.value, this.label, this.change);
  final C c;
  final int? value;
  final K label;
  final ValueChanged<int?> change;
  @override
  Widget build(BuildContext context) => FutureBuilder<PaymentLookups>(
    future: c.lookups,
    builder: (context, s) {
      if (s.hasError) return const AppText(ErrorKeys.server);
      final data = s.data;
      return paymentPicker(
        context,
        label,
        (label == K.party ? data?.parties : data?.accounts) ?? {},
        value,
        change,
        enabled: data != null,
      );
    },
  );
}
