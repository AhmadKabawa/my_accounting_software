import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/cubit/product_review_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/localization/publish_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/widgets/review_advisory_card.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/widgets/review_missing_items_card.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/widgets/review_step_card.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/widgets/review_summary_card.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';

class ReviewBlock extends StatelessWidget {
  const ReviewBlock({super.key, required this.scope});

  final ProductDetailsScope scope;

  @override
  Widget build(BuildContext context) {
    final productId = scope.productId;
    if (productId == null) {
      return const AppText(ProductPublishKeys.reviewLoadFailed);
    }
    return BlocProvider(
      create: (_) => sl<ProductReviewCubit>(param1: productId)..load(),
      child: const _ReviewContent(),
    );
  }
}

class _ReviewContent extends StatelessWidget {
  const _ReviewContent();

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<ProductReviewCubit, ProductReviewState>(
        builder: (context, state) {
          if (state is ProductReviewLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is ProductReviewError) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(state.failure.messageKey),
                context.ui.spacing.gap(AppSpacing.sm, axis: Axis.vertical),
                AppButton(
                  ProductPublishKeys.retry,
                  onPressed: () => context.read<ProductReviewCubit>().retry(),
                  variant: AppButtonVariant.secondary,
                ),
              ],
            );
          }
          if (state is! ProductReviewLoaded) {
            return const SizedBox.shrink();
          }

          final snapshot = state.snapshot;
          final completed = snapshot.steps
              .where((step) => step.isComplete)
              .length;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ReviewSummaryCard(
                snapshot: snapshot,
                completed: completed,
              ),
              context.ui.spacing.gap(AppSpacing.md, axis: Axis.vertical),
              ReviewMissingItemsCard(items: snapshot.missingRequired),
              context.ui.spacing.gap(AppSpacing.md, axis: Axis.vertical),
              for (final step in snapshot.steps) ...[
                ReviewStepCard(step: step),
                context.ui.spacing.gap(AppSpacing.sm, axis: Axis.vertical),
              ],
              if (snapshot.advisoryGaps.isNotEmpty)
                ReviewAdvisoryCard(codes: snapshot.advisoryGaps),
            ],
          );
        },
      );
}
