import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:flutter/material.dart';

import '../../domain/portal_catalog_models.dart';
import '../../domain/portal_catalog_repository.dart';
import '../../domain/portal_common.dart';
import '../localization/portal_keys.dart';
import 'product_card.dart';

/// A bounded set of links, using the same category predicate as the catalog.
/// A product can belong to multiple categories, so don't re-filter by primary.
Future<List<PortalProductSummary>?> categoryLinks({
  required PortalCatalogRepository repository,
  required int branch,
  required PortalAudience audience,
  required int product,
  required int? category,
}) async {
  if (category == null || category <= 0) return const [];
  const count = 4;
  final result = await repository.products(
    branch,
    PortalCatalogQuery(
      categoryIds: {category},
      sort: PortalSort.newest,
      limit: count + 1,
    ),
    audience: audience,
  );
  final seen = {product};
  return result.fold(
    (_) => null,
    (page) => page.items
        .where((p) => p.productId > 0 && seen.add(p.productId))
        .take(count)
        .toList(growable: false),
  );
}

class RelatedProducts extends StatelessWidget {
  const RelatedProducts({
    super.key,
    required this.items,
    required this.open,
    required this.retry,
  });

  final List<PortalProductSummary>? items;
  final ValueChanged<int> open;
  final VoidCallback retry;

  @override
  Widget build(BuildContext context) {
    final rows = items;
    if (rows == null) {
      return Wrap(
        spacing: context.ui.spacing.sm,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const AppText(PortalKeys.relatedError),
          AppButton(CommonKeys.retry, onPressed: retry),
        ],
      );
    }
    return LayoutBuilder(
      builder: (context, box) {
        final gap = context.ui.spacing.sm;
        final minimum = AppFieldWidth.small.of(context);
        final columns = ((box.maxWidth + gap) / (minimum + gap))
            .floor()
            .clamp(2, rows.length.clamp(2, 4));
        final width = (box.maxWidth - (columns - 1) * gap) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final p in rows)
              SizedBox(
                width: width,
                child: AppCard(
                  key: ValueKey(p.productId),
                  padding: AppSpacing.sm,
                  onTap: () => open(p.productId),
                  child: PortalProductCard(
                    name: p.name,
                    brand: p.brand?.name,
                    imageUrl: p.imageUrl ?? p.colors
                        .expand((c) => c.imageUrls)
                        .where((url) => url.isNotEmpty)
                        .firstOrNull,
                    price: p.price?.currency == null
                        ? null
                        : PortalPrice(
                            minimum: p.price!.min,
                            maximum: p.price!.max,
                            currency: p.price!.currency!,
                          ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
