import 'package:flutter/material.dart';

import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../../cubit/purchase_invoice_form_cubit.dart';
import '../../cubit/purchase_invoice_form_state.dart';
import '../../localization/purchase_entry_keys.dart';

/// Explicitly enables a permission-gated override of the server quote.
class PurchaseRateMode extends StatelessWidget {
  const PurchaseRateMode({super.key, required this.state, required this.cubit});

  final PurchaseInvoiceFormReady state;
  final PurchaseInvoiceFormCubit cubit;

  String _hint(BuildContext context) {
    if (state.manualRate) {
      return PurchaseEntryKeys.rateManual.tr(context: context);
    }
    final date = state.rateDate;
    if (date != null) {
      return PurchaseEntryKeys.rateApproved.tr(
        context: context,
        namedArgs: {
          'date': MaterialLocalizations.of(context).formatShortDate(date),
        },
      );
    }
    return PurchaseEntryKeys.rateRequired.tr(context: context);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      AppSwitch(
        labelKey: PurchaseEntryKeys.manualRate,
        value: state.manualRate,
        onChanged: state.saving || state.blocked || state.fxQuote == null
            ? null
            : cubit.setManualRate,
      ),
      AppText.raw(_hint(context), type: AppTextType.bodySmall),
    ],
  );
}
