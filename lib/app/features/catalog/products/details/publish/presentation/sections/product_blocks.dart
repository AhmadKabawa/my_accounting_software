import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/cubit/product_review_cubit.dart';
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
    return BlocProvider(
      create: (_) => sl<ProductReviewCubit>(param1: productId)..load(),
      child: ProductReviewContent(scope: currentScope),
    );
  }
}
