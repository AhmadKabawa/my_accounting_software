import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import '../domain/pos_final_models.dart' as balances;
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import 'pos_controller.dart';
import 'pos_widgets.dart';

class PosShiftBalances extends StatefulWidget {
  const PosShiftBalances({
    super.key,
    required this.controller,
    required this.session,
  });
  final PosController controller;
  final PosShiftSession session;

  @override
  State<PosShiftBalances> createState() => _PosShiftBalancesState();
}

class _PosShiftBalancesState extends State<PosShiftBalances> {
  PosController get c => widget.controller;
  balances.PosShiftBalances? snapshot;
  bool loading = true;
  bool failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!c.canViewShiftBalances(widget.session)) {
      setState(() {
        loading = false;
        failed = true;
        snapshot = null;
      });
      return;
    }
    setState(() {
      loading = true;
      failed = false;
      snapshot = null;
    });
    try {
      final result = await c.repo.shiftBalances(widget.session.id);
      if (!mounted) return;
      if (c.canViewShiftBalances(widget.session)) {
        setState(() => snapshot = result);
      }
    } catch (e) {
      if (!mounted) return;
      c.report(e);
      setState(() => failed = true);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const AppText(PosKeys.shiftBalances),
    content: SizedBox(
      width: AppComponentSize.transactionDialogWidth.of(context),
      child: !c.canViewShiftBalances(widget.session)
          ? const AppText(PosKeys.noPermission)
          : loading
          ? const Center(child: AppLoadingIndicator())
          : failed
          ? PosNotice(controller: c)
          : SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppText.raw(widget.session.terminalName),
                  if (snapshot?.asOf case final DateTime at)
                    AppDateText(value: at),
                  if (snapshot?.lines.isEmpty ?? true)
                    const AppText(PosKeys.noResults),
                  for (final row in
                      snapshot?.lines ?? const <balances.PosShiftBalanceLine>[]) ...[
                    context.ui.spacing.gap(AppSpacing.xs),
                    _line(row),
                  ],
                ],
              ),
            ),
    ),
    actions: [
      AppButton(
        PosKeys.retry,
        onPressed: loading || !c.canViewShiftBalances(widget.session)
            ? null
            : _load,
        icon: AppIcons.refresh,
        variant: AppButtonVariant.outlined,
      ),
      AppButton(
        PosKeys.cancel,
        onPressed: () => Navigator.pop(context),
        variant: AppButtonVariant.outlined,
      ),
    ],
  );

  Widget _line(balances.PosShiftBalanceLine row) {
    return AppCard(
      padding: AppSpacing.sm,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText(
            posMethodKey(row.paymentMethod),
            type: AppTextType.titleMedium,
          ),
          AppText.raw(
            row.currencyCode,
            type: AppTextType.bodySmall,
          ),
          for (final (key, amount) in [
            (PosKeys.opening, row.opening),
            (PosKeys.receipts, row.receipts),
            (PosKeys.payouts, row.payouts),
            (PosKeys.change, row.changeGiven),
            (PosKeys.expected, row.expected),
          ])
            PosSummaryRow(
              label: key,
              value: posMoney(c, Money(amount, row.currencyId)),
            ),
        ],
      ),
    );
  }
}
