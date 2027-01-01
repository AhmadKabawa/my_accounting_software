part of '../stock_dashboard_screen.dart';

class _ReportBody extends StatelessWidget {
  const _ReportBody(this.controls, this.sites, this.site, this.scope);
  final Widget controls;
  final List<AccessWarehouse> sites;
  final int site;
  final InventoryScope scope;

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<StockDashboardCubit>();
    final gap = context.ui.spacing.sm;
    final metric = cubit.metric;

    Widget status(StockSection s) => cubit.state[s] is Unavailable
        ? Wrap(
            spacing: gap,
            children: [
              if (cubit.lastSuccess(s) case final DateTime last)
                AppText.raw(
                  _K.stale.tr(
                    context: context,
                    namedArgs: {'time': _date(context, last)},
                  ),
                )
              else
                const AppText(_K.failed),
              AppButton(CommonKeys.retry, onPressed: () => cubit.load(s)),
            ],
          )
        : const AppText(_K.loading);

    Widget time(StockReport report) => AppText.raw(
      _K.time.tr(
        context: context,
        namedArgs: {'time': _date(context, report.asOf)},
      ),
      type: AppTextType.bodySmall,
    );

    Widget tile(StockMetric m, [int? id]) {
      final state = cubit.state[m.section];
      if (state is! Loaded) return status(m.section);
      final count = state.report.count(m.name, id);
      final label = _label(m);
      final path = Uri(
        path: InventoryRoutes.overview.path,
        queryParameters: {
          'branch': cubit.branch.toString(),
          'warehouse': (id ?? site).toString(),
          'metric': m.name,
        },
      );
      void open() => context.push(path.toString());
      if (id != null) {
        return AppButton.raw(
          '${label.tr(context: context)} · $count',
          key: ValueKey<(StockMetric, int?)>((m, id)),
          variant: AppButtonVariant.text,
          onPressed: open,
        );
      }
      final alert =
          count > 0 &&
          (m == StockMetric.low ||
              m == StockMetric.depleted ||
              m == StockMetric.damaged);
      return AppCard(
        key: ValueKey<(StockMetric, int?)>((m, id)),
        onTap: open,
        semanticsLabel: '${label.tr(context: context)} $count',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppIcon(
              alert
                  ? AppIcons.error
                  : m == StockMetric.transit
                  ? AppIcons.stockTransfers
                  : AppIcons.stockBalances,
              tone: alert ? AppIconTone.danger : AppIconTone.primary,
            ),
            AppText.raw(count.toString(), type: AppTextType.titleMedium),
            AppText(label),
          ],
        ),
      );
    }

    Widget location(AccessWarehouse w) => AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: gap,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AppText.raw(w.name, type: AppTextType.titleMedium),
              AppText(switch (w.type) {
                'DAMAGED' => InventoryKeys.damaged,
                'CENTRAL' => _K.central,
                'SHOP_FLOOR' => _K.shop,
                'RETURNS' => _K.returns,
                _ => _K.general,
              }),
              AppButton(
                InventoryKeys.balances,
                variant: AppButtonVariant.outlined,
                onPressed: () =>
                    context.push(InventoryRoutes.balancesPath(w.id)),
              ),
              if (cubit.state[StockSection.stock] case Loaded(:final report))
                time(report),
            ],
          ),
          Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              if (cubit.state[StockSection.stock] is Loaded)
                for (final m in [
                  StockMetric.available,
                  StockMetric.low,
                  StockMetric.damaged,
                ])
                  tile(m, w.id)
              else
                status(StockSection.stock),
              if (cubit.state[StockSection.transfers] is Loaded) ...[
                tile(StockMetric.incoming, w.id),
                tile(StockMetric.outgoing, w.id),
              ] else
                status(StockSection.transfers),
            ],
          ),
        ],
      ),
    );

    Widget queue(StockSection section) {
      final state = cubit.state[section];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: gap,
        children: [
          if (metric == null)
            AppText(
              _K.values.byName(section.name),
              type: AppTextType.titleMedium,
            ),
          if (section == StockSection.activity)
            AppChipSelect<int>(
              multiple: false,
              selected: {cubit.days},
              options: [
                for (final e in const {
                  1: _K.today,
                  7: _K.week,
                  30: _K.month,
                }.entries)
                  AppChipOption(
                    value: e.key,
                    label: e.value.tr(context: context),
                  ),
              ],
              onChanged: (v) {
                if (v.isNotEmpty) cubit.load(section, period: v.single);
              },
            ),
          if (state is Loaded) ...[
            time(state.report),
            if (state.report.rows.isEmpty) const AppText(_K.empty),
            for (final row in state.report.rows) _ReportRow(row, scope),
            if (metric != null)
              Wrap(
                spacing: gap,
                children: [
                  if (cubit.offset > 0)
                    AppButton(
                      _K.previous,
                      onPressed: () =>
                          cubit.load(section, start: cubit.offset - 20),
                    ),
                  if (cubit.offset + state.report.rows.length <
                      state.report.count('total'))
                    AppButton(
                      _K.next,
                      onPressed: () =>
                          cubit.load(section, start: cubit.offset + 20),
                    ),
                ],
              ),
          ] else
            status(section),
        ],
      );
    }

    return DashboardTemplate.sections(
      titleKey: metric == null ? _K.title : _label(metric),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: context.ui.spacing.md,
        children: [
          controls,
          Wrap(
            spacing: gap,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AppButton(
                _K.refresh,
                icon: AppIcons.refresh,
                onPressed: cubit.refresh,
              ),
              if (cubit.state[StockSection.stock] case Loaded(:final report))
                time(report),
            ],
          ),
          if (metric != null)
            queue(metric.section)
          else ...[
            _grid(context, [
              if (cubit.state[StockSection.stock] is Loaded)
                for (final m in [
                  StockMetric.available,
                  StockMetric.depleted,
                  StockMetric.low,
                  StockMetric.damaged,
                ])
                  tile(m)
              else
                status(StockSection.stock),
              tile(StockMetric.transit),
            ]),
            const AppText(_K.sites, type: AppTextType.titleMedium),
            for (final w in sites) location(w),
            const AppText(_K.review, type: AppTextType.titleMedium),
            _grid(
              context,
              [
                queue(StockSection.stock),
                queue(StockSection.transfers),
                queue(StockSection.drafts),
              ],
              max: 3,
              wide: true,
            ),
            queue(StockSection.activity),
          ],
        ],
      ),
    );
  }
}
