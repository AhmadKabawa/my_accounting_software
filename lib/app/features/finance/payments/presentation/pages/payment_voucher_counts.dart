import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_stats_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher_list_query.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/cubit/payment_vouchers_list_cubit.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/localization/payment_voucher_keys.dart';

/// Uses server counts until the monetary summary RPC is deployed.
class PaymentVoucherCounts extends StatefulWidget {
  const PaymentVoucherCounts({
    super.key,
    required this.cubit,
    required this.query,
    required this.refreshing,
  });

  final PaymentVouchersListCubit cubit;
  final PaymentVoucherListQuery query;
  final bool refreshing;

  @override
  State<PaymentVoucherCounts> createState() => _PaymentVoucherCountsState();
}

class _PaymentVoucherCountsState extends State<PaymentVoucherCounts> {
  static const cards = [
    (
      PaymentVoucherStatusFilter.draft,
      PaymentVoucherKeys.draft,
      AppIcons.edit,
      AppBadgeTone.warning,
    ),
    (
      PaymentVoucherStatusFilter.posted,
      PaymentVoucherKeys.posted,
      AppIcons.check,
      AppBadgeTone.success,
    ),
    (
      PaymentVoucherTypeFilter.supplierPayment,
      PaymentVoucherKeys.supplierPayment,
      AppIcons.payment,
      AppBadgeTone.info,
    ),
    (
      PaymentVoucherTypeFilter.customerReceipt,
      PaymentVoucherKeys.customerReceipt,
      AppIcons.payment,
      AppBadgeTone.info,
    ),
  ];

  late Future<List<int?>> _counts;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant PaymentVoucherCounts oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.cubit != oldWidget.cubit ||
        _scope(widget.query) != _scope(oldWidget.query) ||
        (oldWidget.refreshing && !widget.refreshing)) {
      _load();
    }
  }

  Object _scope(PaymentVoucherListQuery q) => (
    q.branchId,
    q.search,
    q.partyId,
    q.financialAccountId,
    q.dateFrom,
    q.dateTo,
    q.status,
    q.type,
  );

  void _load() {
    final q = widget.query.copyWith(page: 1, pageSize: 1);
    _counts = Future.wait([
      for (final (filter, _, _, _) in cards)
        widget.cubit
            .fetch(switch (filter) {
              final PaymentVoucherStatusFilter status => q.copyWith(
                status: status,
              ),
              final PaymentVoucherTypeFilter type => q.copyWith(type: type),
              _ => q,
            })
            .then(
              (result) => result.fold(
                (_) => null,
                (page) => page.totalIsExact ? page.totalCount : null,
              ),
            ),
    ]);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<int?>>(
    key: ValueKey(_counts),
    future: _counts,
    builder: (context, snapshot) => ListStatsBar<Enum>.standard(
      items: [
        for (final (index, (filter, label, icon, tone)) in cards.indexed)
          StatItem(
            labelKey: label,
            value: snapshot.data?[index]?.toString(),
            icon: icon,
            tone: tone,
            filter: snapshot.data?[index] == null ? null : filter,
          ),
      ],
      onSelected: (selection) {
        switch (selection) {
          case final PaymentVoucherStatusFilter status:
            widget.cubit.setStatus(
              widget.query.status == status
                  ? PaymentVoucherStatusFilter.all
                  : status,
            );
          case final PaymentVoucherTypeFilter type:
            widget.cubit.setType(
              widget.query.type == type ? PaymentVoucherTypeFilter.all : type,
            );
        }
      },
      selected: widget.query.status != PaymentVoucherStatusFilter.all
          ? widget.query.status
          : widget.query.type == PaymentVoucherTypeFilter.all
          ? null
          : widget.query.type,
      loading: snapshot.connectionState == ConnectionState.waiting,
    ),
  );
}
