import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/cubit/product_catalog_stats_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/cubit/product_catalog_stats_state.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/localization/products_keys.dart';

class ProductCatalogStats extends StatelessWidget {
  const ProductCatalogStats({super.key});

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<ProductCatalogStatsCubit, ProductCatalogStatsState>(
        builder: (context, state) {
          final values = [
            (ProductsKeys.totalProducts, state.total),
            (ProductsKeys.draft, state.drafts),
            (ProductsKeys.published, state.published),
            (ProductsKeys.archived, state.archived),
          ];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: context.ui.spacing.md,
                runSpacing: context.ui.spacing.md,
                children: [
                  for (final entry in values)
                    SizedBox(
                      width: context.ui.size.width(
                        AppComponentSize.compactContentMinWidth,
                      ),
                      child: AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(entry.$1, type: AppTextType.labelSmall),
                            context.ui.spacing.gap(AppSpacing.sm),
                            AppText.raw(
                              state.loading
                                  ? ProductsKeys.unavailable.tr(
                                      context: context,
                                    )
                                  : entry.$2?.toString() ??
                                        ProductsKeys.unavailable.tr(
                                          context: context,
                                        ),
                              type: AppTextType.titleSmall,
                              weight: FontWeight.w700,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              if (state.hasError) ...[
                context.ui.spacing.gap(AppSpacing.sm),
                AppText(
                  ProductsKeys.statsUnavailable,
                  type: AppTextType.labelSmall,
                ),
              ],
            ],
          );
        },
      );
}
