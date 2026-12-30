import 'dart:async';

import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_dropdown_menu/app_dropdown_menu.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stat_card/app_stat_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../domain/account_tree.dart';
import '../domain/accounting_models.dart';
import 'accounting_cubit.dart';
import 'account_row.dart';
import 'localization/accounting_keys.dart';
import 'routing/accounting_routes.dart';

class ChartSection extends StatefulWidget {
  const ChartSection({
    super.key,
    required this.snapshot,
    required this.cubit,
    required this.query,
    required this.retryingDisplay,
  });
  final bool retryingDisplay;
  final AccountingSnapshot snapshot;
  final AccountingCubit cubit;
  final Map<String, String> query;

  @override
  State<ChartSection> createState() => _ChartSectionState();
}

class _ChartSectionState extends State<ChartSection> {
  late final _search = TextEditingController(text: widget.query['q']);
  late AccountTree _tree = AccountTree(widget.snapshot.accounts);
  final _expanded = <int>{};
  Timer? _searchTimer;

  @override
  void didUpdateWidget(covariant ChartSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.snapshot.accounts, oldWidget.snapshot.accounts)) {
      _tree = AccountTree(widget.snapshot.accounts);
    }
    if (widget.query['q'] != oldWidget.query['q']) {
      _searchTimer?.cancel();
      final term = widget.query['q'] ?? '';
      if (_search.text != term) _search.text = term;
    }
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _query(String key, String? value) {
    _searchTimer?.cancel();
    final params = {...widget.query, 'q': _search.text};
    if (value == null || value.isEmpty) {
      params.remove(key);
    } else {
      params[key] = value;
    }
    if (params['q'] == '') params.remove('q');
    context.go(Uri(path: AccountingRoutes.chart.path, queryParameters: params).toString());
  }

  void _searchChanged(String value) {
    _searchTimer?.cancel();
    _searchTimer = Timer(const Duration(milliseconds: 250), () {
      if (!mounted || value == (widget.query['q'] ?? '')) return;
      final path = GoRouter.of(context).routeInformationProvider.value.uri.path;
      if (path == AccountingRoutes.chart.path) _query('q', value);
    });
  }

  void _clearFilters() {
    _searchTimer?.cancel();
    _search.clear();
    context.go(AccountingRoutes.chart.path);
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = widget.snapshot;
    final tree = _tree;
    final type = AccountType.values.where((v) => v.name == widget.query['type']).firstOrNull;
    final active = switch (widget.query['active']) {
      'true' => true,
      'false' => false,
      _ => null,
    };
    final order = widget.query['sort'] == 'name' ? AccountOrder.name : AccountOrder.code;
    final filtered = (widget.query['q'] ?? '').isNotEmpty || type != null || active != null;
    final rows = filtered
        ? tree.filtered(search: widget.query['q'] ?? '', type: type, active: active, order: order)
        : tree.roots(order);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stats(context, snapshot),
        context.ui.spacing.gap(AppSpacing.md),
        if (snapshot.accountsFailure case final failure?) ...[
          InlineBanner(messageKey: failure.messageKey, variant: InlineBannerVariant.error),
          AppButton(AccountingKeys.retryAccounts, onPressed: widget.cubit.retryAccounts),
        ],
        if (snapshot.mappingsFailure case final failure?) ...[
          InlineBanner(messageKey: failure.messageKey, variant: InlineBannerVariant.error),
          AppButton(AccountingKeys.retryMappings, onPressed: widget.cubit.retryMappings),
        ],
        for (final failure in [
          snapshot.balancesFailure,
          snapshot.currencyFailure,
        ].whereType<Failure>())
          InlineBanner(messageKey: failure.messageKey, variant: InlineBannerVariant.error),
        if (snapshot.balancesFailure != null || snapshot.currencyFailure != null)
          AppButton(
            AccountingKeys.retryDisplay,
            onPressed: widget.cubit.retryDisplay,
            isLoading: widget.retryingDisplay,
          ),
        AppTextField(
          controller: _search,
          labelKey: AccountingKeys.search,
          onChanged: _searchChanged,
        ),
        context.ui.spacing.gap(AppSpacing.sm),
        Wrap(
          spacing: context.ui.spacing.sm,
          runSpacing: context.ui.spacing.sm,
          children: [
            _menu(
              type == null ? AccountingKeys.type : AccountingKeys.values.byName(type.name),
              {
                AccountingKeys.all: () => _query('type', null),
                for (final item in AccountType.values)
                  AccountingKeys.values.byName(item.name): () => _query('type', item.name),
              },
            ),
            _menu(
              active == null ? AccountingKeys.status : active ? AccountingKeys.active : AccountingKeys.inactive,
              {
                AccountingKeys.all: () => _query('active', null),
                AccountingKeys.active: () => _query('active', 'true'),
                AccountingKeys.inactive: () => _query('active', 'false'),
              },
            ),
            _menu(order == AccountOrder.code ? AccountingKeys.sortCode : AccountingKeys.sortName, {
              AccountingKeys.sortCode: () => _query('sort', 'code'),
              AccountingKeys.sortName: () => _query('sort', 'name'),
            }),
            AppButton(AccountingKeys.expand, variant: AppButtonVariant.outlined,
              onPressed: filtered ? null : () => setState(() => _expanded.addAll(snapshot.accounts.map((a) => a.id)))),
            AppButton(AccountingKeys.collapse, variant: AppButtonVariant.outlined,
              onPressed: filtered ? null : () => setState(_expanded.clear)),
          ],
        ),
        context.ui.spacing.gap(AppSpacing.md),
        if (snapshot.accountsFailure != null)
          const SizedBox.shrink()
        else if (rows.isEmpty)
          AppEmptyState(
            icon: AppIcons.attributes,
            titleKey: filtered ? AccountingKeys.noResults : AccountingKeys.empty,
            descriptionKey: filtered ? AccountingKeys.clear : AccountingKeys.chartDescription,
            action: filtered ? AppButton(AccountingKeys.clear, onPressed: _clearFilters) : null,
          )
        else
          for (final (row, depth) in tree.visibleRows(rows, order, _expanded, flat: filtered))
            _node(row, tree, order, depth, filtered),
      ],
    );
  }

  Widget _node(GlAccount row, AccountTree tree, AccountOrder order, int depth, bool flat) {
    final children = tree.children(row.id, order: order);
    final expanded = _expanded.contains(row.id);
    return AccountRow(
      account: row, snapshot: widget.snapshot, cubit: widget.cubit,
      path: tree.parentPath(row), depth: depth,
      expanded: expanded,
      onToggle: flat || children.isEmpty ? null : () => setState(() {
        if (expanded) {
          _expanded.remove(row.id);
        } else {
          _expanded.add(row.id);
        }
      }),
    );
  }

  Widget _menu(AppKey selected, Map<AppKey, VoidCallback> options) =>
      AppDropdownMenu(
        anchorBuilder: (_, toggle, _) => AppButton(selected, onPressed: toggle, variant: AppButtonVariant.outlined),
        children: [
          for (final entry in options.entries)
            AppDropdownItem(label: entry.key, onPressed: entry.value, selected: selected == entry.key),
        ],
      );

  Widget _stats(BuildContext context, AccountingSnapshot snapshot) {
    final cards = [
      AppStatCard(titleKey: AccountingKeys.total, value: snapshot.counts?.total?.toString(), icon: AppIcons.attributes),
      AppStatCard(titleKey: AccountingKeys.active, value: snapshot.counts?.active?.toString(), icon: AppIcons.checklist),
      AppStatCard(titleKey: AccountingKeys.postable, value: snapshot.counts?.postable?.toString(), icon: AppIcons.payment),
      AppStatCard(titleKey: AccountingKeys.missing, value: snapshot.mappingsFailure == null ? snapshot.missingKeys.length.toString() : null, icon: AppIcons.attributes,
        onTap: snapshot.mappingsFailure == null ? () => context.go('${AccountingRoutes.mapping.path}?missing=1') : null),
    ];
    return LayoutBuilder(builder: (context, constraints) {
      final gap = context.ui.spacing.sm;
      final count = constraints.maxWidth >= AppComponentSize.formContentWidth.of(context) ? 4 : 2;
      final width = (constraints.maxWidth - gap * (count - 1)) / count;
      return Wrap(spacing: gap, runSpacing: gap, children: [
        for (final card in cards) SizedBox(width: width, child: card),
      ]);
    });
  }
}
