import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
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
    for (final value in counts.values) {
      value.dispose();
    }
    setState(() {
      terminal = id;
      loading = true;
      counts.clear();
      uuid = posUuid();
    });
    try {
      final rows = await c.repo.rows('pos_opening_currencies', {
        'p_terminal': id,
      });
      if (!mounted || request != _request) return;
      setState(() {
        for (final row in rows) {
          counts[row['currency_id'] as int] = TextEditingController(text: '0');
        }
      });
    } catch (e) {
      c.report(e);
    } finally {
      if (mounted && request == _request) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    for (final value in counts.values) {
      value.dispose();
    }
    super.dispose();
  }

  String _openedAt(BuildContext context, Object? raw) {
    final value = DateTime.tryParse(raw?.toString() ?? '');
    if (value == null) return raw?.toString() ?? '';
    final local = value.toLocal();
    final date = MaterialLocalizations.of(context).formatMediumDate(local);
    final time = MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(local),
    );
    return '$date · $time';
  }

  Widget _sectionTitle(BuildContext context, AppKey title) => Padding(
    padding: EdgeInsets.only(bottom: context.ui.spacing.sm),
    child: AppText(title, type: AppTextType.titleLarge),
  );

  Widget _openSessions(BuildContext context, List<PosJson> sessions, Object? user) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle(context, PosKeys.openSessions),
        for (final session in sessions) ...[
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppText.raw(
                  (session['pos_terminals'] as Map)['name'].toString(),
                  type: AppTextType.titleMedium,
                ),
                context.ui.spacing.gap(AppSpacing.xs),
                AppText.raw(
                  _openedAt(context, session['opened_at']),
                  type: AppTextType.bodySmall,
                ),
                context.ui.spacing.gap(AppSpacing.smMd),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: context.ui.spacing.sm,
                  runSpacing: context.ui.spacing.sm,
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
          context.ui.spacing.gap(AppSpacing.sm),
        ],
      ],
    );
  }

  Widget _terminalChoices(BuildContext context, List<dynamic> terminals) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = constraints.maxWidth <
                AppComponentSize.fieldMediumWidth.of(context)
            ? constraints.maxWidth
            : AppComponentSize.fieldMediumWidth.of(context);
        return Wrap(
          spacing: context.ui.spacing.sm,
          runSpacing: context.ui.spacing.sm,
          children: [
            for (final item in terminals)
              SizedBox(
                width: cardWidth,
                child: AppCard(
                  selected: terminal == item.id,
                  onTap: c.busy || loading ? null : () => _choose(item.id),
                  semanticsLabel: item.name,
                  child: Row(
                    children: [
                      Expanded(
                        child: AppText.raw(
                          item.name,
                          type: AppTextType.titleMedium,
                        ),
                      ),
                      if (terminal == item.id)
                        Icon(
                          Icons.check_circle,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _openingBalances(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText(PosKeys.openingBalances, type: AppTextType.titleMedium),
        context.ui.spacing.gap(AppSpacing.sm),
        for (final entry in counts.entries) ...[
          AppText.raw(
            posCurrencyName(c, entry.key),
            type: AppTextType.titleSmall,
          ),
          context.ui.spacing.gap(AppSpacing.xs),
          BigNumberInput(
            controller: entry.value,
            label: PosKeys.amount,
            enabled: !c.busy && !loading,
          ),
          if (entry.key != counts.keys.last)
            Padding(
              padding: EdgeInsets.symmetric(
                vertical: context.ui.spacing.sm,
              ),
              child: const AppDivider(),
            ),
        ],
      ],
    ),
  );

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
      padding: EdgeInsets.only(
        bottom: context.ui.spacing.lg,
      ),
      children: [
        if (visible.isNotEmpty) ...[
          _openSessions(context, visible, user),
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
                  AppText(PosKeys.chooseTerminal, type: AppTextType.titleSmall),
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
                      : () async {
                          final opening = <PosJson>[];
                          try {
                            for (final entry in counts.entries) {
                              final amount = posDecimal(
                                posNumber(entry.value.text),
                              );
                              if (amount.sign < 0) {
                                throw const FormatException();
                              }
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
              ),
            ],
          ],
        ],
      ],
    );
  }
}
