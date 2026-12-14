import 'package:flutter/material.dart';
import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_collapsible/app_collapsible.dart';
import 'package:accounting_software/app/core/presentation/state_management/list_selection_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_bulk_action_bar/bulk_action_bar.dart';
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
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/widgets/product_quantity_matrix_view.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';

/// Read-only inventory quantity tab. It deliberately has no mutation surface.
class ProductQuantitySalesUnitsTab extends StatelessWidget {
  const ProductQuantitySalesUnitsTab({
    super.key,
    required this.controller,
    required this.state,
    required this.canViewInventory,
    required this.onRetry,
    this.colorNamesByKey = const {},
    this.sizeNamesById = const {},
    this.pendingNewVariantCount = 0,
  });

  final SalesUnitsViewController controller;
  final ProductPricingState state;
  final bool canViewInventory;
  final VoidCallback onRetry;
  final Map<String, String> colorNamesByKey;
  final Map<int, String> sizeNamesById;
  final int pendingNewVariantCount;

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
      final selectedKeys = controller.state.selectedRowKeys;
      final selectedIds = selectedKeys
          .where((key) => key.startsWith('id:'))
          .map((key) => int.tryParse(key.substring(3)))
          .whereType<int>()
          .toSet();
      final selectionMode = controller.state.selectionMode;
      final search = query.search.trim().toLowerCase();
      final List<ProductVariantPricing> rows = state.variants.where((row) {
        final searchable =
            '${row.colorName ?? ''} ${row.sizeName ?? ''} ${row.sku}'.toLowerCase();
        if (!searchable.contains(search)) return false;
        if (query.colorKey != null &&
            row.colorName != colorNamesByKey[query.colorKey]) {
          return false;
        }
        if (query.sizeId != null &&
            row.sizeName != sizeNamesById[query.sizeId]) {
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
      if (query.sorts.any((sort) => sort.key == SalesUnitsSortKeys.lowestFirst)) {
        rows.sort(
          (a, b) => _compareQuantity(a.quantityOnHand, b.quantityOnHand),
        );
      }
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
          if (selectionMode && selectedIds.isNotEmpty) ...[
            BulkActionBar(
              selectedCount: selectedIds.length,
              hiddenSelectedCount: selectedKeys.difference(
                rows.map((row) => 'id:${row.variantId}').toSet(),
              ).length,
              onClear: () => controller.setSelectedRowKeys(const {}),
              pageSelectionState: rows.isNotEmpty && rows.every(
                (row) => selectedIds.contains(row.variantId),
              )
                  ? PageSelectionState.all
                  : rows.any((row) => selectedIds.contains(row.variantId))
                      ? PageSelectionState.partial
                      : PageSelectionState.none,
              onSelectPage: (select) {
                final next = Set<String>.from(selectedKeys);
                final visible = rows.map((row) => 'id:${row.variantId}').toSet();
                select ? next.addAll(visible) : next.removeAll(visible);
                controller.setSelectedRowKeys(next);
              },
              actions: const [],
            ),
            SizedBox(height: context.ui.spacing.md),
          ],
          if (state.failure != null) ...[
            InlineBanner(
              messageKey: state.failure!.messageKey,
              variant: InlineBannerVariant.error,
            ),
            SizedBox(height: context.ui.spacing.sm),
          ],
          const AppText(SalesUnitsKeys.readOnlyTabNotice),
          if (pendingNewVariantCount > 0) ...[
            SizedBox(height: context.ui.spacing.xs),
            InlineBanner(
              messageKey: SalesUnitsKeys.pendingNewVariantsBanner,
              messageArgs: {
                'count': pendingNewVariantCount.toString(),
              },
              variant: InlineBannerVariant.info,
            ),
          ],
          SizedBox(height: context.ui.spacing.sm),
          if (rows.isNotEmpty) ...[
            AppCollapsible(
              header: const AppText(
                SalesUnitsKeys.viewMatrix,
                type: AppTextType.titleSmall,
              ),
              initiallyExpanded: true,
              child: ProductQuantityMatrixView(
                rows: rows,
                unavailableLabel: ProductPricingKeys.notAvailable.tr(
                  context: context,
                ),
              ),
            ),
            SizedBox(height: context.ui.spacing.md),
          ],
          AppDataView<ProductVariantPricing>(
            mode: controller.state.viewMode ?? AppViewMode.table,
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
            selectedIds: selectedIds.map<Object>((id) => id).toSet(),
            onSelectionChanged: selectionMode
                ? (ids) {
                    final next = Set<String>.from(
                      selectedKeys.where((key) => !key.startsWith('id:')),
                    );
                    next.addAll(ids.cast<int>().map((id) => 'id:$id'));
                    controller.setSelectedRowKeys(next);
                  }
                : null,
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
