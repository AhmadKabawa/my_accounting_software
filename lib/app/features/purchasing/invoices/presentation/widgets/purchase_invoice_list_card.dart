import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/value_or_dash.dart';
import '../../domain/purchase_invoice.dart';
import '../localization/purchasing_invoice_keys.dart';
import 'purchase_invoice_values.dart';

String? purchaseInvoiceBranchName(
  BuildContext context,
  PurchaseInvoice invoice,
) => context
    .watch<AccessCubit>()
    .state
    .snapshot
    ?.viewableBranches
    .where((branch) => branch.id == invoice.branchId)
    .firstOrNull
    ?.name;

class PurchaseInvoiceListCard extends StatelessWidget {
  const PurchaseInvoiceListCard({
    super.key,
    required this.invoice,
    required this.onTap,
  });

  final PurchaseInvoice invoice;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppCard(
    onTap: onTap,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.sm,
      children: [
        _InvoiceCardField(
          PurchasingInvoiceKeys.invoiceNumber,
          ValueOrDash(
            value: invoice.invoiceNumber,
            type: AppTextType.titleSmall,
          ),
        ),
        Wrap(
          spacing: context.ui.spacing.md,
          runSpacing: context.ui.spacing.sm,
          children: [
            _InvoiceCardField(
              PurchasingInvoiceKeys.systemId,
              AppText.raw('${invoice.id}'),
            ),
            _InvoiceCardField(
              PurchasingInvoiceKeys.supplier,
              ValueOrDash(value: invoice.supplierName),
            ),
            _InvoiceCardField(
              PurchasingInvoiceKeys.branch,
              ValueOrDash(value: purchaseInvoiceBranchName(context, invoice)),
            ),
          ],
        ),
        Wrap(
          spacing: context.ui.spacing.md,
          runSpacing: context.ui.spacing.sm,
          children: [
            _InvoiceCardField(
              PurchasingInvoiceKeys.invoiceDate,
              AppDateText(value: invoice.invoiceDate, dateOnly: true),
            ),
            if (invoice.dueDate case final dueDate?)
              _InvoiceCardField(
                PurchasingInvoiceKeys.dueDate,
                AppDateText(value: dueDate, dateOnly: true),
              ),
          ],
        ),
        Wrap(
          spacing: context.ui.spacing.sm,
          runSpacing: context.ui.spacing.xs,
          children: [
            PurchaseDocumentBadge(invoice.status),
            PurchasePaymentBadge(invoice.paymentStatus),
          ],
        ),
        _InvoiceCardField(
          PurchasingInvoiceKeys.total,
          PurchaseListTotalText(invoice),
        ),
      ],
    ),
  );
}

class _InvoiceCardField extends StatelessWidget {
  const _InvoiceCardField(this.label, this.value);

  final AppKey label;
  final Widget value;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      AppText(label, type: AppTextType.bodySmall),
      value,
    ],
  );
}
