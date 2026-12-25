import 'package:dartz/dartz.dart' show Either;
import 'package:flutter/widgets.dart';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../../domain/cost_entry.dart';
import '../../domain/product_cost_list_repository.dart';
import '../localization/costs_keys.dart';
import 'cost_record_cells.dart';

class ProductCostVariantsSection extends StatefulWidget {
  const ProductCostVariantsSection({
    super.key,
    required this.repository,
    required this.productId,
    required this.currencyId,
  });

  final ProductCostListRepository repository;
  final int productId;
  final int? currencyId;

  @override
  State<ProductCostVariantsSection> createState() =>
      _ProductCostVariantsSectionState();
}

class _ProductCostVariantsSectionState
    extends State<ProductCostVariantsSection> {
  late Future<Either<Failure, ProductCostVariants>> _result;
  bool _lastPurchase = false;

  Future<Either<Failure, ProductCostVariants>> _load() => widget.repository
      .variants(widget.productId, currencyId: widget.currencyId);

  @override
  void initState() {
    super.initState();
    _result = _load();
  }

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<Either<Failure, ProductCostVariants>>(
        future: _result,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: AppLoadingIndicator());
          }
          return snapshot.data?.fold(
                (failure) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: context.ui.spacing.sm,
                  children: [
                    AppText(failure.messageKey),
                    AppButton(
                      CommonKeys.retry,
                      onPressed: () => setState(() => _result = _load()),
                    ),
                  ],
                ),
                (variants) => variants.rows.isEmpty
                    ? const AppText(CommonKeys.noValue)
                    : AppMoneyDisplayBatch(
                        amounts: [
                          for (final row in variants.rows)
                            for (final value in [
                              row.averageCost,
                              row.lastPurchaseCost,
                            ])
                              if (value != null)
                                Money.fromRaw(value, row.currencyId),
                        ],
                        kind: AppMoneyBatchKind.book,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: context.ui.spacing.sm,
                          children: [
                            if (variants.truncated)
                              const InlineBanner(
                                messageKey: CostsKeys.costDetailsTruncated,
                              ),
                            Wrap(
                              spacing: context.ui.spacing.sm,
                              runSpacing: context.ui.spacing.xs,
                              children: [
                                AppButton(
                                  CostsKeys.averageCost,
                                  size: AppButtonSize.small,
                                  variant: !_lastPurchase
                                      ? AppButtonVariant.secondary
                                      : AppButtonVariant.text,
                                  onPressed: () =>
                                      setState(() => _lastPurchase = false),
                                ),
                                AppButton(
                                  CostsKeys.lastPurchaseCost,
                                  size: AppButtonSize.small,
                                  variant: _lastPurchase
                                      ? AppButtonVariant.secondary
                                      : AppButtonVariant.text,
                                  onPressed: () =>
                                      setState(() => _lastPurchase = true),
                                ),
                              ],
                            ),
                            for (final row in variants.rows)
                              _columns(
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    AppText.raw(row.variantName ?? row.sku),
                                    if (row.variantName != null &&
                                        row.sku.isNotEmpty)
                                      AppText.raw(
                                        row.sku,
                                        type: AppTextType.bodySmall,
                                      ),
                                  ],
                                ),
                                _amount(
                                  row,
                                  _lastPurchase
                                      ? row.lastPurchaseCost
                                      : row.averageCost,
                                ),
                              ),
                          ],
                        ),
                      ),
              ) ??
              const AppText(CostsKeys.productSummaryUnavailable);
        },
      );

  Widget _columns(Widget name, Widget value) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: context.ui.spacing.md,
    children: [
      Expanded(flex: 2, child: name),
      Expanded(child: value),
    ],
  );

  Widget _amount(CostEntry row, String? value) => costAmount(
    value,
    currencyId: row.currencyId,
    decimalPlaces: row.currencyDecimalPlaces,
    increment: row.currencyRoundingIncrement,
    method: row.currencyRoundingMethod,
    code: row.currencyCode,
    useDisplayPreferences: true,
  );
}
