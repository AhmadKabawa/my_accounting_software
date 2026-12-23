import 'package:dartz/dartz.dart';
import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../../domain/product_activity.dart';
import 'product_task_keys.dart';

class ProductRecentActivity extends StatelessWidget {
  const ProductRecentActivity({
    super.key,
    required this.result,
    this.limit = 5,
  });

  final int limit;
  final Future<Either<Failure, List<ProductActivity>>> result;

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
                            Wrap(
                              spacing: context.ui.spacing.md,
                              runSpacing: context.ui.spacing.xs,
                              children: [
                                AppDateText(value: event.occurredAt),
                                AppText.raw(
                                  ProductTaskKeys.affectedVariants.tr(
                                    context: context,
                                    namedArgs: {
                                      'count': '${event.variantCount}',
                                    },
                                  ),
                                ),
                                if (event.reason case final reason?)
                                  AppText.raw(reason),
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
