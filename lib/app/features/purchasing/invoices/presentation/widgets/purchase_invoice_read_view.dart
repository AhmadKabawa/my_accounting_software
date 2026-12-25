import 'package:accounting_software/app/features/purchasing/invoices/presentation/localization/purchase_entry_keys.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/product_line/product_line_document_adapter.dart';
import 'purchase_invoice_grouped_lines.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/product_tasks/product_task_launcher.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:flutter/material.dart';

import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/value_or_dash.dart';
import 'package:accounting_software/app/core/presentation/widgets/status_stepper/status_stepper.dart';
import 'package:accounting_software/app/core/presentation/widgets/sticky_summary_bar/sticky_summary_bar.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_access.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/localization/purchasing_invoice_keys.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/widgets/purchase_invoice_values.dart';

/// Presentation of server-persisted values. Document mutations are intentionally
/// separate from this read-only component.
class PurchaseInvoiceReadView extends StatelessWidget {
  const PurchaseInvoiceReadView({
    super.key,
    required this.invoice,
    required this.access,
    this.groupActionsBuilder,
  });

  final PurchaseInvoice invoice;
  final AccessSnapshot access;
  final Widget Function(int productId, List<PurchaseInvoiceItem> items)?
  groupActionsBuilder;

  @override
  Widget build(BuildContext context) {
    final canReadCosts = PurchaseInvoiceAccess.can(
      access,
      PurchaseInvoiceAccess.costsPermission,
    );
    final cancelled = invoice.status == PurchaseInvoiceStatus.cancelled;
    final grouped = sl.isRegistered<ProductLineDocumentAdapter>();
    final branch = access.viewableBranches
        .where((branch) => branch.id == invoice.branchId)
        .firstOrNull;
    return Column(
      spacing: context.ui.spacing.mdLg,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (groupActionsBuilder == null)
          const InlineBanner(messageKey: PurchasingInvoiceKeys.readOnly),
        StatusStepper(
          steps: [
            const StatusStep(label: PurchasingInvoiceKeys.draft),
            if (cancelled)
              const StatusStep(
                label: PurchasingInvoiceKeys.cancelled,
                hasError: true,
              )
            else
              const StatusStep(label: PurchasingInvoiceKeys.posted),
          ],
          currentIndex: invoice.isDraft ? 0 : 1,
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: context.ui.spacing.sm,
                runSpacing: context.ui.spacing.xs,
                children: [
                  PurchaseDocumentBadge(invoice.status),
                  PurchasePaymentBadge(invoice.paymentStatus),
                ],
              ),
              context.ui.spacing.gap(AppSpacing.md, axis: Axis.vertical),
              Wrap(
                spacing: context.ui.spacing.lg,
                runSpacing: context.ui.spacing.md,
                children: [
                  _Field(
                    PurchasingInvoiceKeys.systemId,
                    AppText.raw(invoice.id.toString()),
                  ),
                  _Field(
                    PurchasingInvoiceKeys.invoiceNumber,
                    ValueOrDash(value: invoice.invoiceNumber),
                  ),
                  _Field(
                    PurchasingInvoiceKeys.supplier,
                    ValueOrDash(value: invoice.supplierName),
                  ),
                  _Field(
                    PurchasingInvoiceKeys.branch,
                    ValueOrDash(value: branch?.name),
                  ),
                  _Field(
                    PurchasingInvoiceKeys.invoiceDate,
                    AppDateText(value: invoice.invoiceDate, dateOnly: true),
                  ),
                  _Field(
                    PurchasingInvoiceKeys.dueDate,
                    AppDateText(value: invoice.dueDate, dateOnly: true),
                  ),
                  _Field(
                    PurchasingInvoiceKeys.currency,
                    ValueOrDash(value: invoice.currency?.code),
                  ),
                  _Field(
                    PurchasingInvoiceKeys.exchangeRate,
                    AppText.raw(invoice.exchangeRate.toString()),
                  ),
                ],
              ),
              if (invoice.notes != null) ...[
                context.ui.spacing.gap(AppSpacing.md, axis: Axis.vertical),
                _Field(
                  PurchasingInvoiceKeys.notes,
                  ValueOrDash(value: invoice.notes),
                ),
              ],
            ],
          ),
        ),
        if (invoice.items.isNotEmpty)
          const AppText(
            PurchasingInvoiceKeys.invoiceLines,
            type: AppTextType.titleMedium,
          ),
        if (invoice.items.isEmpty)
          const InlineBanner(messageKey: PurchasingInvoiceKeys.noLines),
        if (grouped && invoice.items.isNotEmpty)
          PurchaseInvoiceGroupedLines(
            invoice: invoice,
            showCosts: canReadCosts,
            groupActionsBuilder: groupActionsBuilder,
            itemBuilder: (context, item) =>
                _item(context, item, canReadCosts, showCostAction: false),
          )
        else
          for (final item in invoice.items) _item(context, item, canReadCosts),
        StickySummaryBar(
          items: [
            StickySummaryItem(
              label: PurchasingInvoiceKeys.subtotalAfterLineDiscounts,
              value: PurchaseAmountText(
                invoice.subtotalAfterLineDiscounts,
                invoice.currency,
              ),
            ),
            StickySummaryItem(
              label: PurchasingInvoiceKeys.discount,
              value: PurchaseAmountText(invoice.discount, invoice.currency),
            ),
            StickySummaryItem(
              label: PurchasingInvoiceKeys.tax,
              value: PurchaseAmountText(invoice.tax, invoice.currency),
            ),
            StickySummaryItem(
              label: PurchasingInvoiceKeys.total,
              value: PurchaseAmountText(invoice.total, invoice.currency),
            ),
            // The server writes total_base when it posts; a draft shows an
            // estimate from its stored rate instead of a misleading zero.
            if (invoice.isDraft && invoice.baseCurrency != null)
              StickySummaryItem(
                label: PurchaseEntryKeys.estimatedBaseTotal,
                value: PurchaseAmountText(
                  Money(
                    invoice.baseCurrency!.rounding.apply(
                      invoice.total.amount * invoice.exchangeRate,
                    ),
                    invoice.baseCurrency!.id,
                  ),
                  invoice.baseCurrency,
                ),
              )
            else
              StickySummaryItem(
                label: PurchasingInvoiceKeys.totalBase,
                value: PurchaseAmountText(
                  invoice.totalBase,
                  invoice.baseCurrency,
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _item(
    BuildContext context,
    PurchaseInvoiceItem item,
    bool canReadCosts, {
    bool showCostAction = true,
  }) => AppCard(
    child: Wrap(
      spacing: context.ui.spacing.lg,
      runSpacing: context.ui.spacing.md,
      children: [
        _Field(
          PurchasingInvoiceKeys.variant,
          ValueOrDash(value: item.sku ?? item.variantLabel),
        ),
        _Field(
          PurchasingInvoiceKeys.variantId,
          AppText.raw(item.variantId.toString()),
        ),
        _Field(
          PurchasingInvoiceKeys.warehouseId,
          AppText.raw(item.warehouseId.toString()),
        ),
        _Field(
          PurchasingInvoiceKeys.quantity,
          AppText.raw(item.quantity.toString()),
        ),
        if (canReadCosts)
          if (item.unitCost case final unitCost?)
            _Field(
              PurchasingInvoiceKeys.unitCost,
              PurchaseAmountText(unitCost, invoice.currency),
            ),
        _Field(
          PurchasingInvoiceKeys.discount,
          PurchaseAmountText(item.discount, invoice.currency),
        ),
        _Field(
          PurchasingInvoiceKeys.tax,
          PurchaseAmountText(item.tax, invoice.currency),
        ),
        if (canReadCosts)
          if (item.totalCost case final totalCost?)
            _Field(
              PurchasingInvoiceKeys.total,
              PurchaseAmountText(totalCost, invoice.currency),
            ),
        if (showCostAction &&
            canReadCosts &&
            item.productId != null &&
            item.productId! > 0 &&
            sl.isRegistered<ProductTaskLauncher>() &&
            sl<ProductTaskLauncher>().canOpenCost)
          AppButton(
            PurchasingInvoiceKeys.productCost,
            variant: AppButtonVariant.outlined,
            size: AppButtonSize.small,
            onPressed: () => sl<ProductTaskLauncher>().openCost(
              context,
              productId: item.productId!,
              variantId: item.variantId,
            ),
          ),
      ],
    ),
  );
}

class _Field extends StatelessWidget {
  const _Field(this.label, this.value);

  final AppKey label;
  final Widget value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      AppText(label, type: AppTextType.bodySmall),
      value,
    ],
  );
}
