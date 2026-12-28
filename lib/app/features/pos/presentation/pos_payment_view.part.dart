part of 'pos_payment.dart';

extension _PosPaymentView on _PosPaymentState {
  Widget _buildDialog(BuildContext context) {
    final remaining = plan == null ? null : posDecimal(plan!.remaining);
    final canConfirm =
        remaining != null &&
        posDecimal(plan!.total) == total &&
        !locked &&
        c.canPay &&
        remaining >= Decimal.zero &&
        (remaining == Decimal.zero || c.basket!.customerId != null);
    final gap = context.ui.spacing.sm;
    final narrow =
        MediaQuery.sizeOf(context).width <
        AppComponentSize.formDialogWidth.tablet;
    final editor = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (tenders.length == 1 &&
            widget.accounts.length > 1 &&
            (remaining == null || remaining.sign == 0))
          const AppText(
            PosCounterKeys.paymentHelp,
            type: AppTextType.bodySmall,
          ),
        for (var i = 0; i < tenders.length; i++) ...[
          SizedBox(height: gap),
          _line(i),
        ],
        if (showKeypad && activeAmount != null)
          PosPaymentKeypad(
            amount: activeAmount,
            enabled: !busy,
            onKey: _keypadInput,
            onRemaining: busy || activeTender < 0
                ? null
                : () => _remainingTender(activeTender),
          ),
        SizedBox(height: gap),
        if (widget.accounts.isNotEmpty)
          AppButton(
            PosKeys.addTender,
            icon: AppIcons.add,
            variant: AppButtonVariant.outlined,
            onPressed: busy || tenders.any((t) => t.amount.text.trim().isEmpty)
                ? null
                : _addTender,
          ),
        _changeEditor(context),
      ],
    );
    final summary = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (c.basket!.customerName case final String name) ...[
          AppText.raw(name, type: AppTextType.titleSmall),
          PosCustomerBalances(controller: c),
        ] else
          const AppText(PosKeys.cashCustomer, type: AppTextType.titleSmall),
        if (posDecimal(currentDraft['tax'] ?? '0').sign != 0)
          PosSummaryRow(
            label: PosKeys.tax,
            muted: true,
            value: posMoney(c, Money.fromRaw(currentDraft['tax'], currency)),
          ),
        if (posDecimal(currentDraft['rounding_amount'] ?? '0').sign != 0)
          PosSummaryRow(
            label: PosKeys.rounding,
            muted: true,
            value: posMoney(
              c,
              Money.fromRaw(currentDraft['rounding_amount'], currency),
            ),
          ),
        if (plan != null && posDecimal(plan!.total) != total)
          const AppText(PosKeys.quoteChanged),
        if (remaining != null) _buildPreviewSection(context, remaining),
        if (busy || quoting) const Center(child: AppLoadingIndicator()),
        if (plan == null && !busy && !quoting)
          AppButton(
            PosKeys.preview,
            icon: AppIcons.refresh,
            onPressed: tenders.any((t) => t.amount.text.isEmpty)
                ? null
                : _preview,
            variant: AppButtonVariant.outlined,
          ),
        PosNotice(controller: c),
      ],
    );
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (!locked) Navigator.pop(context);
        },
        const SingleActivator(
          LogicalKeyboardKey.enter,
          includeRepeats: false,
        ): () {
          if (canConfirm &&
              FocusManager.instance.primaryFocus?.context
                      ?.findAncestorStateOfType<EditableTextState>() ==
                  null)
            _complete();
        },
      },
      child: Focus(
        autofocus: true,
        child: Dialog(
          insetPadding: context.ui.padding.all(
            narrow ? AppSpacing.xs : AppSpacing.md,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: AppComponentSize.transactionDialogWidth.of(context),
            ),
            child: Padding(
              padding: context.ui.padding.all(
                narrow ? AppSpacing.sm : AppSpacing.md,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const AppText(
                        PosCounterKeys.splitTitle,
                        type: AppTextType.titleLarge,
                      ),
                      posMoney(c, Money(total, currency), large: true),
                    ],
                  ),
                  const AppDivider(),
                  Flexible(
                    child: SingleChildScrollView(
                      child: LayoutBuilder(
                        builder: (_, bounds) {
                          if (bounds.maxWidth <
                              AppComponentSize.formDialogWidth.tablet) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [editor, summary],
                            );
                          }
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(flex: 3, child: editor),
                              SizedBox(width: gap),
                              Expanded(flex: 2, child: summary),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                  const AppDivider(),
                  _printSettings(context),
                  if (remaining != null && remaining.sign != 0)
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        AppText(
                          remaining.sign < 0
                              ? PosCounterKeys.changeDue
                              : PosKeys.remaining,
                          type: AppTextType.titleMedium,
                        ),
                        posMoney(c, Money(remaining.abs(), currency)),
                      ],
                    ),
                  Row(
                    children: [
                      AppButton(
                        PosKeys.cancel,
                        variant: AppButtonVariant.outlined,
                        onPressed: locked ? null : () => Navigator.pop(context),
                      ),
                      SizedBox(width: gap),
                      Expanded(
                        child: PosAction(
                          PosKeys.finish,
                          icon: AppIcons.check,
                          primary: true,
                          large: true,
                          expand: true,
                          onPressed: canConfirm ? _complete : null,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
