import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/value_or_dash.dart';
import 'package:accounting_software/app/features/sales/domain/sales_history.dart';
import 'package:accounting_software/app/features/sales/presentation/localization/sales_keys.dart';
import 'package:accounting_software/app/features/sales/presentation/routing/sales_routes.dart';
import 'sales_values.dart';

List<AppPageSection> salesDetailSections(
  BuildContext context,
  SalesHistoryDocument document, {
  required bool returns,
}) {
  final row = document.row;
  return [
    AppPageSection(
      titleKey: SalesKeys.items,
      children: [
        for (final line in document.lines)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: context.ui.spacing.sm,
            children: [
              AppText.raw(line.product, type: AppTextType.titleMedium),
              AppText.raw([?line.sku, ?line.color, ?line.size].join(' · ')),
              AppDetailFields(
                fields: [
                  AppDetailField(
                    SalesKeys.quantity,
                    AppText.raw(line.quantity.toString()),
                  ),
                  if (line.returned case final quantity?)
                    AppDetailField(
                      SalesKeys.returned,
                      AppText.raw(quantity.toString()),
                    ),
                  AppDetailField(
                    SalesKeys.unitPrice,
                    saleAmount(row, value: line.price),
                  ),
                  if (line.discount case final discount?)
                    AppDetailField(
                      SalesKeys.discount,
                      saleAmount(row, value: discount),
                    ),
                  AppDetailField(
                    SalesKeys.net,
                    saleAmount(row, value: line.net),
                  ),
                  if (line.condition case final condition?)
                    AppDetailField(
                      SalesKeys.condition,
                      AppText(conditionLabel(condition)),
                    ),
                  if (line.reason case final reason?)
                    AppDetailField(SalesKeys.reason, AppText.raw(reason)),
                  if (line.restock case final restock?)
                    AppDetailField(
                      SalesKeys.restock,
                      AppText(
                        restock
                            ? SalesKeys.returnedToStock
                            : SalesKeys.noStockMovement,
                      ),
                    ),
                ],
              ),
            ],
          ),
      ],
    ),
    AppPageSection(
      titleKey: SalesKeys.payments,
      children: [
        if (document.paymentsHidden)
          const AppText(SalesKeys.paymentsHidden)
        else if (document.payments.isEmpty)
          const AppText(SalesKeys.noPayments),
        for (final payment in document.payments)
          AppDetailFields(
            fields: [
              AppDetailField(
                SalesKeys.number,
                AppText.raw(payment.reference ?? payment.id.toString()),
              ),
              AppDetailField(SalesKeys.method, AppText(paymentMethod(payment))),
              AppDetailField(SalesKeys.date, AppDateText(value: payment.date)),
              AppDetailField(
                SalesKeys.amount,
                saleAmount(row, value: payment.amount),
              ),
            ],
          ),
      ],
    ),
    if (!returns)
      AppPageSection(
        titleKey: SalesKeys.returns,
        children: [
          if (document.returns.isEmpty) const AppText(SalesKeys.noReturns),
          for (final previous in document.returns)
            AppDetailFields(
              fields: [
                AppDetailField(
                  SalesKeys.number,
                  AppButton.raw(
                    previous.number,
                    variant: AppButtonVariant.outlined,
                    onPressed: () =>
                        context.push(SalesRoutes.postedReturn(previous.id)),
                  ),
                ),
                AppDetailField(
                  SalesKeys.date,
                  AppDateText(value: previous.date),
                ),
                AppDetailField(
                  SalesKeys.refundMethod,
                  AppText(refundLabel(previous.method)),
                ),
                AppDetailField(
                  SalesKeys.amount,
                  saleAmount(row, value: previous.amount),
                ),
              ],
            ),
        ],
      ),
    AppPageSection(
      titleKey: SalesKeys.information,
      children: [
        AppDetailFields(
          fields: [
            if (returns)
              AppDetailField(
                SalesKeys.originalInvoice,
                AppButton.raw(
                  row.invoiceNumber,
                  variant: AppButtonVariant.outlined,
                  onPressed: () =>
                      context.push(SalesRoutes.invoice(row.saleId)),
                ),
              ),
            AppDetailField(SalesKeys.date, AppDateText(value: row.date)),
            AppDetailField(SalesKeys.branch, AppText.raw(row.branch)),
            AppDetailField(SalesKeys.cashier, ValueOrDash(value: row.cashier)),
            AppDetailField(
              SalesKeys.customer,
              ValueOrDash(value: row.customer),
            ),
            if (row.sessionId case final shift?)
              AppDetailField(SalesKeys.shift, AppText.raw(shift.toString())),
            if (document.notes case final notes?)
              AppDetailField(SalesKeys.notes, AppText.raw(notes)),
            if (!returns) ...[
              AppDetailField(
                SalesKeys.invoiceCode,
                ValueOrDash(value: document.invoiceCode),
              ),
              if (document.dueDate case final date?)
                AppDetailField(
                  SalesKeys.dueDate,
                  AppDateText(value: date, dateOnly: true),
                ),
              AppDetailField(
                SalesKeys.subtotal,
                saleAmount(row, value: document.subtotal),
              ),
              AppDetailField(
                SalesKeys.discount,
                saleAmount(row, value: document.discount),
              ),
              AppDetailField(
                SalesKeys.tax,
                saleAmount(row, value: document.tax),
              ),
            ],
          ],
        ),
      ],
    ),
  ];
}
