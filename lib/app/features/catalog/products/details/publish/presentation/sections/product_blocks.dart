import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/localization/publish_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/widgets/product_details_placeholder.dart';

class ReviewBlock extends StatelessWidget {
  const ReviewBlock({super.key});
  @override
  Widget build(BuildContext context) => const ProductDetailsPlaceholder(
    titleKey: ProductPublishKeys.reviewTitle,
    descriptionKey: ProductPublishKeys.reviewDescription,
  );
}
