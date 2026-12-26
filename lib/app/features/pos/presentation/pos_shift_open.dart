import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import 'pos_controller.dart';
import 'pos_widgets.dart';
import 'pos_big_number_input.dart';
import 'pos_reconciliations.dart';

class PosShiftOpen extends StatefulWidget {
  const PosShiftOpen({
    super.key,
    required this.controller,
    required this.onClose,
  });
  final PosController controller;
  final ValueChanged<PosJson> onClose;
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
    setState(() {
      terminal = id;
      loading = true;
    });
    try {
      final rows = await c.repo.rows('pos_opening_currencies', {
        'p_terminal': id,
      });
      if (!mounted || request != _request) return;
      for (final v in counts.values) {
        v.dispose();
      }
      setState(() {
        counts.clear();
        for (final row in rows) {
          counts[row['currency_id'] as int] = TextEditingController(text: '0');
        }
        uuid = posUuid();
      });
    } catch (e) {
      c.report(e);
    } finally {
      if (mounted && request == _request) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    for (final v in counts.values) {
      v.dispose();
    }
    super.dispose();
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
    final own = c.sessions.where((s) => s['cashier_user_id'] == user).toList();
    final visible = c.sessions
        .where((s) => (s['pos_terminals'] as Map)['branch_id'] == branch)
        .toList();
    return ListView(
      children: [
        AppText(PosKeys.open, type: AppTextType.headlineMedium),
        if (c.can('accounting.post') ||
            (c.can('reconcile.cash') && c.can('pos.manage')))
          AppButton(
            PosKeys.reconcileHistory,
            onPressed: c.busy
                ? null
                : () => showDialog<void>(
                    context: context,
                    builder: (_) => PosReconciliations(controller: c),
                  ),
            variant: AppButtonVariant.outlined,
          ),
        context.ui.spacing.gap(AppSpacing.md),
        for (final session in visible)
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText.raw(
                  (session['pos_terminals'] as Map)['name'].toString(),
                  type: AppTextType.titleLarge,
                ),
                AppText.raw(session['opened_at'].toString()),
                Wrap(
                  spacing: context.ui.spacing.sm,
                  children: [
                    if (session['cashier_user_id'] == user &&
                        c.allowed &&
                        c.can('sales.create'))
                      AppButton(
                        PosKeys.resume,
                        onPressed: c.busy ? null : () => c.select(session),
                        size: AppButtonSize.large,
                      ),
                    if (c.can('reconcile.cash'))
                      AppButton(
                        PosKeys.close,
                        onPressed: c.busy
                            ? null
                            : () => widget.onClose(session),
                        variant: AppButtonVariant.outlined,
                        size: AppButtonSize.large,
                      ),
                  ],
                ),
              ],
            ),
          ),
        if (own.isEmpty && c.allowed) ...[
          if (terminals.isEmpty)
            const AppText(PosKeys.noAssignment)
          else ...[
            PosPicker<int>(
              label: PosKeys.terminal,
              selected: terminal,
              options: terminals
                  .map((t) => AppEntityOption(value: t.id, label: t.name))
                  .toList(),
              onChanged: (id) {
                if (id != null) _choose(id);
              },
              enabled: !c.busy && !loading,
            ),
            if (loading) const LinearProgressIndicator(),
            for (final entry in counts.entries)
              Padding(
                padding: EdgeInsets.only(top: context.ui.spacing.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText.raw(
                      '${PosKeys.opening.tr(context: context)} · ${posCurrencyName(c, entry.key)}',
                    ),
                    BigNumberInput(
                      controller: entry.value,
                      label: PosKeys.amount,
                      enabled: !c.busy,
                    ),
                  ],
                ),
              ),
            context.ui.spacing.gap(AppSpacing.md),
            PosAction(
              PosKeys.open,
              large: true,
              primary: true,
              onPressed: c.busy || loading || terminal == null || counts.isEmpty
                  ? null
                  : () async {
                      final opening = <PosJson>[];
                      try {
                        for (final entry in counts.entries) {
                          final amount = posDecimal(
                            posNumber(entry.value.text),
                          );
                          if (amount.sign < 0) throw const FormatException();
                          opening.add({
                            'currency_id': entry.key,
                            'amount': amount.toString(),
                          });
                        }
                        await c.open(terminal!, opening, uuid);
                      } catch (e) {
                        c.report(e);
                      }
                    },
            ),
          ],
        ],
      ],
    );
  }
}
