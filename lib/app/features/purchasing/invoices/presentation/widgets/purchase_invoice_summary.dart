import 'package:accounting_software/app/features/purchasing/invoices/presentation/localization/purchase_entry_keys.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/presentation/widgets/sticky_summary_bar/sticky_summary_bar.dart';
import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_text.dart';
import '../../domain/purchase_invoice.dart';
import '../localization/purchasing_invoice_keys.dart';
import 'purchase_invoice_values.dart';

class PurchaseInvoiceSummary extends StatelessWidget {
  const PurchaseInvoiceSummary({
    super.key,
    required this.invoice,
    this.displayMode,
  });

  final PurchaseInvoice invoice;
  final AppMoneyDisplayMode? displayMode;

  @override
  Widget build(BuildContext context) {
    final mode = displayMode;
    final base = invoice.baseCurrency;
    final showHistoricalEquivalent =
        mode != null &&
        invoice.status == PurchaseInvoiceStatus.posted &&
        invoice.currency != null &&
        base != null &&
        invoice.total.currencyId != base.id &&
        invoice.totalBase.currencyId == base.id;
    return StickySummaryBar(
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
          value: PurchaseAmountText(
            invoice.total,
            invoice.currency,
            displayMode: mode ?? AppMoneyDisplayMode.primaryOnly,
            secondary: showHistoricalEquivalent
                ? AppMoneySecondary(
                    money: invoice.totalBase,
                    currency: CurrencyDisplay.fromRounding(
                      base.rounding,
                      currencyId: base.id,
                      label: base.code,
                    ),
                  )
                : null,
          ),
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
        else if (!showHistoricalEquivalent)
          StickySummaryItem(
            label: PurchasingInvoiceKeys.totalBase,
            value: PurchaseAmountText(invoice.totalBase, invoice.baseCurrency),
          ),
      ],
    );
  }
}
