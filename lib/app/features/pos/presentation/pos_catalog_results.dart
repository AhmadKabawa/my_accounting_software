import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_product_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_final_models.dart';
import 'pos_catalog_preferences.dart';
import 'pos_controller.dart';
import 'pos_catalog_product_tile.dart';

class PosCatalogResults extends StatelessWidget {
  const PosCatalogResults({
    super.key,
    required this.controller,
    required this.rows,
    required this.prefs,
    required this.busy,
    required this.failed,
    required this.hasMore,
    required this.onFavorite,
    required this.onAdded,
    required this.onMore,
    required this.onRetry,
    this.onReset,
  });

  final PosController controller;
  final List<PosCatalogProduct> rows;
  final PosCatalogPreferences prefs;
  final bool busy, failed, hasMore;
  final ValueChanged<int> onFavorite;
  final VoidCallback onAdded, onMore, onRetry;
  final VoidCallback? onReset;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) {
      if (busy) return const Center(child: AppLoadingIndicator());
      if (failed) {
        return AppEmptyState(
          icon: AppIcons.error,
          titleKey: PosKeys.error,
          descriptionKey: PosKeys.catalogLoadFailed,
          compact: true,
          action: AppButton(PosKeys.retry, onPressed: onRetry),
        );
      }
      if (!hasMore) {
        return AppEmptyState(
          icon: AppIcons.search,
          titleKey: PosKeys.noResults,
          descriptionKey: PosKeys.catalogNoPublished,
          compact: true,
          action: AppButton(
            onReset == null ? PosKeys.retry : PosKeys.showAllProducts,
            onPressed: onReset ?? onRetry,
            variant: AppButtonVariant.outlined,
          ),
        );
      }
    }
    // Fresh requests clear hasMore immediately; pagination keeps it true.
    final replacing = busy && !hasMore;
    final hasFooter = hasMore || failed;
    Widget item(BuildContext context, int index) {
      if (index == rows.length) {
        return Center(
          child: busy
              ? const AppLoadingIndicator()
              : AppButton(
                  failed ? PosKeys.retry : PosKeys.more,
                  onPressed: onMore,
                  variant: AppButtonVariant.outlined,
                ),
        );
      }
      final row = rows[index];
      return PosCatalogProductTile(
        key: ValueKey((
          row.productId,
          row.matchedVariantId,
          controller.session,
          controller.basket?.uuid,
          controller.basket?.listId,
          controller.basket?.currency,
        )),
        controller: controller,
        item: row,
        interactive: !replacing,
        view: prefs.view,
        favorite: prefs.favorites.contains(row.productId),
        onFavorite: () => onFavorite(row.productId),
        onAdded: onAdded,
      );
    }

    final count = rows.length + (hasFooter ? 1 : 0);
    final gap = context.ui.spacing.sm;
    final grid = LayoutBuilder(
      builder: (context, bounds) {
        final font = Theme.of(context).textTheme.bodyMedium!.fontSize!;
        final scale = MediaQuery.textScalerOf(context).scale(font) / font;
        final layout = switch (prefs.view) {
          PosCatalogView.images => ProductCardLayout.images,
          PosCatalogView.compact => ProductCardLayout.compact,
          PosCatalogView.list => ProductCardLayout.list,
        };
        final width = AppComponentSize.compactContentMinWidth.of(context) *
            scale.clamp(1.0, 2.0);
        final columns = layout == ProductCardLayout.list
            ? 1
            : math.max(1, ((bounds.maxWidth + gap) / (width + gap)).floor());
        final cell = (bounds.maxWidth + gap) / columns - gap;
        return GridView.builder(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: gap,
            mainAxisSpacing: gap,
            mainAxisExtent: AppProductCard.extent(
              context,
              layout,
              cell,
              quickAction: true,
            ),
          ),
          itemCount: count,
          itemBuilder: item,
        );
      },
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeFocus(
          excluding: replacing,
          child: ExcludeSemantics(
            excluding: replacing,
            child: AbsorbPointer(absorbing: replacing, child: grid),
          ),
        ),
        if (replacing)
          Align(
            alignment: Alignment.topCenter,
            child: AppCard(
              padding: AppSpacing.sm,
              child: Semantics(
                liveRegion: true,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const AppLoadingIndicator(),
                    context.ui.spacing.gap(AppSpacing.xs),
                    const Flexible(child: AppText(PosKeys.loading)),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
