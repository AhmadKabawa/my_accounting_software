import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

class StickySummaryItem {
  const StickySummaryItem({required this.label, required this.value});
  final AppKey label;
  final Widget value;
}

/// Summary surface intended for a persistent footer or pinned sliver.
/// Values and reconciliation logic remain owned by the consuming Feature.
class StickySummaryBar extends StatelessWidget {
  const StickySummaryBar({
    super.key,
    required this.items,
    this.hasMismatch = false,
    this.mismatchLabel,
  }) : assert(!hasMismatch || mismatchLabel != null);

  final List<StickySummaryItem> items;
  final bool hasMismatch;
  final AppKey? mismatchLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            spacing: context.ui.spacing.lg,
            runSpacing: context.ui.spacing.sm,
            alignment: WrapAlignment.spaceBetween,
            children: [
              for (final item in items)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppText(item.label, color: scheme.onSurfaceVariant),
                    item.value,
                  ],
                ),
            ],
          ),
          if (hasMismatch) ...[
            SizedBox(height: context.ui.spacing.sm),
            Row(
              children: [
                AppIcon(AppIcons.error, color: scheme.error),
                SizedBox(width: context.ui.spacing.xs),
                Expanded(child: AppText(mismatchLabel!, color: scheme.error)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
