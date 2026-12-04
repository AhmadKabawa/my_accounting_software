import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/localization/products_keys.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/widgets/product_primary_image.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/widgets/product_status_badge.dart';

List<DataTableColumn<Product>> productTableColumns() =>
  [
                  DataTableColumn(
                    labelKey: ProductsKeys.productName,
                    sortKey: 'name',
                    priority: DataTableColumnPriority.primary,
                    flex: 3,
                    cellBuilder: (context, item) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            ProductPrimaryImage(item.primaryImageUrl),
                            context.ui.spacing.gap(
                              AppSpacing.md,
                              axis: Axis.horizontal,
                            ),
                            Expanded(child: AppText.raw(item.name, maxLines: 2)),
                          ],
                        ),
                        if (item.modelCode case final modelCode?)
                          Directionality(
                            textDirection: TextDirection.ltr,
                            child: AppText.raw(
                              '${ProductsKeys.modelCode.tr(context: context)}: $modelCode',
                              type: AppTextType.labelSmall,
                            ),
                          ),
                      ],
                    ),
                  ),
                  DataTableColumn(
                    labelKey: ProductsKeys.status,
                    cellBuilder: (_, item) => ProductStatusBadge(item.status),
                  ),
                  DataTableColumn(
                    labelKey: ProductsKeys.brand,
                    cellBuilder: (context, item) => AppText.raw(
                      item.brandName ??
                          ProductsKeys.unavailable.tr(context: context),
                    ),
                  ),
                  DataTableColumn(
                    labelKey: ProductsKeys.productType,
                    priority: DataTableColumnPriority.hiddenOnMobile,
                    cellBuilder: (context, item) => AppText.raw(
                      item.productTypeName ??
                          ProductsKeys.unavailable.tr(context: context),
                    ),
                  ),
                  DataTableColumn(
                    labelKey: ProductsKeys.category,
                    priority: DataTableColumnPriority.hiddenOnMobile,
                    cellBuilder: (context, item) => AppText.raw(
                      item.primaryCategoryName ??
                          ProductsKeys.unavailable.tr(context: context),
                    ),
                  ),
                  DataTableColumn(
                    labelKey: ProductsKeys.createdAt,
                    sortKey: 'createdAt',
                    priority: DataTableColumnPriority.hiddenOnMobile,
                    cellBuilder: (context, item) => AppText.raw(
                      _dateLabel(
                        item.createdAt,
                        ProductsKeys.unavailable.tr(context: context),
                      ),
                    ),
                  ),
                  DataTableColumn(
                    labelKey: ProductsKeys.updatedAt,
                    sortKey: 'updatedAt',
                    priority: DataTableColumnPriority.hiddenOnMobile,
                    cellBuilder: (context, item) => AppText.raw(
                      _dateLabel(
                        item.updatedAt,
                        ProductsKeys.unavailable.tr(context: context),
                      ),
                    ),
                  ),
                  DataTableColumn(
                    labelKey: ProductsKeys.variants,
                    numeric: true,
                    cellBuilder: (context, item) => AppText.raw(
                      ProductsKeys.variantCountLabel.tr(
                        context: context,
                        namedArgs: {
                          'count':
                              item.variantCount?.toString() ??
                              ProductsKeys.unavailable.tr(context: context),
                        },
                      ),
                    ),
                  ),
                ];

String _dateLabel(DateTime? value, String unavailable) {
  if (value == null) return unavailable;
  final local = value.toLocal();
  final month = local.month.toString().padLeft(2, '0');
  final day = local.day.toString().padLeft(2, '0');
  return '${local.year}-$month-$day';
}
