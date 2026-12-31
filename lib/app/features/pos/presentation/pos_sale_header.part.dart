part of 'pos_sale.dart';

extension _PosSaleHeader on _PosSaleState {
  Widget _basketTabs() => PosBasketTabs(
    controller: c,
    onTabSwitched: (index) async {
      _updateUi(() => selected = 0);
      await c.switchBasketTab(index);
      _focus();
    },
    onTabClosed: (index) async {
      _updateUi(() => selected = 0);
      await c.closeBasketTab(index);
      _focus();
    },
  );

  Future<void> _newInvoice() async {
    if (_addingTab || !c.editable || modal) return;
    _updateUi(() => _addingTab = true);
    try {
      await c.addBasketTab();
      _updateUi(() {
        selected = 0;
        _invoiceOpen = false;
      });
      _focus();
    } catch (error) {
      c.report(error);
    } finally {
      _updateUi(() => _addingTab = false);
    }
  }

  Widget _shiftActions() => AppDropdownMenu(
      anchorBuilder: (context, toggle, open) => AppButton(
        PosWorkspaceKeys.shiftActions,
        icon: AppIcons.expand,
        density: AppDensity.compact,
        size: AppButtonSize.small,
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
        variant: AppButtonVariant.outlined,
      ),
      children: [
        if (c.allowed && c.can('finance.payments') && widget.onCollection != null)
          AppDropdownItem(
            label: PosCollectionKeys.title,
            icon: AppIcons.payment,
            onPressed: () => _dialog(() => widget.onCollection!(context, c.session!)),
          ),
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
          label: PosKeys.refreshPrices,
          icon: AppIcons.refresh,
          onPressed: c.editable && c.basket!.lines.isNotEmpty
              ? () async {
                  await _dialog(() async {
                    if (await posConfirm(context, PosKeys.priceChanged)) {
                      await c.refreshPrices();
                    }
                  });
                }
              : null,
        ),
        AppDropdownItem(
          label: PosKeys.clear,
          icon: AppIcons.deleteSweep,
          onPressed: c.editable && c.basket!.lines.isNotEmpty
              ? () async {
                  await _dialog(() async {
                    if (await posConfirm(context, PosKeys.clearConfirm)) {
                      await c.clear();
                    }
                  });
                }
              : null,
        ),
        AppDropdownItem(
          label: PosKeys.exit,
          icon: AppIcons.logout,
          onPressed: widget.onExit,
        ),
      ],
    );

  Widget _buildHeader(BuildContext context) {
    final spacing = context.ui.spacing;
    final shift = c.shift!;
    final opened = shift.openedAt;
    final elapsed = opened == null ? null : DateTime.now().difference(opened);
    final identity = [
      shift.terminalName,
      c.access.state.snapshot!.username,
      if (elapsed != null)
        '${elapsed.inHours}:${(elapsed.inMinutes % 60).toString().padLeft(2, '0')}',
    ].join(' · ');
    final status = Wrap(
      spacing: spacing.sm,
      runSpacing: spacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const AppText(
          PosWorkspaceKeys.workspace,
          type: AppTextType.titleLarge,
        ),
        const AppBadge(
          label: PosWorkspaceKeys.shiftOpen,
          tone: AppBadgeTone.success,
          size: AppBadgeSize.small,
        ),
        AppBadge(
          label: c.online ? PosKeys.online : PosWorkspaceKeys.disconnected,
          tone: c.online ? AppBadgeTone.success : AppBadgeTone.error,
          size: AppBadgeSize.small,
          icon: c.online ? AppIcons.success : AppIcons.warning,
        ),
      ],
    );
    final details = Tooltip(
      message: identity,
      child: AppText.raw(
        identity,
        type: AppTextType.bodySmall,
        maxLines: 1,
        useEllipsis: true,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
    final count = heldCount;
    final actions = Wrap(
      spacing: spacing.xs,
      runSpacing: spacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (c.lastReceipt != null && widget.onLastReceipt != null)
          AppButton(
            PosKeys.lastReceipt,
            icon: AppIcons.sale,
            size: AppButtonSize.small,
            density: AppDensity.compact,
            onPressed: widget.onLastReceipt,
            variant: AppButtonVariant.outlined,
          ),
        _shiftActions(),
        if (c.floorAllowed && c.floorMessages != null && !_preparingPayment && _payment == null)
          PosFloorOrders(
            key: ValueKey(c.session), controller: c, open: _dialog,
            onSale: () => _updateUi(() {selected = 0; _invoiceOpen = true;}),
          ),
        AppButton.raw(
          count == null
              ? PosKeys.held.tr(context: context)
              : PosWorkspaceKeys.heldCount.tr(
                  context: context,
                  namedArgs: {'count': count.toString()},
                ),
          key: const ValueKey('pos.held'),
          icon: _compact ? null : AppIcons.block,
          onPressed: c.editable ? _held : null,
          density: AppDensity.compact,
          size: AppButtonSize.small,
          variant: AppButtonVariant.outlined,
        ),
        AppButton(
          PosWorkspaceKeys.newInvoice,
          icon: AppIcons.add,
          size: AppButtonSize.small,
          density: AppDensity.compact,
          onPressed: c.editable && !_addingTab ? _newInvoice : null,
        ),
      ],
    );
    final heading = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [status, details],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          padding: AppSpacing.xs,
          child: _compact
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [heading, spacing.gap(AppSpacing.xs), actions],
                )
              : Row(
                  children: [
                    Expanded(child: heading),
                    SizedBox(width: spacing.sm),
                    Flexible(child: actions),
                  ],
                ),
        ),
        if (scanFlash) ...[
          context.ui.spacing.gap(AppSpacing.xs),
          const InlineBanner(
            messageKey: PosKeys.scanned,
            variant: InlineBannerVariant.success,
            selectable: false,
          ),
        ],
        if (!c.online || c.notice != null || c.busy) ...[
          context.ui.spacing.gap(AppSpacing.xs),
          PosNotice(controller: c),
        ],
      ],
    );
  }
}
