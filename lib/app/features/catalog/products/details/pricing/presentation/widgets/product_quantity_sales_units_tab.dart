import 'package:flutter/material.dart';
import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_data_view.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/widgets/product_quantity_sales_units_matrix.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';

/// Read-only inventory quantity tab. It deliberately has no mutation surface.
class ProductQuantitySalesUnitsTab extends StatelessWidget {
  const ProductQuantitySalesUnitsTab({
    super.key,
    required this.controller,
    required this.state,
    required this.canViewInventory,
    required this.onRetry,
    this.barcodeManager,
    this.variantNameFor,
    this.sizeSortOrderFor,
  });

  final SalesUnitsViewController controller;
  final ProductPricingState state;
  final bool canViewInventory;
  final VoidCallback onRetry;
  final ProductDetailsBarcodeManager? barcodeManager;
  final String? Function(int variantId)? variantNameFor;
  final int? Function(int variantId)? sizeSortOrderFor;

  int _compareSizeOrder(
    ProductVariantPricing a,
    ProductVariantPricing b,
  ) {
    final aOrder = sizeSortOrderFor?.call(a.variantId);
    final bOrder = sizeSortOrderFor?.call(b.variantId);
    if (aOrder != null && bOrder != null) {
      final order = aOrder.compareTo(bOrder);
      if (order != 0) return order;
    }
    return (a.sizeName ?? '').toLowerCase().compareTo(
      (b.sizeName ?? '').toLowerCase(),
    );
  }

  int _compareQuantity(String? a, String? b) {
    final left = Decimal.tryParse(a ?? '');
    final right = Decimal.tryParse(b ?? '');
    if (left == null && right == null) return 0;
    if (left == null) return 1;
    if (right == null) return -1;
    return left.compareTo(right);
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) {
      if (!canViewInventory) {
        return const InlineBanner(
          messageKey: SalesUnitsKeys.quantityPermissionDenied,
          variant: InlineBannerVariant.warning,
        );
      }
      final query = controller.state.query;
      final search = query.search.trim().toLowerCase();
      final List<ProductVariantPricing> rows = state.variants.where((row) {
        final rowBarcodes = barcodeManager?.activeBarcodes
                .where((barcode) =>
                    barcode.variantId == row.variantId && barcode.isActive)
                .map((barcode) => barcode.barcode)
                .join(' ') ??
            '';
        final searchable =
            '${row.colorName ?? ''} ${row.sizeName ?? ''} ${row.sku} ${variantNameFor?.call(row.variantId) ?? ''} $rowBarcodes'
                .toLowerCase();
        if (!searchable.contains(search)) return false;
        if (query.colorName != null &&
            (row.colorName ?? '').toLowerCase() !=
                query.colorName!.toLowerCase()) {
          return false;
        }
        if (query.sizeName != null &&
            (row.sizeName ?? '').toLowerCase() !=
                query.sizeName!.toLowerCase()) {
          return false;
        }
        if (query.status == SalesUnitsStatusFilter.active && !row.isActive) {
          return false;
        }
        if (query.status == SalesUnitsStatusFilter.inactive && row.isActive) {
          return false;
        }
        final quantity = Decimal.tryParse(row.quantityOnHand ?? '');
        if (query.quantity == SalesUnitsQuantityFilter.outOfStock &&
            (quantity == null || quantity > Decimal.zero)) {
          return false;
        }
        if (query.quantity == SalesUnitsQuantityFilter.inStock &&
            (quantity == null || quantity <= Decimal.zero)) {
          return false;
        }
        return true;
      }).toList();
      rows.sort((a, b) {
        for (final sort in query.sorts) {
          final comparison = switch (sort.key) {
            SalesUnitsSortKeys.color =>
              (a.colorName ?? '').toLowerCase().compareTo(
                (b.colorName ?? '').toLowerCase(),
              ),
            SalesUnitsSortKeys.size => _compareSizeOrder(a, b),
            SalesUnitsSortKeys.sku =>
              a.sku.toLowerCase().compareTo(b.sku.toLowerCase()),
            SalesUnitsSortKeys.status =>
              (a.isActive ? 0 : 1).compareTo(b.isActive ? 0 : 1),
            SalesUnitsSortKeys.lowestFirst =>
              _compareQuantity(a.quantityOnHand, b.quantityOnHand),
            _ => 0,
          };
          if (comparison != 0) {
            return sort.ascending ? comparison : -comparison;
          }
        }
        return 0;
      });
      if (state.loading && state.variants.isEmpty) {
        return const AppSkeleton.tableRow(columns: 2);
      }
      if (state.failure != null && state.variants.isEmpty) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InlineBanner(
              messageKey: state.failure!.messageKey,
              variant: InlineBannerVariant.error,
            ),
            SizedBox(height: context.ui.spacing.sm),
            AppButton(ProductPricingKeys.retry, onPressed: onRetry),
          ],
        );
      }
      final matrixAvailable = rows.isNotEmpty &&
          rows.every(
            (row) =>
                (row.colorName?.trim().isNotEmpty ?? false) &&
                (row.sizeName?.trim().isNotEmpty ?? false),
          );
      Widget buildQuantityCard(
        BuildContext context,
        ProductVariantPricing row,
      ) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText.raw(
            '${row.colorName ?? ''} · ${row.sizeName ?? ''}',
            type: AppTextType.titleSmall,
          ),
          SizedBox(height: context.ui.spacing.xs),
          AppText.raw(row.sku, type: AppTextType.bodySmall),
          SizedBox(height: context.ui.spacing.xs),
          AppText.raw(
            row.quantityOnHand ??
                ProductPricingKeys.notAvailable.tr(context: context),
          ),
        ],
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (state.failure != null) ...[
            InlineBanner(
              messageKey: state.failure!.messageKey,
              variant: InlineBannerVariant.error,
            ),
            SizedBox(height: context.ui.spacing.sm),
          ],
          const AppText(SalesUnitsKeys.readOnlyTabNotice),
          SizedBox(height: context.ui.spacing.sm),
          if (controller.state.viewMode == AppViewMode.grid && matrixAvailable)
            ProductQuantitySalesUnitsMatrix(rows: rows)
          else
            AppDataView<ProductVariantPricing>(
            mode: controller.state.viewMode == AppViewMode.grid
                ? AppViewMode.grid
                : controller.state.viewMode ?? AppViewMode.table,
            cardBuilder: buildQuantityCard,
            gridItemBuilder: buildQuantityCard,
            columns: [
              DataTableColumn<ProductVariantPricing>(
                labelKey: SalesUnitsKeys.tabVariants,
                priority: DataTableColumnPriority.primary,
                flex: 2,
                cellBuilder: (context, row) => AppText.raw(
                  '${row.colorName ?? ''} · ${row.sizeName ?? ''}\n${row.sku}',
                ),
              ),
              DataTableColumn<ProductVariantPricing>(
                labelKey: SalesUnitsKeys.availableQtyColumn,
                numeric: true,
                cellBuilder: (context, row) => AppText.raw(
                  row.quantityOnHand ??
                      ProductPricingKeys.notAvailable.tr(context: context),
                ),
              ),
            ],
            rows: rows,
            rowId: (row) => row.variantId,
            loading: state.loading,
            emptyState: const AppEmptyState(
              icon: AppIcons.info,
              titleKey: SalesUnitsKeys.tabQuantity,
              descriptionKey: SalesUnitsKeys.readOnlyTabNotice,
            ),
          ),
        ],
      );
    },
  );
}
