import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit_provider.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_content.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';

class ProductPricingBlock extends StatelessWidget {
  const ProductPricingBlock({super.key, required this.scope});
  final ProductDetailsScope scope;

  @override
  Widget build(BuildContext context) {
    final productId = scope.productId;
    if (productId == null) {
      return const InlineBanner(
        messageKey: ProductPricingKeys.unsavedProduct,
        variant: InlineBannerVariant.info,
      );
    }
    final access = sl<AccessCubit>();
    final canAccess =
        access.can(const Permission('catalog.manage')) ||
        access.can(const Permission('pricing.manage')) ||
        access.can(const Permission('costs.view'));
    if (!canAccess) {
      return const InlineBanner(
        messageKey: ProductPricingKeys.noPermission,
        variant: InlineBannerVariant.warning,
      );
    }
    return BlocProvider.value(
      value: ProductPricingCubitProvider.obtain(scope),
      child: ProductPricingContent(scope: scope),
    );
  }
}
