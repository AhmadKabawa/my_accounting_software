import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_split_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_menu/app_menu.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/sales_units/presentation/localization/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/sales_units/presentation/state/sales_units_view_controller.dart';

/// Standalone price tab composition. Data, mutations, and dialogs stay owned by
/// the injected pricing content; this widget owns only its tab-level actions.
class ProductPricingSalesUnitsTab extends StatelessWidget {
  const ProductPricingSalesUnitsTab({
    super.key,
    required this.controller,
    required this.content,
    required this.primaryAction,
    required this.onCompletePrices,
    required this.menuEntries,
    required this.menuTooltipKey,
    required this.pendingNewVariantCount,
  });

  final SalesUnitsViewController controller;
  final Widget content;
  final AppKey primaryAction;
  final VoidCallback onCompletePrices;
  final List<AppMenuEntry> menuEntries;
  final AppKey menuTooltipKey;
  final int pendingNewVariantCount;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSplitButton(
          labelKey: primaryAction,
          onPressed: onCompletePrices,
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
        content,
      ],
    ),
  );
}
