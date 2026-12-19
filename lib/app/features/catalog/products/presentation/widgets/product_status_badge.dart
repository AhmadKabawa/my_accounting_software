import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/localization/products_keys.dart';

class ProductStatusBadge extends AppBadge {
  ProductStatusBadge(ProductStatus status, {super.key})
    : super(label: productStatusKey(status), tone: productStatusTone(status));
}

ProductsKeys productStatusKey(ProductStatus status) => switch (status) {
  ProductStatus.draft => ProductsKeys.draft,
  ProductStatus.published => ProductsKeys.published,
  ProductStatus.archived => ProductsKeys.archived,
};

AppBadgeTone productStatusTone(ProductStatus status) => switch (status) {
  ProductStatus.draft => AppBadgeTone.warning,
  ProductStatus.published => AppBadgeTone.success,
  ProductStatus.archived => AppBadgeTone.neutral,
};
