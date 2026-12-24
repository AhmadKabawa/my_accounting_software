import 'package:dartz/dartz.dart';
import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../../domain/product_activity.dart';
import '../../domain/product_activity_scope.dart';
import '../../domain/product_context.dart';
import '../../domain/variant_scope.dart';
import 'product_task_keys.dart';

class ProductRecentActivity extends StatelessWidget {
  const ProductRecentActivity({
    super.key,
    required this.result,
    this.limit = 5,
    this.product,
  });

  final int limit;
  final Future<Either<Failure, List<ProductActivity>>> result;
  final ProductContext? product;

  String _scopeLabel(BuildContext context, ProductActivity event) {
    final model = product;
    final scope = model == null
        ? null
        : ProductActivityScope.describe(event, model);
    if (scope != null) {
      final colors = scope.colors.join(' · ');
      final sizes = scope.sizes.join(' · ');
      final (key, arguments) = switch (scope.kind) {
        VariantScopeKind.wholeProduct => (
          ProductTaskKeys.activityWholeProduct,
          <String, String>{},
        ),
        VariantScopeKind.colors => (
          ProductTaskKeys.activityColors,
          {'colors': colors},
        ),
        VariantScopeKind.sizes => (
          ProductTaskKeys.activitySizes,
          {'sizes': sizes},
        ),
        VariantScopeKind.colorSize => (
          ProductTaskKeys.activityColorSize,
          {'colors': colors, 'sizes': sizes},
        ),
        VariantScopeKind.variants => (null, <String, String>{}),
      };
      return key?.tr(context: context, namedArgs: arguments) ?? scope.sku!;
    }
    return ProductTaskKeys.affectedVariants.tr(
      context: context,
      namedArgs: {'count': '${event.variantCount}'},
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: context.ui.spacing.sm,
    children: [
      const AppText(
        ProductTaskKeys.recentActivity,
        type: AppTextType.titleSmall,
      ),
      FutureBuilder<Either<Failure, List<ProductActivity>>>(
        future: result,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: AppLoadingIndicator());
          }
          return snapshot.data?.fold(
                (failure) => AppText(
                  failure is NotFoundFailure
                      ? ProductTaskKeys.activityUnavailable
                      : failure.messageKey,
                ),
                (events) => events.isEmpty
                    ? const AppText(ProductTaskKeys.noActivity)
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: context.ui.spacing.sm,
                        children: [
                          for (final event in events.take(limit))
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: context.ui.spacing.xs,
                              children: [
                                AppText.raw(
                                  _scopeLabel(context, event),
                                  type: AppTextType.titleSmall,
                                ),
                                if (event.module == 'cost')
                                  const AppText(ProductTaskKeys.accountingCost),
                                if (event.actorId case final actor?)
                                  AppText.raw(
                                    ProductTaskKeys.actorReference.tr(
                                      context: context,
                                      namedArgs: {'id': actor},
                                    ),
                                    type: AppTextType.bodySmall,
                                  ),
                                if (event.module == 'cost')
                                  for (final change in event.changes)
                                    Wrap(
                                      spacing: context.ui.spacing.sm,
                                      runSpacing: context.ui.spacing.xs,
                                      children: [
                                        if (change['sku'] case final String sku)
                                          AppText.raw(sku),
                                        if (change['old_cost'] case final old?)
                                          AppText.raw(
                                            ProductTaskKeys.previousValue.tr(
                                              context: context,
                                              namedArgs: {'value': '$old'},
                                            ),
                                          ),
                                        if (change['new_cost'] case final updated?)
                                          AppText.raw(
                                            ProductTaskKeys.updatedValue.tr(
                                              context: context,
                                              namedArgs: {'value': '$updated'},
                                            ),
                                          ),
                                      ],
                                    ),
                                if (event.reason case final reason?)
                                  AppText.raw(reason),
                                AppDateText(value: event.occurredAt),
                              ],
                            ),
                        ],
                      ),
              ) ??
              const AppText(ProductTaskKeys.activityUnavailable);
        },
      ),
    ],
  );
}
