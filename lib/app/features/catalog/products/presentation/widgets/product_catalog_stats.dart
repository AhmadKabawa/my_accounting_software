import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final entry in values)
                    SizedBox(
                      width: 172,
                      child: AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(
                              entry.$1,
                              type: AppTextType.labelSmall,
                            ),
                            const SizedBox(height: 8),
                            AppText.raw(
                              state.loading
                                  ? '—'
                                  : entry.$2?.toString() ?? '—',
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
                const SizedBox(height: 8),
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
