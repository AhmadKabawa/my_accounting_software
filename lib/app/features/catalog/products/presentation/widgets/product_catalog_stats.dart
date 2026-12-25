import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_stats_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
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
          final unavailable = ProductsKeys.unavailable.tr(context: context);
          final items = <StatItem<Object>>[
            StatItem<Object>(
              labelKey: ProductsKeys.totalProducts,
              value: state.total?.toString() ?? unavailable,
              icon: AppIcons.products,
              tone: AppBadgeTone.info,
            ),
            StatItem<Object>(
              labelKey: ProductsKeys.draft,
              value: state.drafts?.toString() ?? unavailable,
              icon: AppIcons.edit,
              tone: AppBadgeTone.warning,
            ),
            StatItem<Object>(
              labelKey: ProductsKeys.published,
              value: state.published?.toString() ?? unavailable,
              icon: AppIcons.success,
              tone: AppBadgeTone.success,
            ),
            StatItem<Object>(
              labelKey: ProductsKeys.archived,
              value: state.archived?.toString() ?? unavailable,
              icon: AppIcons.block,
              tone: AppBadgeTone.neutral,
            ),
          ];

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ListStatsBar<Object>(
                items: items,
                selected: null,
                onSelected: null,
                loading: state.loading,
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
