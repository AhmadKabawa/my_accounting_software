import 'package:flutter/widgets.dart';

import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/features/sales/domain/sales_line_groups.dart';
import 'sales_product_group.dart';

import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/value_or_dash.dart';
import 'package:accounting_software/app/features/sales/domain/sales_history.dart';
import 'package:accounting_software/app/features/sales/presentation/localization/sales_keys.dart';
import 'package:accounting_software/app/features/sales/presentation/routing/sales_routes.dart';
import 'sales_values.dart';
import 'sales_document_line.dart';

List<AppPageSection> salesDetailSections(
  BuildContext context,
  SalesHistoryDocument document, {
  required bool returns,
}) {
  final row = document.row;
  final groups = groupSalesLines(
    document.lines,
    identity: (line) => (line.productId, line.id),
  );
  return [
    AppPageSection(
      titleKey: SalesKeys.items,
      children: [
        for (final lines in groups)
          if (lines.length == 1)
            SalesDocumentLine(
              key: ValueKey(lines.single.id),
              row: row,
              line: lines.single,
            )
          else
            SalesProductGroup(
              key: ValueKey(('product', lines.first.productId)),
              name: lines.first.product,
              lineCount: lines.length,
              total: saleAmount(
                row,
                value: Money.sum(
                  row.currency.currencyId,
                  lines.map((line) => line.net),
                ),
              ),
              children: [
                for (final line in lines)
                  SalesDocumentLine(
                    key: ValueKey(line.id),
                    row: row,
                    line: line,
                    insideGroup: true,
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
              AppDetailField(SalesKeys.date, salesDate(context, payment.date)),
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
                    onPressed: () => SalesRoutes.push(
                      context,
                      SalesRoutes.postedReturn(previous.id),
                    ),
                  ),
                ),
                AppDetailField(
                  SalesKeys.date,
                  salesDate(context, previous.date),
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
                  onPressed: () => SalesRoutes.push(
                    context,
                    SalesRoutes.invoice(row.saleId),
                  ),
                ),
              ),
            AppDetailField(SalesKeys.date, salesDate(context, row.date)),
            AppDetailField(SalesKeys.branch, AppText.raw(row.branch)),
            AppDetailField(SalesKeys.cashier, ValueOrDash(value: row.cashier)),
            AppDetailField(
              SalesKeys.customer,
              ValueOrDash(value: row.customer),
            ),
            if (row.sessionId case final shift?)
              AppDetailField(SalesKeys.shift, saleNumber(shift.toString())),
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
                  salesDate(context, date, dateOnly: true),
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
