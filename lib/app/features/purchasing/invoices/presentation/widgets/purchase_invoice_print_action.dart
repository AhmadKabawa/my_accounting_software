import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/money_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import '../cubit/purchase_invoice_print_cubit.dart';
import '../localization/purchasing_invoice_keys.dart';

class PurchaseInvoicePrintAction extends StatelessWidget {
  const PurchaseInvoicePrintAction({super.key, required this.id, required this.enabled});
  final int id;
  final bool enabled;

  @override
  Widget build(BuildContext context) => AppButton(
    PurchasingInvoiceKeys.printInvoice,
    variant: AppButtonVariant.outlined,
    onPressed: enabled ? () => showAppFormDialog<bool>(
      context, (_) => BlocProvider(
        create: (_) => sl<PurchaseInvoicePrintCubit>()..load(id),
        child: _PurchasePrintDialog(id: id),
      ),
    ) : null,
  );
}

class _PurchasePrintDialog extends StatelessWidget {
  const _PurchasePrintDialog({required this.id});
  final int id;
  @override
  Widget build(BuildContext context) => BlocBuilder<PurchaseInvoicePrintCubit, PurchasePrintState>(
    builder: (context,state) {
      final cubit = context.read<PurchaseInvoicePrintCubit>();
      final data = state.data;
      return AppFormDialog(
        titleKey: PurchasingInvoiceKeys.printInvoice,
        saveLabelKey: PurchasingInvoiceKeys.printInvoice,
        requireDirtyToSave:false, busy:state.busy,
        saveEnabled:!state.busy && data != null && state.failure == null,
        onSave: () => cubit.print(
          title:PurchasingInvoiceKeys.title.tr(context:context),
          missingRate:MoneyKeys.rateUnavailable.tr(context:context),
          unknownRateTime:PurchasingInvoiceKeys.rateTimeUnknown.tr(context:context),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: context.ui.spacing.sm,
          children: [
            if (state.busy) const LinearProgressIndicator(),
            if (state.failure != null) ...[
              AppText(state.failure!.messageKey),
              AppButton(PurchasingInvoiceKeys.printRetry, onPressed: state.busy ? null :
                () => cubit.load(id,data?.selectedCurrencies ?? const [])),
            ],
            if (data != null) ...[
              const AppText(PurchasingInvoiceKeys.printCurrencyHint),
              CoreEntityPickerField<int>(
                label: PurchasingInvoiceKeys.currency.tr(context:context),
                selectionMode: AppEntitySelectionMode.multi, maxSelected:2,
                selected: data.selectedCurrencies, clearable:false, enabled:!state.busy,
                options: [for (final cur in data.currencies.entries)
                  AppEntityOption(value:cur.key,label:cur.value.label ?? cur.key.toString())],
                onChanged: (ids) { if (ids.isNotEmpty) cubit.load(id,ids); },
              ),
              for (final total in data.totals)
                if (total.money == null)
                  const AppText(MoneyKeys.rateUnavailable)
                else AppText.raw(PrintMoneyValue(total.money!, data.currencies[total.currencyId]!,
                  approximate:total.approximate, rateAt:total.rateAt).format()),
            ],
            if (state.outcome != null) AppText(printOutcomeMessage(state.outcome!)),
          ],
        ),
      );
    },
  );
}
