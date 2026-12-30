import 'dart:math' as math;
import 'package:flutter/material.dart';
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

  Widget _empty() {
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
    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty && (busy || failed || !hasMore)) {
      return SliverToBoxAdapter(child: _empty());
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
      final tile = PosCatalogProductTile(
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
      return ExcludeFocus(
        excluding: replacing,
        child: ExcludeSemantics(
          excluding: replacing,
          child: AbsorbPointer(absorbing: replacing, child: tile),
        ),
      );
    }

    final gap = context.ui.spacing.sm;
    return SliverMainAxisGroup(
      slivers: [
        if (replacing)
          SliverToBoxAdapter(
            child: Semantics(
              liveRegion: true,
              child: Row(children: [
                const AppLoadingIndicator(),
                SizedBox(width: gap),
                const Flexible(child: AppText(PosKeys.loading)),
              ]),
            ),
          ),
        SliverLayoutBuilder(
          builder: (context, bounds) {
            final font = Theme.of(context).textTheme.bodyMedium!.fontSize!;
            final scale = MediaQuery.textScalerOf(context).scale(font) / font;
            final width = AppComponentSize.compactContentMinWidth.of(context) *
                scale.clamp(1.0, 2.0);
            final columns = prefs.view == PosCatalogView.list
                ? 1
                : math.max(1, ((bounds.crossAxisExtent + gap) / (width + gap)).floor());
            return SliverList.builder(
              itemCount: (rows.length / columns).ceil(),
              itemBuilder: (context, line) => Padding(
                padding: EdgeInsets.only(bottom: gap),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var col = 0; col < columns; col++) ...[
                      if (col > 0) SizedBox(width: gap),
                      Expanded(
                        child: line * columns + col < rows.length
                            ? item(context, line * columns + col)
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
        if (hasFooter) SliverToBoxAdapter(child: item(context, rows.length)),
      ],
    );
  }
}
