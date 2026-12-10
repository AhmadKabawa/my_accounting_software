import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/localization/publish_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/sections/product_review_content.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/widgets/product_details_placeholder.dart';

class ReviewBlock extends StatelessWidget {
  const ReviewBlock({super.key, this.scope});

  final ProductDetailsScope? scope;

  @override
  Widget build(BuildContext context) {
    final currentScope = scope;
    final productId = currentScope?.productId;
    if (currentScope == null || productId == null) {
      return const ProductDetailsPlaceholder(
        titleKey: ProductPublishKeys.reviewTitle,
        descriptionKey: ProductPublishKeys.reviewDescription,
      );
    }
    return ProductReviewContent(scope: currentScope);
  }
}
