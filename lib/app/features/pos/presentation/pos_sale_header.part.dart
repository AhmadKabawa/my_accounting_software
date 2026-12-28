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
        AppBadge(
          label: c.online ? PosKeys.online : PosKeys.offline,
          tone: c.online ? AppBadgeTone.success : AppBadgeTone.error,
          size: AppBadgeSize.small,
          icon: c.online ? AppIcons.success : AppIcons.warning,
        ),
      ],
    );
    final actions = Wrap(
      spacing: context.ui.spacing.xs,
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
            onPressed: c.editable ? _held : null,
            size: AppButtonSize.small,
            variant: AppButtonVariant.outlined,
          ),
        ),
        AppDropdownMenu(
          anchorBuilder: (context, toggle, open) => AppIconButton(
            AppIcons.more,
            tooltipKey: PosKeys.more,
            onPressed: c.busy ? null : toggle,
            variant: AppButtonVariant.text,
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
        ),
      ],
    );
    final compact = PosLayout.compact(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          padding: AppSpacing.xs,
          child: compact
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    identity,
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
}
