import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/entities/product_lifecycle_action.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/entities/product_review_snapshot.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/cubit/product_review_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/localization/publish_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';

abstract final class ProductReviewLifecycleActions {
  static Future<void> perform(
    BuildContext context,
    ProductLifecycleAction action,
    ProductReviewSnapshot snapshot,
    ProductDetailsScope scope,
  ) async {
    final AppKey? messageKey = switch (action) {
      ProductLifecycleAction.publish when snapshot.advisoryGaps.isNotEmpty =>
        ProductPublishKeys.confirmPublishGaps,
      ProductLifecycleAction.archive => ProductPublishKeys.confirmArchive,
      ProductLifecycleAction.restore => ProductPublishKeys.confirmRestore,
      _ => null,
    };
    if (messageKey != null) {
      final confirmed = await showConfirmDialog(
        context,
        titleKey: ProductPublishKeys.reviewTitle,
        messageKey: messageKey,
        messageArgs: action == ProductLifecycleAction.publish
            ? {'count': '${snapshot.advisoryGaps.length}'}
            : null,
        severity: ConfirmDialogSeverity.warning,
      );
      if (!context.mounted || !confirmed) return;
    }

    final cubit = context.read<ProductReviewCubit>();
    await cubit.change(action);
    if (!context.mounted) return;
    final next = cubit.state;
    if (next is ProductReviewLoaded &&
        next.snapshot.status != snapshot.status) {
      scope.events?.publish(StatusChanged(next.snapshot.status));
    }
  }
}
