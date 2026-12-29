import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_divider/app_divider.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import 'pos_controller.dart';
import 'pos_widgets.dart';
import 'pos_big_number_input.dart';

class PosClose extends StatefulWidget {
  const PosClose({super.key, required this.controller, required this.session});
  final PosController controller;
  final int session;
  @override
  State<PosClose> createState() => _PosCloseState();
}

class _PosCloseState extends State<PosClose> {
  PosController get c => widget.controller;
  final counts = <int, TextEditingController>{};
  final reasons = <int, TextEditingController>{};
  PosShiftSummary? summary;
  List<PosCashCountResult>? review;
  bool busy = false;
  AppKey? initialLoadError;
  bool requiresRecount = false;
  PosCashCountAttempt? countAttempt;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (busy || summary != null) return;
    final previousError = initialLoadError;
    setState(() {
      busy = true;
      initialLoadError = null;
    });
    try {
      final rows = await c.repo.cashCurrencies(widget.session);
      final result = await c.repo.shiftSummary(widget.session);
      if (!mounted) return;
      setState(() {
        summary = result;
        for (final row in rows) {
          final id = row.currencyId;
          counts[id] = TextEditingController();
          reasons[id] = TextEditingController();
        }
      });
      if (previousError != null && c.notice == previousError) {
        c.notice = null;
        c.changed();
      }
    } catch (e) {
      if (mounted) {
        c.report(e);
        setState(() => initialLoadError = c.notice);
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    for (final v in [...counts.values, ...reasons.values]) {
      v.dispose();
    }
    super.dispose();
  }

  List<PosJson> _counts() => [
    for (final entry in counts.entries)
      {
        'currency_id': entry.key,
        'counted_amount': posDecimal(posNumber(entry.value.text)).toString(),
      },
  ];
  Future<void> _review() async {
    if (busy) return;
    if (counts.values.any((field) => field.text.trim().isEmpty)) {
      c.report(const ValidationFailure(messageKey: PosKeys.cashCountsRequired));
      return;
    }
    try {
      final counts = _counts();
      final previous = countAttempt;
      if (previous != null && previous.matches(counts)) {
        countAttempt = previous.retry();
      } else {
        String? reason;
        if (requiresRecount ||
            previous != null ||
            summary?.countRecorded == true) {
          reason = await posReasonDialog(
            context,
            title: PosKeys.recount,
            label: PosKeys.recountReason,
          );
          if (reason == null || !mounted) return;
        }
        countAttempt = PosCashCountAttempt(
          uuid: posUuid(),
          counts: counts,
          recountReason: reason,
        );
      }
      setState(() => busy = true);
      final result = await c.repo.expectedCash(
        widget.session,
        counts,
        countAttempt!.uuid,
        recountReason: countAttempt!.recountReason,
      );
      if (!mounted) return;
      setState(() {
        review = result;
        requiresRecount = false;
      });
      if (c.notice == PosKeys.cashRecountRequired ||
          c.notice == PosKeys.cashCountsRequired) {
        c.notice = null;
        c.changed();
      }
      // The server only returns financial totals after a recorded count.
      final afterCount = await c.repo.shiftSummary(widget.session);
      if (mounted) setState(() => summary = afterCount);
    } catch (e) {
      c.report(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _close() async {
    if (busy || review == null) return;
    for (final row in review!) {
      if (posDecimal(row.difference) != Decimal.zero &&
          reasons[row.currencyId]!.text.trim().isEmpty) {
        c.notice = PosKeys.cashDifferenceReasonRequired;
        c.changed();
        return;
      }
    }
    if (!await posConfirm(context, PosKeys.closeConfirm) || !mounted || busy) {
      return;
    }
    setState(() => busy = true);
    try {
      await c.repo.closeShift(widget.session, [
        for (final row in review!)
          {
            'account_id': row.accountId,
            'currency_id': row.currencyId,
            'counted_amount': row.countedAmount,
            'expected_amount': row.expectedAmount,
            'reason': reasons[row.currencyId]!.text.trim(),
          },
      ], countAttempt!.uuid);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      if (e is Failure && e.messageKey == PosKeys.cashRecountRequired) {
        _restartCount();
      }
      c.report(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _restartCount() {
    setState(() {
      review = null;
      countAttempt = null;
      requiresRecount = true;
      for (final field in [...counts.values, ...reasons.values]) {
        field.clear();
      }
    });
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<PosController, int>(
    bloc: c,
    builder: (context, _) => _buildDialog(context),
  );

  Widget _buildDialog(BuildContext context) => AlertDialog(
    title: const AppText(PosKeys.close),
    content: SizedBox(
      width: AppComponentSize.transactionDialogWidth.of(context),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (summary != null) ...[
              AppText.raw(
                '${PosKeys.invoiceCount.tr(context: context)}: ${summary!.invoiceCount}',
              ),
              if (summary!.heldCount > 0)
                const AppText(PosKeys.heldBeforeClose),
              // Do not display cash tender totals before the cashier submits counts.
              if (review != null)
                for (final row in summary!.sales ?? const <PosCurrencyAmount>[])
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const AppText(PosKeys.total),
                      posMoney(c, Money.fromRaw(row.amount, row.currencyId)),
                    ],
                  ),
              if (review != null)
                for (final row in summary!.tenders ?? const <PosShiftTender>[])
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      AppText(posMethodKey(row.paymentMethod)),
                      posMoney(c, Money.fromRaw(row.amount, row.currencyId)),
                    ],
                  ),
            ],
            const AppText(PosKeys.blind),
            for (final entry in counts.entries) ...[
              AppText.raw(
                posCurrencyName(c, entry.key),
                type: AppTextType.titleMedium,
              ),
              BigNumberInput(
                controller: entry.value,
                label: PosKeys.count,
                enabled: !busy && review == null,
              ),
            ],
            if (review != null)
              for (final row in review!) ...[
                const AppDivider(),
                AppText.raw(posCurrencyName(c, row.currencyId)),
                const AppText(PosKeys.expected),
                posMoney(c, Money.fromRaw(row.expectedAmount, row.currencyId)),
                const AppText(PosKeys.difference),
                posMoney(
                  c,
                  Money.fromRaw(row.difference, row.currencyId),
                  large: true,
                ),
                if (posDecimal(row.difference) != Decimal.zero)
                  AppTextField(
                    controller: reasons[row.currencyId]!,
                    labelKey: PosKeys.reason,
                    enabled: !busy,
                    isRequired: true,
                  ),
              ],
            if (busy) const Center(child: AppLoadingIndicator()),
            PosNotice(controller: c),
          ],
        ),
      ),
    ),
    actions: [
      AppButton(
        PosKeys.cancel,
        onPressed: busy ? null : () => Navigator.pop(context, false),
        variant: AppButtonVariant.outlined,
      ),
      if (initialLoadError != null)
        AppButton(PosKeys.retry, onPressed: busy ? null : _load)
      else if (review == null)
        AppButton(
          requiresRecount ? PosKeys.recount : PosKeys.preview,
          onPressed: busy || counts.isEmpty ? null : _review,
        )
      else ...[
        AppButton(
          PosKeys.recount,
          onPressed: busy ? null : _restartCount,
          variant: AppButtonVariant.outlined,
        ),
        AppButton(
          PosKeys.close,
          onPressed: busy ? null : _close,
          variant: AppButtonVariant.danger,
        ),
      ],
    ],
  );
}
