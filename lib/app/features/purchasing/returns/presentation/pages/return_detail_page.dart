import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/value_or_dash.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';
import 'package:accounting_software/app/features/inventory/presentation/routing/inventory_routes.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/routing/purchase_invoices_routes.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../domain/purchase_return.dart';
import '../../domain/return_access.dart';
import '../routing/returns_routes.dart';
import '../widgets/return_values.dart';

class ReturnDetail extends StatelessWidget {
  const ReturnDetail({
    super.key,
    required this.record,
    required this.lines,
    required this.access,
  });
  final PurchaseReturn record;
  final List<ReturnLine> lines;
  final ReturnAccess access;

  @override
  Widget build(BuildContext context) {
    final warehouse = access.snapshot?.warehouses
        .where((w) => w.id == record.warehouse)
        .firstOrNull;
    final branch = access.branches
        .where((b) => b.id == record.branch)
        .firstOrNull;
    final costs = access.can(ReturnAccess.costs);
    return DetailPageTemplate(
      titleKey: ReturnKeys.details,
      breadcrumb: ReturnsRoutes.breadcrumb(context, document: true),
      detailHeader: AppDetailHeader(
        titleKey: ReturnKeys.details,
        status: returnStatus(record.status),
        identity: AppText.raw(record.number),
        amount: costs
            ? returnAmount(
                record.amount,
                record.currencyCode,
                saved: true,
                textType: AppTextType.amountKpi,
              )
            : null,
        actions: [
          if (access.can(ReturnAccess.invoiceRead))
            AppButton(
              ReturnKeys.invoice,
              variant: AppButtonVariant.outlined,
              onPressed: () => context.push(
                PurchaseInvoicesRoutes.detailPath(record.invoiceId),
              ),
            ),
          if (record.refundId case final id?
              when access.can(ReturnAccess.payments))
            AppButton(
              ReturnKeys.voucher,
              variant: AppButtonVariant.outlined,
              onPressed: () => context.push(FinanceRoutes.paymentPath(id)),
            ),
        ],
      ),
      sections: [
        AppPageSection(
          children: [
            AppDetailFields(
              fields: [
                AppDetailField(
                  ReturnKeys.invoice,
                  ValueOrDash(value: record.invoiceNumber),
                ),
                AppDetailField(
                  ReturnKeys.supplier,
                  ValueOrDash(value: record.supplier),
                ),
                AppDetailField(
                  ReturnKeys.branch,
                  ValueOrDash(value: branch?.name),
                ),
                AppDetailField(
                  ReturnKeys.warehouse,
                  ValueOrDash(value: warehouse?.name),
                ),
                AppDetailField(
                  ReturnKeys.date,
                  AppDateText(value: record.date, dateOnly: true),
                ),
                AppDetailField(
                  ReturnKeys.settlement,
                  AppText(settlementLabel(record.settlement)),
                ),
                AppDetailField(
                  ReturnKeys.reason,
                  ValueOrDash(value: record.reason),
                ),
                if (record.notes != null)
                  AppDetailField(
                    ReturnKeys.notes,
                    ValueOrDash(value: record.notes),
                  ),
              ],
            ),
            if (costs && record.status == ReturnStatus.draft)
              const AppText(ReturnKeys.draftAmount),
          ],
        ),
        AppPageSection(
          titleKey: ReturnKeys.lines,
          children: [
            if (lines.isEmpty) const AppText(ReturnKeys.noLines),
            for (final line in lines) ...[
              ValueOrDash(value: line.label),
              ReturnField(
                ReturnKeys.quantity,
                AppText.raw(line.quantity.toString()),
              ),
              if (costs && line.cost != null)
                ReturnField(
                  ReturnKeys.unitCost,
                  returnAmount(line.cost, record.currencyCode, saved: true),
                ),
              if (record.status == ReturnStatus.posted &&
                  access.can(const Permission('inventory.view')))
                AppButton(
                  ReturnKeys.movement,
                  variant: AppButtonVariant.outlined,
                  onPressed: () =>
                      context.push(InventoryRoutes.historyPath(line.variantId)),
                ),
            ],
          ],
        ),
      ],
    );
  }
}
