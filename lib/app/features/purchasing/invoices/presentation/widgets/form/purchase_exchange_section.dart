part of 'purchase_form_header.dart';

class _PurchaseExchangeSection extends StatelessWidget {
  const _PurchaseExchangeSection({
    required this.state,
    required this.cubit,
    required this.access,
    required this.references,
    required this.onCurrency,
    required this.discount,
  });

  final PurchaseInvoiceFormReady state;
  final PurchaseInvoiceFormCubit cubit;
  final PurchaseInvoiceReferenceRepository references;
  final AccessSnapshot access;
  final ValueChanged<PurchaseCurrencyOption> onCurrency;
  final TextEditingController discount;

  @override
  Widget build(BuildContext context) {
    final form = state.form;
    final enabled = !state.saving && !state.blocked;
    final canManual = PurchaseInvoiceAccess.can(
      access,
      PurchaseInvoiceAccess.manualFxPermission,
    );
    final canAdd =
        canManual ||
        PurchaseInvoiceAccess.can(access, Permissions.fxRates.manage);
    final base = state.baseCurrency;
    final quote = state.fxQuote;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.md,
      children: [
        // Currency, rate and quote sides share one line when there is room.
        LayoutBuilder(
          builder: (context, constraints) {
            final wide =
                ScreenEngine.screenTypeForWidth(constraints.maxWidth) !=
                ScreenType.mobile;
            final currency = FormFieldConstraint(
              fieldWidth: AppFieldWidth.small,
              child: PurchaseRemotePicker(
                labelKey: PurchasingInvoiceKeys.currency,
                enabled: enabled,
                selectedId: form.currency?.id,
                selectedName: form.currency?.code,
                load: (search, page, _) =>
                    references.currencies(search: search, page: page),
                idOf: (item) => item.id,
                nameOf: (item) => item.code,
                onSelected: onCurrency,
              ),
            );
            final rate =
                form.currency != null && base != null && !state.isBaseCurrency
                ? AppFxRateField(
                    baseLabel: base.symbol ?? base.code,
                    options: quote?.options,
                    legacyRate: quote?.legacyRate,
                    loadError: state.missingApprovedRate
                        ? null
                        : state.fxFailure?.messageKey,
                    selection: form.rateSelection,
                    reason: form.exchangeRateReason,
                    loading: state.fxLoading,
                    enabled: enabled,
                    canManual: canManual,
                    onChanged: cubit.selectRate,
                    onReasonChanged: (value) => cubit.change(
                      (f) => f.copyWith(exchangeRateReason: value),
                    ),
                    onAddRate: canAdd
                        ? () async {
                            await context.push(ExchangeRatesRoutes.addLocation);
                            if (!cubit.isClosed) await cubit.reloadRate();
                          }
                        : null,
                  )
                : null;
            return Flex(
              direction: wide ? Axis.horizontal : Axis.vertical,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: context.ui.spacing.smMd,
              children: [
                currency,
                if (rate != null) wide ? Expanded(child: rate) : rate,
              ],
            );
          },
        ),
        FormFieldConstraint(
          fieldWidth: AppFieldWidth.medium,
          child: AppMoneyInput.amount(
            controller: discount,
            amountLabel: PurchaseEntryKeys.invoiceDiscount,
            enabled: enabled,
            onAmountChanged: (value) =>
                cubit.change((f) => f.copyWith(discount: value)),
          ),
        ),
        if (quote?.isStale == true)
          const AppText(PurchaseEntryKeys.rateIsStale),
      ],
    );
  }
}
