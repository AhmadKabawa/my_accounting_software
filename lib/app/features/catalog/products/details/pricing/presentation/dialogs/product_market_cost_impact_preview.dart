import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';

class MarketCostImpactRow {
  const MarketCostImpactRow({
    required this.variantId,
    required this.sku,
    required this.currentPrice,
    required this.projectedPrice,
    required this.status,
  });
  final int variantId;
  final String sku;
  final String currentPrice;
  final String projectedPrice;
  final String status;
}

class MarketCostImpactPreviewDialog extends StatelessWidget {
  const MarketCostImpactPreviewDialog({
    super.key,
    required this.rows,
    required this.affectedCount,
  });
  final List<MarketCostImpactRow> rows;
  final int affectedCount;

  @override
  Widget build(BuildContext context) {
    final manual = rows
        .where(
          (row) =>
              row.status ==
              ProductPricingKeys.marketCostManualUnchanged.tr(context: context),
        )
        .length;
    final average = rows
        .where(
          (row) =>
              row.status ==
              ProductPricingKeys.marketCostAverageUnchanged.tr(
                context: context,
              ),
        )
        .length;
    final projected = rows
        .where(
          (row) =>
              row.status ==
              ProductPricingKeys.marketCostEstimated.tr(context: context),
        )
        .length;
    final unavailable = affectedCount - manual - average - projected;
    final summary = ProductPricingKeys.marketCostImpactSummary.tr(
      context: context,
      namedArgs: {
        'count': affectedCount.toString(),
        'manual': manual.toString(),
        'average': average.toString(),
        'projected': projected.toString(),
        'unavailable': unavailable.toString(),
      },
    );
    final columns = <DataTableColumn<MarketCostImpactRow>>[
      DataTableColumn(
        labelKey: ProductPricingKeys.marketCostVariant,
        priority: DataTableColumnPriority.primary,
        cellBuilder: (_, row) => AppText.raw(row.sku),
      ),
      DataTableColumn(
        labelKey: ProductPricingKeys.price,
        cellBuilder: (_, row) => AppText.raw(row.currentPrice),
      ),
      DataTableColumn(
        labelKey: ProductPricingKeys.rulePrice,
        cellBuilder: (_, row) => AppText.raw(row.projectedPrice),
      ),
      DataTableColumn(
        labelKey: ProductPricingKeys.source,
        cellBuilder: (_, row) => AppText.raw(row.status),
      ),
    ];
    return AppFormDialog(
      titleKey: ProductPricingKeys.marketCostPreviewTitle,
      onSave: () async => Navigator.of(context).pop(true),
      saveEnabled: true,
      dirty: false,
      requireDirtyToSave: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const InlineBanner(
            messageKey: ProductPricingKeys.marketCostPreviewEstimated,
            variant: InlineBannerVariant.warning,
          ),
          AppCard(child: AppText.raw(summary)),
          AppText.raw(
            ProductPricingKeys.marketCostImpactRows.tr(context: context),
          ),
          if (rows.isEmpty)
            const AppText(ProductPricingKeys.marketCostNoRows)
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width:
                    context.ui.size.width(
                      AppComponentSize.tableColumnPrimaryMin,
                    ) +
                    context.ui.size.width(AppComponentSize.tableColumnMin) *
                        _marketImpactSecondaryColumnCount,
                child: AppDataTable<MarketCostImpactRow>(
                  columns: columns,
                  rows: rows,
                  rowId: (row) => row.variantId,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

const _marketImpactSecondaryColumnCount = 3;
