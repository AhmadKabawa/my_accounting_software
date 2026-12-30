import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

import 'localization/pos_workspace_keys.dart';
import 'pos_catalog_filters.dart';
import 'pos_catalog_toolbar.dart';

/// The catalog keeps its place in the tree when the category panel folds.
class PosCatalogFrame extends StatelessWidget {
  const PosCatalogFrame({
    super.key,
    required this.input,
    required this.filters,
    required this.toolbar,
    required this.results,
    required this.shown,
    this.retry,
  });

  final Widget input, results;
  final PosCatalogToolbar toolbar;
  final PosCatalogFilters filters;
  final Widget? retry;
  final int? shown;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final gap = context.ui.spacing.sm;
      final panel = AppComponentSize.gridTileWidth.of(context);
      final minCatalog = AppComponentSize.posBasketWidth.of(context);
      final wide = filters.categories.isNotEmpty &&
          bounds.maxWidth >= panel + gap + minCatalog;
      final count = shown;
      final selected = filters.categories
          .where((row) => row.categoryId == filters.selected)
          .firstOrNull;
      final name = selected?.name ??
          PosWorkspaceKeys.allProducts.tr(context: context);
      final controls = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const AppIcon(
                AppIcons.purchase,
                tone: AppIconTone.primary,
                size: AppIconSize.sm,
              ),
              SizedBox(width: context.ui.spacing.xs),
              const Expanded(
                child: AppText(
                  PosWorkspaceKeys.catalog,
                  type: AppTextType.titleMedium,
                  maxLines: 1,
                  useEllipsis: true,
                ),
              ),
              toolbar.viewSwitcher(),
            ],
          ),
          context.ui.spacing.gap(AppSpacing.xs),
          input,
          if (!wide && filters.categories.isNotEmpty) ...[
            context.ui.spacing.gap(AppSpacing.xs),
            filters,
          ],
          ?retry,
          context.ui.spacing.gap(AppSpacing.xs),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: gap,
            runSpacing: context.ui.spacing.xs,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Tooltip(
                      message: name,
                      child: AppText.raw(
                        name,
                        type: AppTextType.titleSmall,
                        maxLines: 1,
                        useEllipsis: true,
                      ),
                    ),
                  ),
                  if (count != null) ...[
                    SizedBox(width: gap),
                    AppText.raw(
                      PosWorkspaceKeys.shown.tr(
                        context: context,
                        namedArgs: {'count': count.toString()},
                      ),
                      type: AppTextType.bodySmall,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ],
                ],
              ),
              toolbar,
            ],
          ),
        ],
      );
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (wide) ...[
            SizedBox(width: panel, child: filters.directory()),
            SizedBox(width: gap),
          ],
          Expanded(
            key: const ValueKey('pos.products'),
            child: AppCard(
              padding: AppSpacing.sm,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // The live camera may expand beyond a short terminal.
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: bounds.maxHeight * 0.65,
                    ),
                    child: SingleChildScrollView(
                      primary: false,
                      child: controls,
                    ),
                  ),
                  context.ui.spacing.gap(AppSpacing.sm),
                  Expanded(child: results),
                ],
              ),
            ),
          ),
        ],
      );
    },
  );
}
