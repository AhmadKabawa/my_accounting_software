import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_query_stats.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/localization/purchasing_invoice_keys.dart';
import 'purchase_invoice_filters.dart';

Widget purchaseInvoiceCounts(PurchaseInvoiceFilterSlot slot) {
  final query = slot.state.query;
  final cubit = slot.cubit;
  return ListQueryStats<PurchaseInvoiceStatus>(
    requestKey: (
      cubit,
      query.search,
      query.supplierId,
      query.branchId,
      query.dateFrom,
      query.dateTo,
      query.paymentStatus,
    ),
    refreshing: slot.state.isRefreshing,
    selected: query.documentStatus,
    onSelected: (status) =>
        cubit.setDocumentStatus(query.documentStatus == status ? null : status),
    items: const [
      StatItem(
        labelKey: PurchasingInvoiceKeys.draft,
        value: null,
        icon: AppIcons.edit,
        tone: AppBadgeTone.warning,
        filter: PurchaseInvoiceStatus.draft,
      ),
      StatItem(
        labelKey: PurchasingInvoiceKeys.posted,
        value: null,
        icon: AppIcons.check,
        tone: AppBadgeTone.success,
        filter: PurchaseInvoiceStatus.posted,
      ),
      StatItem(
        labelKey: PurchasingInvoiceKeys.cancelled,
        value: null,
        icon: AppIcons.close,
        tone: AppBadgeTone.neutral,
        filter: PurchaseInvoiceStatus.cancelled,
      ),
    ],
    loadCounts: () => cubit.countByStatus(query),
  );
}
