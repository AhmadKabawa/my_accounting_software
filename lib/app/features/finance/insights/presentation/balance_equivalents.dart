import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/finance/insights/domain/insight.dart';
import 'package:accounting_software/app/features/finance/insights/presentation/insights_cubit.dart';
import 'package:accounting_software/app/features/finance/insights/presentation/localization/insight_keys.dart';

class BalanceEquivalents extends StatefulWidget {
  const BalanceEquivalents({super.key, required this.reading, required this.branch});
  final Loaded reading;
  final int branch;

  @override
  State<BalanceEquivalents> createState() => _BalanceEquivalentsState();
}

class _BalanceEquivalentsState extends State<BalanceEquivalents> {
  Future<AppMoneyBatchAmounts>? request;
  late List<Money> amounts;
  late List<int> targets;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load();
  }

  @override
  void didUpdateWidget(BalanceEquivalents oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reading != widget.reading || oldWidget.branch != widget.branch) {
      _load();
    }
  }

  void _load() {
    final settings = AppMoneyDisplayPreferences.maybeOf(context);
    final prefs = settings?.preferences;
    amounts = widget.reading.data.totals.map((e) => e.money!).toList();
    targets = prefs == null || prefs.branchId != widget.branch
        ? []
        : {prefs.primary, ?prefs.secondary}.toList();
    request = targets.isEmpty ? null
        : settings!.load(amounts, targets, AppMoneyBatchKind.book, widget.branch);
  }

  @override
  Widget build(BuildContext context) {
    if (request == null) return const AppText(InsightKeys.noTarget);
    return FutureBuilder<AppMoneyBatchAmounts>(
      key: ValueKey(request),
      future: request,
      builder: (context, result) {
        if (result.connectionState != ConnectionState.done) {
          return const AppText(InsightKeys.loading);
        }
        final values = result.data;
        Widget total(int id) {
          final sum = consolidated(amounts, id, (m) => values?[m]?[id]?.money);
          final display = widget.reading.currencies[id] ??
              values?[amounts.first]?[id]?.currency;
          if (sum == null || display == null || display.currencyId != id) {
            return const AppText(InsightKeys.noRate);
          }
          return AppBatchedMoneyText.resolved(
            money: sum, currency: display, nativeApproximate: true,
            textType: AppTextType.amountLg,
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: context.ui.spacing.sm,
          children: [
            const AppText(InsightKeys.fx, type: AppTextType.titleSmall),
            Wrap(
              spacing: context.ui.spacing.md,
              runSpacing: context.ui.spacing.sm,
              children: [for (final id in targets) total(id)],
            ),
          ],
        );
      },
    );
  }
}
