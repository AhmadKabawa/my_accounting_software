part of 'pos_sale.dart';

extension _PosSaleHeader on _PosSaleState {
  Widget _buildHeader(BuildContext context) {
    final elapsed = DateTime.now().difference(
      c.shift!.openedAt ?? DateTime.now(),
    );
    final terminal = c.shift!.terminalName;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final identity = Wrap(
      spacing: context.ui.spacing.sm,
      runSpacing: context.ui.spacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppIcon(
              AppIcons.sale,
              size: AppIconSize.sm,
              tone: AppIconTone.primary,
            ),
            SizedBox(width: context.ui.spacing.xs),
            AppText.raw(terminal, type: AppTextType.titleSmall),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppIcon(
              AppIcons.person,
              size: AppIconSize.sm,
              tone: AppIconTone.neutral,
            ),
            SizedBox(width: context.ui.spacing.xs),
            AppText.raw(
              c.access.state.snapshot!.username,
              type: AppTextType.bodySmall,
              color: muted,
            ),
          ],
        ),
        AppText.raw(
          '${elapsed.inHours}:${(elapsed.inMinutes % 60).toString().padLeft(2, '0')}',
          type: AppTextType.bodySmall,
          color: muted,
        ),
        if (scanFlash)
          const AppBadge(
            label: PosKeys.scanned,
            tone: AppBadgeTone.success,
            size: AppBadgeSize.small,
            icon: AppIcons.success,
          )
        else
          AppBadge(
            label: c.online ? PosKeys.online : PosKeys.offline,
            tone: c.online ? AppBadgeTone.success : AppBadgeTone.error,
            size: AppBadgeSize.small,
            icon: c.online ? AppIcons.success : AppIcons.warning,
          ),
      ],
    );
    final compact = PosLayout.compact(context);
    final basket = c.basket!;
    final lists = c.priceLists;
    final currentLists = lists.where(
      (p) => p['price_list_id'] == basket.listId,
    );
    final currentList = currentLists.isEmpty ? null : currentLists.first;
    final currency = AppDropdownMenu(
      anchorBuilder: (context, toggle, open) => Tooltip(
        message: PosKeys.invoiceCurrency.tr(context: context),
        child: AppButton.raw(
          posCurrencyName(c, basket.currency),
          key: const ValueKey('pos.invoice.currency'),
          icon: AppIcons.expand,
          expand: false,
          size: AppButtonSize.small,
          variant: AppButtonVariant.text,
          onPressed: c.editable && currentList != null ? toggle : null,
        ),
      ),
      children: [
        for (final currency in c.currencies.values)
          if (currency['is_active'] == true)
            AppDropdownItem.raw(
              label: currency['code'].toString(),
              selected: currency['id'] == basket.currency,
              onPressed: () async {
                if (currentList != null && currency['id'] != basket.currency) {
                  await _reprice(currentList, currency['id'] as int);
                }
              },
            ),
      ],
    );
    final actions = Wrap(
      spacing: context.ui.spacing.xs,
      runSpacing: context.ui.spacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (c.currencies.length > 1 && basket.pending == null) currency,
        if (!compact)
          AppButton(
            PosCounterKeys.checkPrice,
            icon: AppIcons.productsPricing,
            variant: AppButtonVariant.text,
            onPressed: c.editable ? _checkPrice : null,
          ),
        CountBadgeAnchor(
          badge: CountBadge(
            count: heldCount,
            variant: CountBadgeVariant.primary,
            semanticsLabelKey: PosKeys.held,
          ),
          child: AppButton(
            PosKeys.held,
            icon: AppIcons.block,
            onPressed: c.editable ? _held : null,
            size: AppButtonSize.small,
            variant: AppButtonVariant.outlined,
          ),
        ),
        if (c.allowed &&
            c.can('finance.payments') &&
            widget.onCollection != null)
          !compact
              ? AppButton(
                  PosCollectionKeys.title,
                  icon: AppIcons.cash,
                  variant: AppButtonVariant.text,
                  onPressed: c.editable
                      ? () => _dialog(
                          () => widget.onCollection!(context, c.session!),
                        )
                      : null,
                )
              : AppIconButton(
                  AppIcons.cash,
                  tooltipKey: PosCollectionKeys.title,
                  onPressed: c.editable
                      ? () => _dialog(
                          () => widget.onCollection!(context, c.session!),
                        )
                      : null,
                ),
        if (c.access.can(SalesRoutes.view))
          AppDropdownMenu(
            anchorBuilder: (context, toggle, open) => !compact
                ? AppButton(
                    PosCounterKeys.sales,
                    icon: AppIcons.salesInvoices,
                    onPressed: c.busy ? null : toggle,
                    variant: AppButtonVariant.text,
                  )
                : AppIconButton(
                    AppIcons.salesInvoices,
                    tooltipKey: PosCounterKeys.sales,
                    onPressed: c.busy ? null : toggle,
                  ),
            children: [
              if (c.access.can(SalesRoutes.view))
                AppDropdownItem(
                  label: PosKeys.shiftSales,
                  icon: AppIcons.sale,
                  onPressed: () => _openSales(),
                ),
              if (c.access.can(SalesRoutes.view) &&
                  c.access.canOperate(SalesRoutes.operate))
                AppDropdownItem(
                  label: PosKeys.salesReturn,
                  icon: AppIcons.undo,
                  onPressed: () => _openSales(findingReturn: true),
                ),
            ],
          ),
        AppDropdownMenu(
          anchorBuilder: (context, toggle, open) => AppIconButton(
            AppIcons.shiftHistory,
            tooltipKey: PosCounterKeys.shiftTools,
            onPressed: c.busy
                ? null
                : () {
                    if (!open && c.can('finance.expenses')) {
                      final check = widget.checkExpense?.call(c.session!);
                      _updateUi(() {
                        _expenseCheck = check;
                      });
                    }
                    toggle();
                  },
            variant: AppButtonVariant.text,
          ),
          children: [
            if (c.can('finance.expenses') && widget.onAddExpense != null)
              FutureBuilder<AppKey?>(
                future: _expenseCheck,
                builder: (context, snapshot) {
                  final enabled =
                      snapshot.connectionState == ConnectionState.done &&
                      !snapshot.hasError &&
                      snapshot.data == null;
                  final item = AppDropdownItem(
                    label: PosKeys.addExpense,
                    icon: AppIcons.payment,
                    onPressed: enabled ? _addExpense : null,
                  );
                  final reason = snapshot.data;
                  return reason == null
                      ? item
                      : Tooltip(
                          message: reason.tr(context: context),
                          child: item,
                        );
                },
              ),
            if (c.access.can(const Permission('finance.expenses')))
              AppDropdownItem(
                label: PosKeys.shiftExpenses,
                icon: AppIcons.sale,
                onPressed: _openExpenses,
              ),
            if (c.access.can(PosRoutes.historyRead))
              AppDropdownItem(
                label: PosKeys.shiftHistory,
                icon: AppIcons.sale,
                onPressed: _openHistory,
              ),
            if (c.can('reconcile.cash'))
              AppDropdownItem(
                label: PosKeys.close,
                icon: AppIcons.check,
                onPressed: c.basket!.pending != null ? null : widget.onClose,
              ),
            AppDropdownItem(
              label: PosKeys.exit,
              icon: AppIcons.logout,
              onPressed: widget.onExit,
            ),
          ],
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          padding: AppSpacing.xs,
          child: compact
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: identity,
                    ),
                    context.ui.spacing.gap(AppSpacing.xs),
                    actions,
                  ],
                )
              : Row(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: identity,
                      ),
                    ),
                    SizedBox(width: context.ui.spacing.sm),
                    Flexible(
                      flex: 3,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: actions,
                      ),
                    ),
                  ],
                ),
        ),
        if (!c.online || c.notice != null || c.busy) ...[
          context.ui.spacing.gap(AppSpacing.xs),
          if (basket.pending == null || c.notice != PosKeys.uncertain)
            PosNotice(controller: c),
        ],
      ],
    );
  }
}
