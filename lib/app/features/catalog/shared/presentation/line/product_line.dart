import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import '../../domain/product_rollup_repository.dart';
import '../tasks/product_task_keys.dart';
import 'product_line_profile.dart';
import 'product_line_alert.dart';
import 'rollup_chips.dart';

/// Shared closed line. Identity is supplied by the existing surface adapter;
/// expansion is controlled by its parent list, never a request in build().
class ProductLine extends StatelessWidget {
  const ProductLine({
    super.key,
    required this.profile,
    required this.identity,
    required this.rollups,
    this.unavailable = false,
    this.expanded = false,
    this.onToggle,
    this.showAllMeasures = false,
    this.actionForMeasure,
    this.detailsActionKey,
    this.showDetailsKey = ProductTaskKeys.expandVariants,
    this.hideDetailsKey = ProductTaskKeys.collapseVariants,
  });
  final ProductLineProfile profile;
  final Widget identity;
  final List<ProductRollup> rollups;
  final bool unavailable;
  final bool expanded;
  final VoidCallback? onToggle;
  final bool showAllMeasures;
  final VoidCallback? Function(ProductRollup measure)? actionForMeasure;
  final AppKey? detailsActionKey;
  final AppKey showDetailsKey;
  final AppKey hideDetailsKey;

  @override
  Widget build(BuildContext context) {
    final firstByMeasure = <ProductRollupMeasure, ProductRollup>{};
    final additional = <ProductRollup>[];
    for (final row in rollups) {
      if (!profile.measures.contains(row.measure)) continue;
      if (firstByMeasure.containsKey(row.measure)) {
        additional.add(row);
      } else {
        firstByMeasure[row.measure] = row;
      }
    }
    final visible = [
      for (final measure in profile.measures)
        if (firstByMeasure[measure] case final row?) row,
      ...additional,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.sm,
      children: [
        identity,
        if (visible.isNotEmpty || unavailable || onToggle != null)
          Row(
            children: [
              Expanded(
                child: RollupChips(
                  rollups: visible,
                  unavailable: unavailable,
                  showAll: showAllMeasures,
                  showIssueDetails: expanded,
                  actionForMeasure: actionForMeasure,
                ),
              ),
              if (detailsActionKey case final label? when onToggle != null)
                AppButton(
                  expanded ? hideDetailsKey : label,
                  icon: expanded ? AppIcons.collapse : AppIcons.expand,
                  size: AppButtonSize.small,
                  variant: AppButtonVariant.text,
                  onPressed: onToggle,
                )
              else if (onToggle != null)
                AppIconButton(
                  expanded ? AppIcons.collapse : AppIcons.expand,
                  tooltipKey: expanded ? hideDetailsKey : showDetailsKey,
                  onPressed: onToggle,
                ),
            ],
          ),
        if (!expanded && ProductLineAlert.labelFor(visible) != null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: ProductLineAlert(rollups: visible),
          ),
      ],
    );
  }
}
