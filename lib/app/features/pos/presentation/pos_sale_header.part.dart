// ignore_for_file: invalid_use_of_protected_member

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
              size: AppIconSize.md,
              tone: AppIconTone.primary,
            ),
            SizedBox(width: context.ui.spacing.xs),
            AppText.raw(terminal, type: AppTextType.titleMedium),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon(AppIcons.person, size: AppIconSize.sm, color: muted),
            SizedBox(width: context.ui.spacing.xs),
            AppText.raw(
              c.access.state.snapshot!.username,
              type: AppTextType.bodyMedium,
              color: muted,
            ),
          ],
        ),
        AppText.raw(
          '${elapsed.inHours}:${(elapsed.inMinutes % 60).toString().padLeft(2, '0')}',
          type: AppTextType.bodySmall,
          color: muted,
        ),
        AppBadge(
          label: c.online ? PosKeys.online : PosKeys.offline,
          tone: c.online ? AppBadgeTone.success : AppBadgeTone.error,
          size: AppBadgeSize.small,
          icon: c.online ? AppIcons.success : AppIcons.warning,
        ),
      ],
    );
    final actions = Wrap(
      spacing: context.ui.spacing.sm,
      runSpacing: context.ui.spacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        CountBadgeAnchor(
          badge: CountBadge(
            count: heldCount,
            variant: CountBadgeVariant.primary,
            semanticsLabelKey: PosKeys.held,
          ),
          child: AppButton(
            PosKeys.held,
            icon: AppIcons.block,
            onPressed: c.editable ? this._held : null,
            variant: AppButtonVariant.outlined,
          ),
        ),
        if (c.can('reconcile.cash'))
          AppButton(
            PosKeys.close,
            icon: AppIcons.check,
            onPressed: c.busy || c.basket!.pending != null
                ? null
                : widget.onClose,
            variant: AppButtonVariant.outlined,
          ),
        AppButton(
          PosKeys.exit,
          icon: AppIcons.logout,
          onPressed: c.busy ? null : widget.onExit,
          variant: AppButtonVariant.outlined,
        ),
      ],
    );
    final compact = PosLayout.compact(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          padding: AppSpacing.sm,
          child: compact
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    identity,
                    context.ui.spacing.gap(AppSpacing.sm),
                    actions,
                  ],
                )
              : Row(
                  children: [
                    Expanded(child: identity),
                    SizedBox(width: context.ui.spacing.md),
                    actions,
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

  Widget _buildCartHeader(BuildContext context) {
    final basket = c.basket!;
    final hasCustomer = basket.customerName != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: hasCustomer
                  ? AppButton.raw(
                      basket.customerName!,
                      icon: AppIcons.person,
                      expand: true,
                      onPressed: c.editable
                          ? () =>
                                this._dialog(() => showPosCustomer(context, c))
                          : null,
                      variant: AppButtonVariant.outlined,
                    )
                  : AppButton(
                      PosKeys.customer,
                      icon: AppIcons.customers,
                      expand: true,
                      onPressed: c.editable
                          ? () =>
                                this._dialog(() => showPosCustomer(context, c))
                          : null,
                      variant: AppButtonVariant.outlined,
                    ),
            ),
            SizedBox(width: context.ui.spacing.sm),
            AppIconButton(
              c.sound ? AppIcons.notifications : AppIcons.block,
              tooltipKey: PosKeys.sound,
              variant: c.sound
                  ? AppButtonVariant.primary
                  : AppButtonVariant.outlined,
              onPressed: () {
                setState(() => c.sound = !c.sound);
                _focus();
              },
            ),
          ],
        ),
        context.ui.spacing.gap(AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: PosPicker<int>(
                label: PosKeys.priceList,
                selected: basket.listId,
                enabled: c.editable,
                options: c.priceLists
                    .map(
                      (p) => AppEntityOption(
                        value: p['price_list_id'] as int,
                        label:
                            '${p['name']} · ${(p['price_type'] == 'RETAIL'
                                ? PosKeys.retail
                                : p['price_type'] == 'WHOLESALE'
                                ? PosKeys.wholesale
                                : PosKeys.priceList).tr(context: context)}',
                      ),
                    )
                    .toList(),
                onChanged: (id) async {
                  if (id == null || id == basket.listId) return;
                  final list = c.priceLists.firstWhere(
                    (p) => p['price_list_id'] == id,
                  );
                  await this._reprice(list, list['currency_id'] as int);
                },
              ),
            ),
            SizedBox(width: context.ui.spacing.sm),
            Expanded(
              child: PosPicker<int>(
                label: PosKeys.currency,
                selected: basket.currency,
                enabled: c.editable,
                options: c.currencies.values
                    .where((v) => v['is_active'] == true)
                    .map(
                      (v) => AppEntityOption(
                        value: v['id'] as int,
                        label: v['code'].toString(),
                      ),
                    )
                    .toList(),
                onChanged: (id) async {
                  if (id != null && id != basket.currency) {
                    await this._reprice(
                      c.priceLists.firstWhere(
                        (p) => p['price_list_id'] == basket.listId,
                      ),
                      id,
                    );
                  }
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}
