import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import 'pos_controller.dart';
import 'pos_widgets.dart';

class PosReconciliations extends StatefulWidget {
  const PosReconciliations({super.key, required this.controller});
  final PosController controller;
  @override
  State<PosReconciliations> createState() => _PosReconciliationsState();
}

class _PosReconciliationsState extends State<PosReconciliations> {
  PosController get c => widget.controller;
  List<PosJson> records = [];
  bool busy = true;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final rows = await c.repo.rows('pos_reconciliations', {
        'p_branch': c.access.state.selectedBranchId,
      });
      if (mounted) setState(() => records = rows);
    } catch (e) {
      c.report(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _reverse(PosJson row) async {
    try {
      final reason = await posReasonDialog(
        context,
        title: PosKeys.reverse,
        label: PosKeys.reverseReason,
      );
      if (!mounted || reason == null) return;
      setState(() => busy = true);
      await c.repo.rpc('pos_reverse_reconciliation', {
        'p_id': row['id'],
        'p_reason': reason,
      });
      if (mounted) await _load();
    } catch (e) {
      c.report(e);
      if (mounted) setState(() => busy = false);
    }
  }

  PosKeys _status(Object? value) => switch (value) {
    'POSTED' => PosKeys.postedStatus,
    'REVERSED' => PosKeys.reversedStatus,
    'DRAFT' => PosKeys.draftStatus,
    _ => PosKeys.unknownStatus,
  };

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const AppText(PosKeys.reconcileHistory),
    content: SizedBox(
      width: AppComponentSize.transactionDialogWidth.of(context),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (busy) const Center(child: AppLoadingIndicator()),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final row in records)
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppDateText(
                          value: DateTime.tryParse(
                            row['count_date'].toString(),
                          ),
                        ),
                        AppText(_status(row['status'])),
                        const AppText(PosKeys.difference),
                        posMoney(
                          c,
                          Money.fromRaw(
                            row['difference_amount'],
                            row['currency_id'] as int,
                          ),
                        ),
                        if (row['reason'] != null)
                          AppText.raw(row['reason'].toString()),
                        if (row['status'] == 'POSTED' &&
                            row['reversal_of_id'] == null)
                          AppButton(
                            PosKeys.reverse,
                            onPressed: busy ? null : () => _reverse(row),
                            variant: AppButtonVariant.outlined,
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          PosNotice(controller: c),
        ],
      ),
    ),
    actions: [
      AppButton(
        PosKeys.cancel,
        onPressed: busy ? null : () => Navigator.pop(context),
      ),
    ],
  );
}
