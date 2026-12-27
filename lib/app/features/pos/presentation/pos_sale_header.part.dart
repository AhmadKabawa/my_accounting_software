// ignore_for_file: invalid_use_of_protected_member

part of 'pos_sale.dart';

extension _PosSaleHeader on _PosSaleState {
  Widget _buildHeader(BuildContext context) {
    final elapsed = DateTime.now().difference(
      DateTime.parse(c.shift!['opened_at'] as String),
    );
    final terminal = (c.shift!['pos_terminals'] as Map)['name'].toString();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: context.ui.spacing.sm,
          runSpacing: context.ui.spacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            AppText.raw(terminal, type: AppTextType.titleMedium),
            AppText.raw(c.access.state.snapshot!.username),
            AppText.raw(
              '${elapsed.inHours}:${(elapsed.inMinutes % 60).toString().padLeft(2, '0')}',
            ),
            AppText(c.online ? PosKeys.online : PosKeys.offline),
            AppButton.raw(
              '${PosKeys.held.tr(context: context)} ($heldCount)',
              onPressed: c.editable ? this._held : null,
              variant: AppButtonVariant.outlined,
            ),
            AppButton(
              PosKeys.exit,
              onPressed: c.busy ? null : widget.onExit,
              variant: AppButtonVariant.outlined,
            ),
            if (c.can('reconcile.cash'))
              AppButton(
                PosKeys.close,
                onPressed: c.busy || c.basket!.pending != null
                    ? null
                    : widget.onClose,
                variant: AppButtonVariant.outlined,
              ),
          ],
        ),
        if (scanFlash) ...[
          context.ui.spacing.gap(AppSpacing.xs),
          Semantics(
            liveRegion: true,
            child: AppText(PosKeys.scanned, type: AppTextType.titleSmall),
          ),
        ],
        context.ui.spacing.gap(AppSpacing.xs),
        PosNotice(controller: c),
      ],
    );
  }

  Widget _buildCartHeader(BuildContext context) {
    final basket = c.basket!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: context.ui.spacing.sm,
          runSpacing: context.ui.spacing.xs,
          children: [
            AppButton.raw(
              basket.customerName ??
                  PosKeys.customer.tr(context: context),
              onPressed: c.editable
                  ? () => this._dialog(() => showPosCustomer(context, c))
                  : null,
              variant: AppButtonVariant.outlined,
            ),
            AppButton(
              PosKeys.sound,
              onPressed: () {
                setState(() => c.sound = !c.sound);
                _focus();
              },
              variant: c.sound
                  ? AppButtonVariant.primary
                  : AppButtonVariant.outlined,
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
