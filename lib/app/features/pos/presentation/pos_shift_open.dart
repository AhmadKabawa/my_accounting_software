import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_divider/app_divider.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import 'pos_controller.dart';
import 'pos_widgets.dart';
import 'pos_big_number_input.dart';
import 'pos_open_sessions.dart';

class PosShiftOpen extends StatefulWidget {
  const PosShiftOpen({
    super.key,
    required this.controller,
    required this.onClose,
  });
  final PosController controller;
  final ValueChanged<PosShiftSession> onClose;
  @override
  State<PosShiftOpen> createState() => _PosShiftOpenState();
}

class _PosShiftOpenState extends State<PosShiftOpen> {
  PosController get c => widget.controller;
  int? terminal;
  String uuid = posUuid();
  final counts = <int, TextEditingController>{};
  bool loading = false;
  int _request = 0;
  @override
  void initState() {
    super.initState();
    final branch = c.access.state.selectedBranchId;
    final terminals =
        c.access.state.snapshot?.posTerminals
            .where((t) => t.branchId == branch)
            .toList() ??
        [];
    if (terminals.isNotEmpty) {
      final preferred = terminals.firstWhere(
        (t) => t.isDefault,
        orElse: () => terminals.first,
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _choose(preferred.id);
      });
    }
  }

  Future<void> _choose(int id) async {
    final request = ++_request;
    counts.values.forEach((value) => value.dispose());
    setState(() {
      terminal = id;
      loading = true;
      counts.clear();
      uuid = posUuid();
    });
    try {
      final rows = await c.repo.openingCurrencies(id);
      if (!mounted || request != _request) return;
      setState(
        () => counts.addAll({
          for (final row in rows)
            row.currencyId: TextEditingController(text: '0'),
        }),
      );
    } catch (e) {
      c.report(e);
    } finally {
      if (mounted && request == _request) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    counts.values.forEach((value) => value.dispose());
    super.dispose();
  }

  Widget _terminalChoices(BuildContext context, List<dynamic> terminals) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final item in terminals)
            AppCard(
              padding: AppSpacing.xs,
              selected: terminal == item.id,
              onTap: c.busy || loading ? null : () => _choose(item.id),
              semanticsLabel: item.name,
              child: Row(
                children: [
                  Expanded(child: AppText.raw(item.name)),
                  if (terminal == item.id)
                    Icon(
                      Icons.check_circle,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                ],
              ),
            ),
        ],
      );

  Widget _openingBalances(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText(PosKeys.openingBalances, type: AppTextType.titleMedium),
        context.ui.spacing.gap(AppSpacing.sm),
        for (final entry in counts.entries) ...[
          Row(
            children: [
              Expanded(
                child: AppText.raw(
                  posCurrencyName(c, entry.key),
                  type: AppTextType.titleSmall,
                ),
              ),
              Expanded(
                flex: 3,
                child: BigNumberInput(
                  controller: entry.value,
                  label: PosKeys.amount,
                  enabled: !c.busy && !loading,
                ),
              ),
            ],
          ),
          if (entry.key != counts.keys.last)
            Padding(
              padding: EdgeInsets.symmetric(vertical: context.ui.spacing.sm),
              child: const AppDivider(),
            ),
        ],
      ],
    ),
  );
  Future<void> _open() async {
    try {
      final opening = <PosJson>[
        for (final entry in counts.entries)
          {
            'currency_id': entry.key,
            'amount': posDecimal(posNumber(entry.value.text)).toString(),
          },
      ];
      if (opening.any((row) => posDecimal(row['amount']).sign < 0)) {
        throw const FormatException();
      }
      await c.open(terminal!, opening, uuid);
    } catch (e) {
      c.report(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final branch = c.access.state.selectedBranchId;
    final terminals =
        c.access.state.snapshot?.posTerminals
            .where((t) => t.branchId == branch)
            .toList() ??
        [];
    final user = c.access.state.snapshot?.userId;
    final own = c.sessions.where((s) => s.cashierUserId == user).toList();
    final visible = c.sessions.where((s) => s.branchId == branch).toList();
    return Center(
      child: SizedBox(
        width: AppComponentSize.posShiftWidth.of(context),
        child: ListView(
          padding: EdgeInsets.only(bottom: context.ui.spacing.lg),
          children: [
            if (visible.isNotEmpty) ...[
              PosOpenSessions(
                c: c,
                sessions: [
                  ...visible.where((s) => s.cashierUserId == user),
                  ...visible.where((s) => s.cashierUserId != user),
                ],
                user: user,
                onClose: widget.onClose,
              ),
              context.ui.spacing.gap(AppSpacing.mdLg),
            ],
            if (own.isEmpty && c.allowed) ...[
              if (terminals.isEmpty)
                AppCard(child: const AppText(PosKeys.noAssignment))
              else ...[
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppText(PosKeys.open, type: AppTextType.titleLarge),
                      context.ui.spacing.gap(AppSpacing.sm),
                      AppText(
                        PosKeys.chooseTerminal,
                        type: AppTextType.titleSmall,
                      ),
                      context.ui.spacing.gap(AppSpacing.sm),
                      _terminalChoices(context, terminals),
                      if (loading) ...[
                        context.ui.spacing.gap(AppSpacing.sm),
                        const LinearProgressIndicator(),
                      ],
                    ],
                  ),
                ),
                if (counts.isNotEmpty) ...[
                  context.ui.spacing.gap(AppSpacing.md),
                  _openingBalances(context),
                  context.ui.spacing.gap(AppSpacing.md),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: PosAction(
                      PosKeys.open,
                      large: true,
                      primary: true,
                      onPressed: c.busy || loading || terminal == null
                          ? null
                          : _open,
                    ),
                  ),
                ],
              ],
            ],
          ],
        ),
      ),
    );
  }
}
