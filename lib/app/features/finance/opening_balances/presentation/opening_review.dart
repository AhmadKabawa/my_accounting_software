import './opening_approval.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';
import 'package:accounting_software/app/features/inventory/presentation/routing/inventory_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../domain/opening_command.dart';
import '../domain/opening_models.dart';
import 'localization/opening_keys.dart';
import 'opening_cubit.dart';

String _money(Money amount, OpeningCurrency currency) => AmountFormatter.format(
  amount,
  currency: CurrencyDisplay(
    currencyId: currency.id,
    label: currency.code,
    decimalPlaces:
        (currency.decimalPlaces < amount.amount.scale
                ? amount.amount.scale
                : currency.decimalPlaces)
            .clamp(0, MoneyRounding.maxDecimalPlaces),
  ),
);

class OpeningPreview extends StatelessWidget {
  const OpeningPreview({super.key, required this.flow, required this.command});
  final OpeningCubit flow;
  final OpeningCommand command;

  (OpeningKeys, Map<String, String>) _summary(BuildContext context) {
    final common = {
      'target': command.target.label,
      'date': MaterialLocalizations.of(context).formatFullDate(command.date),
    };
    return switch (command) {
      OpeningStock stock => (
        OpeningKeys.stockSummary,
        {
          ...common,
          'count': stock.lines.length.toString(),
          'totals': _totals(stock),
        },
      ),
      OpeningCash(:final amount, :final currency) => (
        OpeningKeys.cashSummary,
        {...common, 'amount': _money(amount, currency)},
      ),
      OpeningParty(:final amount, :final currency, :final kind) => (
        OpeningKeys.partySummary,
        {
          ...common,
          'amount': _money(amount, currency),
          'kind': OpeningKeys.balanceKind(kind).tr(context: context),
        },
      ),
    };
  }

  String _totals(OpeningStock stock) {
    final currencies = {
      for (final line in stock.lines) line.currency.id: line.currency,
    };
    return stock.totals.entries
        .map((entry) => _money(entry.value, currencies[entry.key]!))
        .join(' · ');
  }

  Future<void> _confirm(BuildContext context) async {
    final (title, args) = _summary(context);
    await showConfirmDialog(
      context,
      titleKey: OpeningKeys.post,
      messageKey: title,
      messageArgs: args,
      severity: ConfirmDialogSeverity.critical,
      requireTypedName: true,
      targetName: command.target.label,
      confirmLabelKey: OpeningKeys.post,
      impactKeys: const [OpeningKeys.impact],
      onConfirm: () async {
        if (!flow.canSubmit(command)) return OpeningKeys.blocked;
        await flow.submit(command);
        return null;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final (title, args) = _summary(context);
    final current = command;
    return FormSection(
      title: OpeningKeys.preview,
      children: [
        AppText.raw(title.tr(context: context, namedArgs: args)),
        if (current is OpeningStock)
          for (final line in current.lines)
            AppText.raw(
              OpeningKeys.stockLine.tr(
                context: context,
                namedArgs: {
                  'variant': line.variant.label,
                  'quantity': line.quantity.toString(),
                  'cost': _money(line.cost, line.currency),
                },
              ),
            ),
        if (current case OpeningCash(notes: final notes) when notes.isNotEmpty)
          AppText.raw(notes),
        const AppText(OpeningKeys.impact),
        AppButton(
          OpeningKeys.post,
          variant: AppButtonVariant.danger,
          isLoading: flow.operation == OpeningOperation.submitting,
          onPressed: flow.canSubmit(command) ? () => _confirm(context) : null,
        ),
      ],
    );
  }
}

class OpeningOperationStatus extends StatelessWidget {
  const OpeningOperationStatus({super.key, required this.flow});
  final OpeningCubit flow;

  @override
  Widget build(BuildContext context) {
    final command = flow.lastCommand;
    if (command == null || command.step != flow.step) {
      return const SizedBox.shrink();
    }
    final (label, severity) = switch (flow.operation) {
      OpeningOperation.posted => (
        OpeningKeys.posted,
        InlineBannerVariant.success,
      ),
      OpeningOperation.rejected => (
        OpeningKeys.rejected,
        InlineBannerVariant.error,
      ),
      OpeningOperation.duplicate => (
        OpeningKeys.duplicate,
        InlineBannerVariant.warning,
      ),
      OpeningOperation.unknown || OpeningOperation.checking => (
        OpeningKeys.unknown,
        InlineBannerVariant.warning,
      ),
      OpeningOperation.partial => (
        OpeningKeys.partial,
        InlineBannerVariant.warning,
      ),
      OpeningOperation.found => (OpeningKeys.found, InlineBannerVariant.info),
      _ => (null, InlineBannerVariant.info),
    };
    if (label == null) return const SizedBox.shrink();
    final correct =
        flow.operation == OpeningOperation.found ||
        flow.operation == OpeningOperation.duplicate;
    return FormSection(
      children: [
        InlineBanner(messageKey: label, variant: severity),
        if (flow.unresolved || flow.operation == OpeningOperation.checking)
          AppButton(
            OpeningKeys.check,
            isLoading: flow.busy,
            onPressed: flow.busy ? null : flow.reconcile,
          ),
        if (correct)
          switch (command) {
            OpeningStock(:final target) when flow.scope.stockCorrection =>
              AppButton(
                OpeningKeys.stockAdjustment,
                onPressed: () =>
                    context.push(InventoryRoutes.newAdjustmentPath(target.id)),
              ),
            OpeningParty(:final target, :final currency)
                when flow.scope.partyCorrection =>
              AppButton(
                OpeningKeys.partyAdjustment,
                onPressed: () => FinanceRoutes.launchAdjustment(
                  context,
                  context.read<AccessCubit>(),
                  partyId: target.id,
                  currencyId: currency.id,
                ),
              ),
            OpeningCash() => const AppText(OpeningKeys.cashCorrection),
            _ => const SizedBox.shrink(),
          },
      ],
    );
  }
}

class OpeningReadinessView extends StatelessWidget {
  const OpeningReadinessView({super.key, required this.flow});
  final OpeningCubit flow;

  @override
  Widget build(BuildContext context) {
    const step = OpeningStep.readiness;
    final data = flow.readiness;
    final loading = flow.loading(step);
    final failed = flow.failure(step) != null;
    final readAt = flow.readAt;
    final locale = MaterialLocalizations.of(context);
    return FormSection(
      children: [
        if (flow.scope.branch != null)
          AppSwitch(
            labelKey: OpeningKeys.branchReview,
            value: flow.reviewBranch != null,
            onChanged: loading || flow.signing ? null : flow.changeScope,
          ),
        if (flow.reviewBranch == null)
          const AppText(OpeningKeys.global)
        else
          AppText.raw('#${flow.reviewBranch}'),
        if (failed)
          const InlineBanner(
            messageKey: OpeningKeys.readinessUnavailable,
            variant: InlineBannerVariant.error,
          ),
        if (readAt != null)
          AppText.raw(
            OpeningKeys.readAt.tr(
              context: context,
              namedArgs: {
                'time':
                    '${locale.formatFullDate(readAt)} '
                    '${locale.formatTimeOfDay(TimeOfDay.fromDateTime(readAt))}',
              },
            ),
          ),
        if (data != null) ...[
          for (final (label, count) in [
            (OpeningKeys.variantsTotal, data.variantsTotal),
            (OpeningKeys.withoutCost, data.variantsWithoutCost),
            (OpeningKeys.stockedWithoutCost, data.variantsWithStockWithoutCost),
            (
              OpeningKeys.accountsWithoutOpening,
              data.financialAccountsWithoutOpening,
            ),
            (OpeningKeys.stockMovements, data.openingStockMovements),
          ])
            AppText.raw(
              '${label.tr(context: context)} · ${locale.formatDecimal(count)}',
            ),
          AppText(
            data.requireCostOnSale
                ? OpeningKeys.policyOn
                : OpeningKeys.policyOff,
          ),
          if (data.variantsWithStockWithoutCost > 0)
            const InlineBanner(
              messageKey: OpeningKeys.readinessBlocked,
              variant: InlineBannerVariant.warning,
            ),
          const AppText(OpeningKeys.readinessReview),
          if (data.ready != null)
            AppText(data.ready! ? OpeningKeys.ready : OpeningKeys.notReady),
          if (data.missing.isNotEmpty) const AppText(OpeningKeys.missing),
          for (final item in data.missing) AppText.raw(item),
          if (flow.canSetPolicy)
            OpeningApproval(key: ObjectKey(data), flow: flow, data: data),
        ],
        AppButton(
          OpeningKeys.refresh,
          isLoading: loading,
          onPressed: loading || flow.signing
              ? null
              : () => flow.changeScope(flow.reviewBranch != null),
        ),
      ],
    );
  }
}
