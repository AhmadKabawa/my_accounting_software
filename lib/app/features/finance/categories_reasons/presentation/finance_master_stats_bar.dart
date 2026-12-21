import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_stats_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_models.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_keys.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_stats_cubit.dart';

class FinanceMasterStatsBar extends StatelessWidget {
  const FinanceMasterStatsBar({
    super.key,
    required this.kind,
    required this.query,
    required this.state,
    required this.onSelected,
  });

  final FinanceMasterKind kind;
  final FinanceMasterQuery query;
  final FinanceMasterStatsState state;
  final ValueChanged<String> onSelected;

  StatItem<String> _item(
    String key,
    AppKey label,
    AppIconData icon,
    AppBadgeTone tone,
  ) => StatItem(
    labelKey: label,
    value: state.counts[key]?.toString(),
    icon: icon,
    tone: tone,
    filter: key,
  );

  List<StatItem<String>> get _statusItems => [
    _item(
      'status:all',
      FinanceMasterKeys.total,
      AppIcons.cash,
      AppBadgeTone.info,
    ),
    _item(
      'status:active',
      FinanceMasterKeys.active,
      AppIcons.success,
      AppBadgeTone.success,
    ),
    _item(
      'status:inactive',
      FinanceMasterKeys.inactive,
      AppIcons.block,
      AppBadgeTone.neutral,
    ),
  ];

  List<StatItem<String>> get _appliesItems => [
    _item(
      'applies:PAYMENT',
      FinanceMasterKeys.payment,
      AppIcons.cash,
      AppBadgeTone.info,
    ),
    _item(
      'applies:EXPENSE',
      FinanceMasterKeys.expense,
      AppIcons.cash,
      AppBadgeTone.info,
    ),
    _item(
      'applies:ADJUSTMENT',
      FinanceMasterKeys.adjustment,
      AppIcons.cash,
      AppBadgeTone.info,
    ),
  ];

  List<StatItem<String>> get _paymentItems => [
    _item(
      'payment:SUPPLIER_PAYMENT',
      FinanceMasterKeys.supplierPayment,
      AppIcons.cash,
      AppBadgeTone.info,
    ),
    _item(
      'payment:CUSTOMER_RECEIPT',
      FinanceMasterKeys.customerReceipt,
      AppIcons.cash,
      AppBadgeTone.info,
    ),
    _item(
      'payment:EMPLOYEE_PAYMENT',
      FinanceMasterKeys.employeePayment,
      AppIcons.cash,
      AppBadgeTone.info,
    ),
    _item(
      'payment:OWNER_WITHDRAWAL',
      FinanceMasterKeys.ownerWithdrawal,
      AppIcons.cash,
      AppBadgeTone.info,
    ),
    _item(
      'payment:OWNER_CONTRIBUTION',
      FinanceMasterKeys.ownerContribution,
      AppIcons.cash,
      AppBadgeTone.info,
    ),
    _item(
      'payment:REFUND',
      FinanceMasterKeys.refund,
      AppIcons.cash,
      AppBadgeTone.info,
    ),
    _item(
      'payment:unset',
      FinanceMasterKeys.notSet,
      AppIcons.cash,
      AppBadgeTone.neutral,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final status = ListStatsBar<String>(
      items: _statusItems,
      selected: query.active == null ? 'status:all' : query.active! ? 'status:active' : 'status:inactive',
      loading: state.loading,
      onSelected: onSelected,
    );
    if (kind == FinanceMasterKind.expenseCategory) return status;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        status,
        ListStatsBar<String>(
          items: _appliesItems,
          selected: query.appliesTo == null ? null : 'applies:${query.appliesTo}',
          loading: state.loading,
          onSelected: onSelected,
        ),
        ListStatsBar<String>(
          items: _paymentItems,
          selected: query.paymentTypeUnset ? 'payment:unset' : query.paymentType == null ? null : 'payment:${query.paymentType}',
          loading: state.loading,
          onSelected: onSelected,
        ),
      ],
    );
  }
}
