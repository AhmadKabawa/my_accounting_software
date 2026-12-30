part of 'pos_payment.dart';

extension _PosPaymentView on _PosPaymentState {
  Widget _buildDialog(BuildContext context) {
    final remaining = plan == null ? null : posDecimal(plan!.remaining);
    final cash = prioritizedAccounts
        .where((a) => a.accountType == 'CASH')
        .toList();
    final canConfirm =
        remaining != null &&
        !busy &&
        c.online &&
        remaining >= Decimal.zero &&
        (remaining == Decimal.zero || c.basket!.customerId != null);
    final narrow =
        widget.onDismiss != null ||
        MediaQuery.sizeOf(context).width < AppComponentSize.formDialogWidth.tablet;
    final cancel = AppButton(
      PosKeys.cancel,
      icon: AppIcons.back,
      onPressed: busy ? null : _dismiss,
      variant: AppButtonVariant.outlined,
    );
    final preview = AppButton(
      PosKeys.preview,
      icon: AppIcons.refresh,
      onPressed: busy ? null : this._preview,
      variant: AppButtonVariant.outlined,
    );
    final finish = PosAction(
      PosKeys.finish,
      icon: AppIcons.check,
      primary: true,
      large: true,
      expand: narrow,
      onPressed: canConfirm ? this._complete : null,
    );
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.enter): () {
          if (canConfirm) this._complete();
        },
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (!busy) _dismiss();
        },
      },
      child: Focus(
        autofocus: true,
        child: AlertDialog(
          insetPadding: narrow
              ? context.ui.padding.all(AppSpacing.sm)
              : context.ui.padding.all(AppSpacing.md),
          contentPadding: narrow ? context.ui.padding.all(AppSpacing.sm) : null,
          actionsPadding: narrow ? context.ui.padding.all(AppSpacing.sm) : null,
          title: Row(
            children: [
              const AppIcon(
                AppIcons.payment,
                size: AppIconSize.md,
                tone: AppIconTone.primary,
              ),
              SizedBox(width: context.ui.spacing.sm),
              const Flexible(
                child: AppText(PosKeys.pay, type: AppTextType.titleLarge),
              ),
            ],
          ),
          content: SizedBox(
            width: AppComponentSize.transactionDialogWidth.of(context),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final child in <Widget>[
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final methods = Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var i = 0; i < tenders.length; i++) _line(i),
                            AppButton(
                              PosKeys.addTender,
                              icon: AppIcons.add,
                              onPressed: busy || widget.accounts.isEmpty
                                  ? null
                                  : () {
                                      final a = nextAccount;
                                      _updateUi(() {
                                        tenders.add(
                                          _Tender(
                                            a.accountId,
                                            defaultMethod(a),
                                            '',
                                          ),
                                        );
                                        activeTender = tenders.length - 1;
                                      });
                                      _dirty();
                                    },
                              variant: AppButtonVariant.outlined,
                            ),
                          ],
                        );
                        final keypad = PosPaymentKeypad(
                          amount: activeAmount,
                          enabled: !busy && activeAmount != null,
                          onKey: _keypadInput,
                          onRemaining:
                              busy ||
                                  activeTender < 0 ||
                                  activeTender >= tenders.length
                              ? null
                              : () => _remainingTender(activeTender),
                        );
                        return constraints.maxWidth >=
                                AppComponentSize.formDialogWidth.tablet
                            ? Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(flex: 3, child: methods),
                                  SizedBox(width: context.ui.spacing.sm),
                                  Expanded(flex: 2, child: keypad),
                                ],
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [methods, keypad],
                              );
                      },
                    ),
                    AppCard(
                      padding: AppSpacing.sm,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: context.ui.spacing.sm,
                            runSpacing: context.ui.spacing.xs,
                            children: [
                              const AppText(
                                PosKeys.total,
                                type: AppTextType.titleMedium,
                              ),
                              posMoney(c, Money(total, currency), large: true),
                            ],
                          ),
                          context.ui.spacing.gap(AppSpacing.xs),
                          PosSummaryRow(
                            label: PosKeys.tax,
                            muted: true,
                            value: posMoney(
                              c,
                              Money.fromRaw(currentDraft['tax'], currency),
                            ),
                          ),
                          context.ui.spacing.gap(AppSpacing.xs),
                          PosSummaryRow(
                            label: PosKeys.rounding,
                            muted: true,
                            value: posMoney(
                              c,
                              Money.fromRaw(
                                currentDraft['rounding_amount'],
                                currency,
                              ),
                            ),
                          ),
                          if (c.basket!.customerName != null) ...[
                            context.ui.spacing.gap(AppSpacing.xs),
                            const AppDivider(),
                            context.ui.spacing.gap(AppSpacing.xs),
                            Row(
                              children: [
                                const AppIcon(
                                  AppIcons.person,
                                  size: AppIconSize.sm,
                                  tone: AppIconTone.primary,
                                ),
                                SizedBox(width: context.ui.spacing.xs),
                                Expanded(
                                  child: AppText.raw(
                                    c.basket!.customerName!,
                                    type: AppTextType.titleSmall,
                                  ),
                                ),
                              ],
                            ),
                            PosCustomerBalances(controller: c),
                          ] else
                            const AppText(PosKeys.cashCustomer),
                        ],
                      ),
                    ),
                    if (cash.isNotEmpty &&
                        tenders.any((t) => t.method == 'CASH'))
                      AppCard(
                        padding: AppSpacing.sm,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            PosPicker<int>(
                              label: PosKeys.change,
                              selected: changeAccount,
                              clearable: true,
                              options: cash
                                  .map(
                                    (a) => AppEntityOption(
                                      value: a.accountId,
                                      label: posCurrencyName(c, a.currencyId),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) {
                                autoChange = false;
                                changeAccount = v;
                                if (v != null && changeParent == null) {
                                  changeParent = tenders.indexWhere(
                                    (t) => t.method == 'CASH',
                                  );
                                }
                                this._dirty();
                              },
                              enabled: !busy,
                            ),
                            if (changeAccount != null) ...[
                              context.ui.spacing.gap(AppSpacing.sm),
                              PosPicker<int>(
                                label: PosKeys.account,
                                selected: changeParent,
                                options: [
                                  for (var i = 0; i < tenders.length; i++)
                                    if (tenders[i].method == 'CASH')
                                      AppEntityOption(
                                        value: i,
                                        label: account(
                                          tenders[i].account,
                                        ).accountName,
                                      ),
                                ],
                                onChanged: (v) {
                                  changeParent = v;
                                  this._dirty();
                                },
                                enabled: !busy,
                              ),
                              context.ui.spacing.gap(AppSpacing.sm),
                              Focus(
                                onFocusChange: (focused) {
                                  if (focused)
                                    _updateUi(() => activeTender = -1);
                                },
                                child: AppMoneyInput.amount(
                                  controller: change,
                                  amountLabel: PosKeys.change,
                                  onAmountChanged: (_) => this._dirty(),
                                  enabled: !busy,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    if (busy) const Center(child: AppLoadingIndicator()),
                    if (plan != null)
                      this._buildPreviewSection(context, remaining!),
                    PosNotice(controller: c),
                  ]) ...[child, SizedBox(height: context.ui.spacing.sm)],
                ],
              ),
            ),
          ),
          actions: narrow
              ? [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(child: cancel),
                          context.ui.spacing.gap(
                            AppSpacing.xs,
                            axis: Axis.horizontal,
                          ),
                          Expanded(child: preview),
                        ],
                      ),
                      context.ui.spacing.gap(AppSpacing.xs),
                      finish,
                    ],
                  ),
                ]
              : [cancel, preview, finish],
        ),
      ),
    );
  }
}
