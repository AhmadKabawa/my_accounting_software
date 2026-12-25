import 'package:flutter/material.dart';

import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_text.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_reference_data.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/localization/purchasing_invoice_keys.dart';

PurchasingInvoiceKeys documentLabel(PurchaseInvoiceStatus status) =>
    switch (status) {
      PurchaseInvoiceStatus.draft => PurchasingInvoiceKeys.draft,
      PurchaseInvoiceStatus.posted => PurchasingInvoiceKeys.posted,
      PurchaseInvoiceStatus.cancelled => PurchasingInvoiceKeys.cancelled,
    };

PurchasingInvoiceKeys paymentLabel(PurchaseInvoicePaymentStatus status) =>
    switch (status) {
      PurchaseInvoicePaymentStatus.unpaid => PurchasingInvoiceKeys.unpaid,
      PurchaseInvoicePaymentStatus.partial => PurchasingInvoiceKeys.partial,
      PurchaseInvoicePaymentStatus.paid => PurchasingInvoiceKeys.paid,
    };

class PurchaseDocumentBadge extends StatelessWidget {
  const PurchaseDocumentBadge(this.status, {super.key});

  final PurchaseInvoiceStatus status;

  @override
  Widget build(BuildContext context) => AppBadge(
    label: documentLabel(status),
    tone: switch (status) {
      PurchaseInvoiceStatus.draft => AppBadgeTone.neutral,
      PurchaseInvoiceStatus.posted => AppBadgeTone.success,
      PurchaseInvoiceStatus.cancelled => AppBadgeTone.error,
    },
  );
}

class PurchasePaymentBadge extends StatelessWidget {
  const PurchasePaymentBadge(this.status, {super.key});

  final PurchaseInvoicePaymentStatus status;

  @override
  Widget build(BuildContext context) => AppBadge(
    label: paymentLabel(status),
    tone: switch (status) {
      PurchaseInvoicePaymentStatus.unpaid => AppBadgeTone.warning,
      PurchaseInvoicePaymentStatus.partial => AppBadgeTone.info,
      PurchaseInvoicePaymentStatus.paid => AppBadgeTone.success,
    },
  );
}

/// Display only persisted amounts using the corresponding currency metadata.
/// No conversion, exchange-rate estimation or average costing.
class PurchaseAmountText extends StatelessWidget {
  const PurchaseAmountText(
    this.money,
    this.currency, {
    super.key,
    this.secondary,
    this.displayMode = AppMoneyDisplayMode.primaryOnly,
  });

  final Money money;
  final PurchaseCurrencyOption? currency;
  final AppMoneySecondary? secondary;
  final AppMoneyDisplayMode displayMode;

  @override
  Widget build(BuildContext context) {
    final option = currency;
    if (option == null || option.id != money.currencyId) {
      return const AppText(CommonKeys.noValue);
    }
    return AppMoneyText(
      money: money,
      secondary: secondary,
      displayMode: displayMode,
      currency: CurrencyDisplay.fromRounding(
        option.rounding,
        currencyId: option.id,
        label: option.code,
      ),
    );
  }
}

/// A posted total uses its own book snapshot. Drafts may display a current
/// equivalent supplied by the list's batch without changing the saved draft.
class PurchaseListTotalText extends StatelessWidget {
  const PurchaseListTotalText(this.invoice, {super.key});
  final PurchaseInvoice invoice;

  @override
  Widget build(BuildContext context) {
    final native = invoice.currency;
    if (native == null || native.id != invoice.total.currencyId) {
      return const AppText(CommonKeys.noValue);
    }
    if (invoice.isDraft) {
      return AppBatchedMoneyText(
        money: invoice.total,
        currency: CurrencyDisplay.fromRounding(
          native.rounding,
          currencyId: native.id,
          label: native.code,
        ),
      );
    }

    final base = invoice.baseCurrency;
    final mode = AppMoneyDisplayPreferences.maybeOf(context)?.preferences?.mode;
    final equivalent =
        invoice.isPosted &&
            base != null &&
            base.id != native.id &&
            invoice.totalBase.currencyId == base.id
        ? AppMoneySecondary(
            money: invoice.totalBase,
            currency: CurrencyDisplay.fromRounding(
              base.rounding,
              currencyId: base.id,
              label: base.code,
            ),
          )
        : null;
    return PurchaseAmountText(
      invoice.total,
      native,
      secondary: equivalent,
      displayMode: mode ?? AppMoneyDisplayMode.primaryOnly,
    );
  }
}
