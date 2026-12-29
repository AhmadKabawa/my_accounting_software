import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/sticky_summary_bar/sticky_summary_bar.dart';

import '../../cubit/purchase_invoice_form_state.dart';
import '../../localization/purchase_entry_keys.dart';
import '../../localization/purchasing_invoice_keys.dart';
import '../purchase_invoice_values.dart';

Widget purchaseFormTotals(PurchaseInvoiceFormReady state) {
  final form = state.form;
  if (form.lines.isEmpty) return const SizedBox.shrink();
  final total = form.previewTotal;
  final base = state.baseCurrency;
  return StickySummaryBar(
    items: [
      StickySummaryItem(
        label: PurchaseEntryKeys.linesCount,
        value: AppText.raw('${form.lines.length}'),
      ),
      StickySummaryItem(
        label: PurchaseEntryKeys.totalQuantity,
        value: AppText.raw('${form.totalQuantity}'),
      ),
      if (total != null)
        StickySummaryItem(
          label: PurchasingInvoiceKeys.total,
          value: PurchaseAmountText(total, form.currency),
        ),
      if (base != null && !state.isBaseCurrency)
        if (form.previewBaseTotal(base) case final baseTotal?)
          StickySummaryItem(
            label: PurchaseEntryKeys.estimatedBaseTotal,
            value: PurchaseAmountText(baseTotal, base),
          ),
    ],
  );
}
