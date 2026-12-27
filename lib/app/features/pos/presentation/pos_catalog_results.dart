import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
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
  final List<PosJson> rows;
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
          row['product_id'],
          controller.session,
          controller.basket?.uuid,
          controller.basket?.listId,
          controller.basket?.currency,
        )),
        controller: controller,
        item: row,
        view: prefs.view,
        favorite: prefs.favorites.contains(row['product_id']),
        onFavorite: () => onFavorite(row['product_id'] as int),
        onAdded: onAdded,
      );
    }

    final count = rows.length + (hasFooter ? 1 : 0);
    final gap = context.ui.spacing.sm;
    return LayoutBuilder(
      builder: (context, bounds) {
        final font = Theme.of(context).textTheme.bodyMedium!.fontSize!;
        final scale = MediaQuery.textScalerOf(context).scale(font) / font;
        final base = prefs.view == PosCatalogView.images
            ? AppComponentSize.gridTileWidth.of(context)
            : AppComponentSize.compactContentMinWidth.of(context);
        final width = base * scale.clamp(1.0, 2.0);
        final columns = prefs.view == PosCatalogView.list
            ? 1
            : ((bounds.maxWidth + gap) / (width + gap)).floor().clamp(1, count).toInt();
        return ListView.separated(
          itemCount: (count / columns).ceil(),
          separatorBuilder: (_, _) => SizedBox(height: gap),
          itemBuilder: (context, row) {
            final first = row * columns;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < columns; i++) ...[
                  if (i > 0) SizedBox(width: gap),
                  Expanded(
                    child: first + i < count
                        ? item(context, first + i)
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            );
          },
        );
      },
    );
  }
}
