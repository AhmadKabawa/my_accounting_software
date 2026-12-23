import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_task_keys.dart';
import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/localization/products_keys.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/widgets/product_identity.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/widgets/product_status_badge.dart';

List<DataTableColumn<Product>> productTableColumns({
  Widget Function(BuildContext, Product)? identityBuilder,
  Widget Function(BuildContext, Product)? priceBuilder,
  Widget Function(BuildContext, Product)? quantityBuilder,
}) => [
  DataTableColumn(
    labelKey: ProductsKeys.productName,
    sortKey: 'name',
    priority: DataTableColumnPriority.primary,
    flex: 3,
    cellBuilder: identityBuilder ?? (_, item) => ProductIdentity(item),
  ),
  if (priceBuilder != null)
    DataTableColumn(labelKey: ProductTaskKeys.price, cellBuilder: priceBuilder),
  if (quantityBuilder != null)
    DataTableColumn(
      labelKey: ProductTaskKeys.quantity,
      cellBuilder: quantityBuilder,
    ),
  DataTableColumn(
    labelKey: ProductsKeys.status,
    cellBuilder: (_, item) => ProductStatusBadge(item.status),
  ),
  DataTableColumn(
    labelKey: ProductsKeys.brand,
    cellBuilder: (context, item) => AppText.raw(
      item.brandName ?? ProductsKeys.unavailable.tr(context: context),
    ),
  ),
  DataTableColumn(
    labelKey: ProductsKeys.productType,
    priority: DataTableColumnPriority.hiddenOnMobile,
    cellBuilder: (context, item) => AppText.raw(
      item.productTypeName ?? ProductsKeys.unavailable.tr(context: context),
    ),
  ),
  DataTableColumn(
    labelKey: ProductsKeys.category,
    priority: DataTableColumnPriority.hiddenOnMobile,
    cellBuilder: (context, item) => AppText.raw(
      item.primaryCategoryName ?? ProductsKeys.unavailable.tr(context: context),
    ),
  ),
  DataTableColumn(
    labelKey: ProductsKeys.createdAt,
    sortKey: 'createdAt',
    priority: DataTableColumnPriority.hiddenOnMobile,
    cellBuilder: (context, item) => AppText.raw(
      _dateLabel(item.createdAt, ProductsKeys.unavailable.tr(context: context)),
    ),
  ),
  DataTableColumn(
    labelKey: ProductsKeys.updatedAt,
    sortKey: 'updatedAt',
    priority: DataTableColumnPriority.hiddenOnMobile,
    cellBuilder: (context, item) => AppText.raw(
      _dateLabel(item.updatedAt, ProductsKeys.unavailable.tr(context: context)),
    ),
  ),
  DataTableColumn(
    labelKey: ProductsKeys.colors,
    numeric: true,
    cellBuilder: (context, item) => AppText.raw(
      item.colorCount?.toString() ??
          ProductsKeys.unavailable.tr(context: context),
    ),
  ),
  DataTableColumn(
    labelKey: ProductsKeys.variants,
    numeric: true,
    cellBuilder: (context, item) => AppText.raw(
      item.variantCount?.toString() ??
          ProductsKeys.unavailable.tr(context: context),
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
