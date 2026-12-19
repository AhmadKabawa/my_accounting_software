import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

enum BalanceChange { increase, decrease, unchanged }

/// Displays before/after values; it never calculates a balance.
class BalanceStrip extends StatelessWidget {
  const BalanceStrip({
    super.key,
    required this.beforeLabel,
    required this.beforeValue,
    required this.afterLabel,
    required this.afterValue,
    this.change = BalanceChange.unchanged,
  });
  final AppKey beforeLabel;
  final Widget beforeValue;
  final AppKey afterLabel;
  final Widget afterValue;
  final BalanceChange change;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final afterColor = switch (change) {
      BalanceChange.increase => context.ui.theme.semanticColors.success,
      BalanceChange.decrease => scheme.error,
      BalanceChange.unchanged => scheme.onSurface,
    };
    return AppCard(
      child: Wrap(
        spacing: context.ui.spacing.xl,
        runSpacing: context.ui.spacing.sm,
        children: [
          _BalanceValue(label: beforeLabel, value: beforeValue),
          _BalanceValue(
            label: afterLabel,
            value: DefaultTextStyle.merge(
              style: TextStyle(color: afterColor),
              child: afterValue,
            ),
          ),
        ],
      ),
    );
  }
}

class _BalanceValue extends StatelessWidget {
  const _BalanceValue({required this.label, required this.value});
  final AppKey label;
  final Widget value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      AppText(label, color: Theme.of(context).colorScheme.onSurfaceVariant),
      value,
    ],
  );
}
