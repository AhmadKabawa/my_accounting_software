part of 'pos_shift_open.dart';

extension _ShiftOpeningSections on _ShiftOpeningFormState {
  Widget _terminalChoices(BuildContext context) => FormSection(
    title: PosKeys.chooseTerminal,
    children: [
      for (final branch in c.access.state.snapshot!.branches)
        if (branch.id == widget.branch)
          AppText.raw(branch.name, type: AppTextType.bodyMedium),
      LayoutBuilder(
        builder: (context, constraints) {
          final gap = context.ui.spacing.sm;
          final paired =
              widget.terminals.length > 1 &&
              constraints.maxWidth >= AppFieldWidth.small.of(context) * 2 + gap;
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final item in widget.terminals)
                SizedBox(
                  width: paired
                      ? (constraints.maxWidth - gap) / 2
                      : constraints.maxWidth,
                  child: AppCard(
                    key: ValueKey('pos.open.terminal.${item.id}'),
                    padding: AppSpacing.md,
                    selected: _terminal == item.id,
                    onTap: c.busy ? null : () => _choose(item.id),
                    semanticsLabel: item.name,
                    child: Row(
                      spacing: context.ui.spacing.sm,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AppText.raw(
                                item.name,
                                type: AppTextType.titleSmall,
                              ),
                              if (item.code.isNotEmpty &&
                                  item.code != item.name)
                                AppText.raw(
                                  item.code,
                                  type: AppTextType.bodySmall,
                                ),
                            ],
                          ),
                        ),
                        if (_terminal == item.id)
                          const AppIcon(
                            AppIcons.success,
                            tone: AppIconTone.primary,
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    ],
  );

  Widget _openingBalances(BuildContext context, int terminal) => AppCard(
    child: FormSection(
      title: PosKeys.openingBalances,
      children: [
        if (_loading)
          Semantics(
            liveRegion: true,
            child: const Row(
              children: [
                AppLoadingIndicator(),
                Expanded(child: AppText(PosKeys.loadingOpeningCurrencies)),
              ],
            ),
          )
        else if (_counts.isEmpty) ...[
          if (_currencyError case final error?)
            InlineBanner(messageKey: error, variant: InlineBannerVariant.error)
          else
            const InlineBanner(messageKey: PosKeys.noOpeningCurrencies),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AppButton(
              PosKeys.retryOpeningCurrencies,
              variant: AppButtonVariant.outlined,
              onPressed: c.busy ? null : () => _choose(terminal),
            ),
          ),
        ] else
          for (final entry in _counts.entries)
            Column(
              key: ValueKey((terminal, entry.key)),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: context.ui.spacing.xs,
              children: [
                AppText.raw(
                  posCurrencyName(c, entry.key),
                  type: AppTextType.titleSmall,
                ),
                BigNumberInput(
                  controller: entry.value,
                  label: PosKeys.opening,
                  enabled: !c.busy,
                ),
              ],
            ),
      ],
    ),
  );
}
