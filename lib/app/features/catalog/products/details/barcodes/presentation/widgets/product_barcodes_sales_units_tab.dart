import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_split_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_menu/app_menu.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/sales_units/presentation/localization/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/sales_units/presentation/state/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/sales_units/presentation/state/sales_units_view_controller.dart';

/// Standalone barcode tab composition. Barcode draft lifecycle and scan/print
/// dependencies are supplied by the caller through [contentBuilder] and menu entries.
class ProductBarcodesSalesUnitsTab extends StatelessWidget {
  const ProductBarcodesSalesUnitsTab({
    super.key,
    required this.controller,
    required this.contentBuilder,
    required this.primaryAction,
    required this.completeCount,
    required this.canManageBarcodes,
    required this.onCompleteBarcodes,
    required this.menuEntries,
    required this.menuTooltipKey,
    required this.pendingNewVariantCount,
  });

  final SalesUnitsViewController controller;
  final Widget Function(SalesUnitsViewState state, bool readOnly) contentBuilder;
  final AppKey primaryAction;
  final int completeCount;
  final bool canManageBarcodes;
  final VoidCallback onCompleteBarcodes;
  final List<AppMenuEntry> menuEntries;
  final AppKey menuTooltipKey;
  final int pendingNewVariantCount;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (canManageBarcodes)
          AppSplitButton.raw(
            primaryAction.tr(
              context: context,
              namedArgs: {'count': completeCount.toString()},
            ),
            onPressed: onCompleteBarcodes,
            entries: menuEntries,
            menuTooltipKey: menuTooltipKey,
          ),
        if (pendingNewVariantCount > 0) ...[
          SizedBox(height: context.ui.spacing.sm),
          AppText.raw(
            SalesUnitsKeys.pendingNewVariantsBanner.tr(
              context: context,
              namedArgs: {'count': pendingNewVariantCount.toString()},
            ),
          ),
        ],
        SizedBox(height: context.ui.spacing.sm),
        contentBuilder(controller.state, !canManageBarcodes),
      ],
    ),
  );
}
