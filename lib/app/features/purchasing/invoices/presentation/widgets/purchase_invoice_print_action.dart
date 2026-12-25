import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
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
  const PurchaseInvoicePrintAction({
    super.key,
    required this.id,
    required this.enabled,
  });
  final int id;
  final bool enabled;

  @override
  Widget build(BuildContext context) => AppButton(
    PurchasingInvoiceKeys.printInvoice,
    variant: AppButtonVariant.outlined,
    onPressed: enabled
        ? () => showAppFormDialog<bool>(
            context,
            (_) => BlocProvider(
              create: (_) => sl<PurchaseInvoicePrintCubit>()..load(id),
              child: _PurchasePrintDialog(id: id),
            ),
          )
        : null,
  );
}

class _PurchasePrintDialog extends StatelessWidget {
  const _PurchasePrintDialog({required this.id});
  final int id;
  @override
  Widget build(BuildContext context) =>
      BlocBuilder<PurchaseInvoicePrintCubit, PurchasePrintState>(
        builder: (context, state) {
          final cubit = context.read<PurchaseInvoicePrintCubit>();
          final data = state.data;
          return CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.escape): () {
                if (!state.busy) Navigator.of(context).maybePop();
              },
            },
            child: Focus(
              autofocus: true,
              child: PopScope(
                canPop: !state.busy,
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(context.ui.spacing.lg),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: context.ui.spacing.sm,
                    children: [
                      const AppText(
                        PurchasingInvoiceKeys.printInvoice,
                        type: AppTextType.titleLarge,
                      ),
                      if (state.busy) const LinearProgressIndicator(),
                      if (state.failure != null) ...[
                        AppText(state.failure!.messageKey),
                        AppButton(
                          PurchasingInvoiceKeys.printRetry,
                          onPressed: state.busy
                              ? null
                              : () => cubit.load(
                                  id,
                                  data?.selectedCurrencies ?? const [],
                                ),
                        ),
                      ],
                      if (data != null) ...[
                        const AppText(PurchasingInvoiceKeys.printCurrencyHint),
                        CoreEntityPickerField<int>(
                          label: PurchasingInvoiceKeys.currency.tr(
                            context: context,
                          ),
                          selectionMode: AppEntitySelectionMode.multi,
                          maxSelected: 2,
                          selected: data.selectedCurrencies,
                          clearable: false,
                          enabled: !state.busy,
                          options: [
                            for (final cur in data.currencies.entries)
                              AppEntityOption(
                                value: cur.key,
                                label: cur.value.label ?? cur.key.toString(),
                              ),
                          ],
                          onChanged: (ids) {
                            if (ids.isNotEmpty) cubit.load(id, ids);
                          },
                        ),
                        for (final total in data.totals)
                          if (total.money == null)
                            const AppText(MoneyKeys.rateUnavailable)
                          else
                            AppText.raw(
                              PrintMoneyValue(
                                total.money!,
                                data.currencies[total.currencyId]!,
                                approximate: total.approximate,
                                rateAt: total.rateAt,
                              ).format(),
                            ),
                      ],
                      if (state.outcome != null)
                        AppText(printOutcomeMessage(state.outcome!)),
                      Wrap(
                        alignment: WrapAlignment.end,
                        spacing: context.ui.spacing.sm,
                        runSpacing: context.ui.spacing.sm,
                        children: [
                          AppButton(
                            CommonKeys.cancel,
                            variant: AppButtonVariant.outlined,
                            onPressed: state.busy
                                ? null
                                : () => Navigator.of(context).maybePop(),
                          ),
                          AppButton(
                            PurchasingInvoiceKeys.printInvoice,
                            onPressed:
                                !state.busy &&
                                    data != null &&
                                    state.failure == null
                                ? () => cubit.print(
                                    title: PurchasingInvoiceKeys.title.tr(
                                      context: context,
                                    ),
                                    missingRate: MoneyKeys.rateUnavailable.tr(
                                      context: context,
                                    ),
                                    unknownRateTime: PurchasingInvoiceKeys
                                        .rateTimeUnknown
                                        .tr(context: context),
                                  )
                                : null,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      );
}
