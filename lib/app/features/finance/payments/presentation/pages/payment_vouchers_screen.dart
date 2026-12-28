import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:flutter/material.dart';
import 'payment_voucher_counts.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_body/app_page_body.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_range_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/value_or_dash.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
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
import 'package:accounting_software/app/features/finance/payments/domain/payment_lookups.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';

part 'payment_filters.dart';

typedef K = PaymentVoucherKeys;
typedef V = PaymentVoucher;
typedef Q = PaymentVoucherListQuery;
typedef C = PaymentVouchersListCubit;

class PaymentVouchersScreen extends StatelessWidget {
  const PaymentVouchersScreen({super.key, required this.createCubit});
  final C Function() createCubit;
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
      config: _config(createCubit),
    );
  }
}

K _label(Enum type) => K.values.byName(type.name);
Widget _amount(V voucher) => Column(
  mainAxisSize: MainAxisSize.min,
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    for (final MapEntry(key: line, value: money)
        in voucher.nativeTotals.entries)
      Builder(
        builder: (context) {
          final currency = CurrencyDisplay(
            currencyId: money.currencyId,
            decimalPlaces:
                line.currencyDecimalPlaces ??
                money.amount.scale.clamp(0, MoneyRounding.maxDecimalPlaces),
            label:
                line.currencyCode ??
                CommonKeys.unavailable.tr(context: context),
          );
          return voucher.status == PaymentVoucherStatus.draft
              ? AppBatchedMoneyText(money: money, currency: currency)
              : AppBatchedMoneyText.resolved(money: money, currency: currency);
        },
      ),
  ],
);

Future<void> _navigate(BuildContext context, String path) async {
  final cubit = context.read<C>();
  await context.push(path);
  if (!cubit.isClosed) await cubit.refresh();
}

Future<void> _open(BuildContext context, V v) async {
  if (!v.type.genericEditable || v.status != PaymentVoucherStatus.draft ||
      FinanceRoutes.paymentBranch(
            context.read<AccessCubit?>(),
            branch: v.branchId,
          ) ==
          null) {
    await _navigate(context, '/finance/payments/${v.id}');
    return;
  }
  await _openDialog(context, v.type, draft: v);
}

Future<void> _openDialog(
  BuildContext context,
  PaymentVoucherType type, {
  V? draft,
}) async {
  final cubit = context.read<C>();
  await FinanceRoutes.openVoucher(
    context,
    type: type,
    branch: draft?.branchId,
    draftId: draft?.id,
  );
  if (!cubit.isClosed) await cubit.refresh();
}

PaymentVoucherSort _sortForKey(String? key) =>
    PaymentVoucherSort.values
        .where((option) => option.name == key)
        .firstOrNull ??
    PaymentVoucherSort.date;

CrudListConfig<V, Q, C, PaymentVouchersListEffect> _config(
  C Function() createCubit,
) => CrudListConfig(
  screenId: 'finance.payments',
  titleKey: K.title,
  manageAccess: Permissions.finance.payments,
  searchHintKey: K.search,
  addLabelKey: K.supplierPayment,
  onAdd: (context) => _openDialog(context, PaymentVoucherType.supplierPayment),
  addMenuEntries: (s) => [
    for (final t in PaymentVoucherType.values.where((t) => t.genericEditable))
      AppMenuEntry(
        label: _label(t),
        icon: t == PaymentVoucherType.refund
            ? AppIcons.restartAlt
            : AppIcons.payment,
        description: switch (t) {
          PaymentVoucherType.supplierPayment => K.supplierPaymentDescription,
          PaymentVoucherType.customerReceipt => K.customerReceiptDescription,
          PaymentVoucherType.refund => K.refundDescription,
          PaymentVoucherType.ownerWithdrawal || PaymentVoucherType.ownerContribution => K.ownerPaymentDescription,
        },
        onSelected: () => _openDialog(s.context, t),
      ),
  ],
  createCubit: createCubit,
  rowId: (v) => v.id,
  itemLabel: (v) => v.partyName ?? '',
  capabilities: const CrudCapabilities(
    showRowActions: false,
    duplicate: false,
    bulkSelection: false,
  ),
  viewModes: const [AppViewMode.table, AppViewMode.cards],
  sort: CrudSortConfig(
    options: const [
      FilterBarSortOption(key: 'date', label: K.paymentDate),
      FilterBarSortOption(key: 'reference', label: K.reference),
      FilterBarSortOption(key: 'status', label: K.status),
      FilterBarSortOption(key: 'type', label: K.type),
    ],
    maxSorts: 1,
    current: (query) => [FilterBarSort(query.sort.name, query.ascending)],
    tableKey: (query) => query.sort.name,
    tableAscending: (query) => query.ascending,
    apply: (cubit, sorts) {
      final sort = sorts.firstOrNull;
      cubit.setSort(_sortForKey(sort?.key), sort?.ascending ?? false);
    },
    applyTable: (cubit, sort) =>
        cubit.setSort(_sortForKey(sort.key), sort.ascending),
  ),
  statsBuilder: (slot) => PaymentVoucherCounts(
    cubit: slot.cubit,
    query: slot.state.query,
    refreshing: slot.state.isRefreshing,
  ),
  filterControls: _filters,
  activeFilters: _active,
  breadcrumb: (_) =>
      const AppBreadcrumb(items: [AppBreadcrumbItem(label: K.title)]),
  dataSection: (d) => AppMoneyDisplayBatch(
    kind: AppMoneyBatchKind.book,
    amounts: [
      for (final voucher in d.rows)
        if (voucher.status == PaymentVoucherStatus.draft)
          ...voucher.nativeTotals.values,
    ],
    child: CrudDataSection<V, Q, C>(
      data: d,
      columns: [
        for (final e in _cells.entries)
          DataTableColumn<V>(
            labelKey: e.key,
            sortKey: switch (e.key) {
              K.paymentDate => 'date',
              K.reference => 'reference',
              K.status => 'status',
              K.type => 'type',
              _ => null,
            },
            cellBuilder: (_, v) => e.value(v),
          ),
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
      noResultsTitleKey: K.noMatch,
      noResultsDescriptionKey: K.clear,
      onRowTap: (v) => _open(d.context!, v),
    ),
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
  K.reference: (v) => ValueOrDash(value: v.referenceNumber ?? 'PAY-${v.id}'),
};
