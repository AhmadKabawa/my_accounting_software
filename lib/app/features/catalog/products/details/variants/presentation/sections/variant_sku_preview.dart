import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_data_view.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_snapshot_store.dart';
import '../../domain/variants_repository.dart';
import '../cubit/variant_draft.dart';
import '../cubit/variants_section_cubit.dart';
import '../cubit/variants_section_state.dart';
import '../localization/variants_keys.dart';
import 'variant_matrix_panel.dart';
import 'variant_row_card.dart';
import 'variant_sku_status_label.dart';
class VariantsBlock extends StatelessWidget {
  const VariantsBlock({super.key, required this.scope});
  final ProductDetailsScope scope;

  @override
  Widget build(BuildContext context) {
    final productId = scope.productId;
    if (productId == null) return const AppText(ProductVariantsKeys.unavailable);
    final section = scope.ensure(ProductSectionKey.variants, () {
      final cubit = VariantsSectionCubit(
        productId: productId,
        repository: sl<VariantsRepository>(),
        scope: scope,
        previewSnapshots: context.read<ProductPreviewSnapshotStore>(),
      );
      unawaited(cubit.load());
      return cubit;
    }) as VariantsSectionCubit;

    return BlocProvider.value(
      value: section,
      child: _VariantsContent(cubit: section, canManage: scope.canManage && !scope.readOnly),
    );
  }
}

class _VariantsContent extends StatefulWidget {
  const _VariantsContent({required this.cubit, required this.canManage});
  final VariantsSectionCubit cubit;
  final bool canManage;

  @override
  State<_VariantsContent> createState() => _VariantsContentState();
}

class _VariantsContentState extends State<_VariantsContent> {
  AppViewMode _viewMode = AppViewMode.grid;

  @override
  Widget build(BuildContext context) => BlocBuilder<VariantsSectionCubit, VariantsSectionState>(
    bloc: widget.cubit,
    builder: (context, state) {
      if (state.status == VariantsLoadStatus.initial || state.status == VariantsLoadStatus.loading) return const Center(child: AppLoadingIndicator());
      if (state.status == VariantsLoadStatus.error) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InlineBanner(messageKey: state.failure?.messageKey ?? ProductVariantsKeys.loadFailed, variant: InlineBannerVariant.error),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: AppButton(ProductVariantsKeys.retry, onPressed: widget.cubit.load, variant: AppButtonVariant.secondary),
            ),
          ],
        );
      }

      final rows = state.rows;
      final canManage = widget.canManage;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText(ProductVariantsKeys.variantsDescription, type: AppTextType.bodyMedium),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: ViewModeSwitcher(
              modes: const [AppViewMode.grid, AppViewMode.table],
              selected: _viewMode,
              labelBuilder: (mode) => mode == AppViewMode.grid
                  ? ProductVariantsKeys.matrixView
                  : ProductVariantsKeys.listView,
              iconBuilder: (mode) => mode == AppViewMode.grid
                  ? AppIcons.gridView
                  : AppIcons.tableView,
              onChanged: (mode) => setState(() => _viewMode = mode),
            ),
          ),
          if (_viewMode == AppViewMode.grid)
            VariantMatrixPanel(
              productId: widget.cubit.productId,
              colors: state.colors,
              sizes: state.sizes,
              rows: rows,
              modelCode: state.modelCode,
              units: state.units,
              selectedUnitId: state.selectedUnitId,
              enabled: canManage,
              onUnitChanged: widget.cubit.selectUnitForNew,
              onSelectionChanged: widget.cubit.syncMatrixSelection,
            ),
          if (_viewMode == AppViewMode.table)
            AppDataView<VariantDraft>(
              mode: AppViewMode.table,
            rows: rows,
            rowId: (row) => row.key,
            columns: [
              DataTableColumn<VariantDraft>(
                labelKey: ProductVariantsKeys.variantName,
                priority: DataTableColumnPriority.primary,
                cellBuilder: (context, row) => row.variantName.trim().isEmpty
                    ? AppText(ProductVariantsKeys.notSelected, type: AppTextType.bodyMedium)
                    : AppText.raw(row.variantName, type: AppTextType.bodyMedium),
              ),
              DataTableColumn<VariantDraft>(
                labelKey: ProductVariantsKeys.manualSku,
                priority: DataTableColumnPriority.secondary,
                cellBuilder: (context, row) => Directionality(textDirection: TextDirection.ltr, child: AppText.raw(row.sku, type: AppTextType.bodyMedium)),
              ),
              DataTableColumn<VariantDraft>(
                labelKey: ProductVariantsKeys.chooseColor,
                priority: DataTableColumnPriority.secondary,
                cellBuilder: (context, row) => _colorName(state, row) == null ? AppText(ProductVariantsKeys.notSelected, type: AppTextType.bodySmall) : AppText.raw(_colorName(state, row)!, type: AppTextType.bodySmall),
              ),
              DataTableColumn<VariantDraft>(
                labelKey: ProductVariantsKeys.chooseSize,
                priority: DataTableColumnPriority.secondary,
                cellBuilder: (context, row) => _sizeName(state, row) == null ? AppText(ProductVariantsKeys.notSelected, type: AppTextType.bodySmall) : AppText.raw(_sizeName(state, row)!, type: AppTextType.bodySmall),
              ),
              DataTableColumn<VariantDraft>(
                labelKey: ProductVariantsKeys.chooseUnit,
                priority: DataTableColumnPriority.secondary,
                cellBuilder: (context, row) => _unitLabel(state, row) == null ? AppText(ProductVariantsKeys.notSelected, type: AppTextType.bodySmall) : AppText.raw(_unitLabel(state, row)!, type: AppTextType.bodySmall),
              ),
              DataTableColumn<VariantDraft>(
                labelKey: ProductVariantsKeys.skuStatus,
                priority: DataTableColumnPriority.secondary,
                cellBuilder: (context, row) => AppText(variantSkuStatusLabel(row), type: AppTextType.bodySmall),
              ),
              DataTableColumn<VariantDraft>(
                labelKey: ProductVariantsKeys.defaultVariant,
                priority: DataTableColumnPriority.secondary,
                cellBuilder: (context, row) => AppText(row.isDefault ? ProductVariantsKeys.defaultVariant : ProductVariantsKeys.notSelected, type: AppTextType.bodySmall),
              ),
              DataTableColumn<VariantDraft>(
                labelKey: ProductVariantsKeys.activeVariant,
                priority: DataTableColumnPriority.secondary,
                cellBuilder: (context, row) => AppText(row.isActive ? ProductVariantsKeys.activeVariant : ProductVariantsKeys.inactiveVariant, type: AppTextType.bodySmall),
              ),
            ],
            cardBuilder: (context, row) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (row.variantName.trim().isEmpty)
                  AppText(
                    ProductVariantsKeys.notSelected,
                    type: AppTextType.titleSmall,
                  )
                else
                  AppText.raw(
                    row.variantName,
                    type: AppTextType.titleSmall,
                  ),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: AppText.raw(row.sku, type: AppTextType.bodyMedium),
                ),
                AppText.raw(
                  '${_colorName(state, row) ?? ''} · ${_sizeName(state, row) ?? ''} · ${_unitLabel(state, row) ?? ''}',
                  type: AppTextType.bodySmall,
                ),
                AppText(
                  row.isActive
                      ? ProductVariantsKeys.activeVariant
                      : ProductVariantsKeys.inactiveVariant,
                  type: AppTextType.bodySmall,
                ),
                AppText(
                  row.isDefault
                      ? ProductVariantsKeys.defaultVariant
                      : ProductVariantsKeys.notSelected,
                  type: AppTextType.bodySmall,
                ),
              ],
            ),
            onRowActivated: (row) => unawaited(
              _openRowEditor(context, row.key, canManage),
            ),
            emptyState: const AppEmptyState(
              icon: AppIcons.products,
              titleKey: ProductVariantsKeys.noVariants,
              descriptionKey: ProductVariantsKeys.variantsDescription,
              compact: true,
            ),
          ),
        ],
      );
    },
  );

  Future<void> _openRowEditor(
    BuildContext context,
    String rowKey,
    bool canManage,
  ) async {
    await showAppFormDialog<bool>(
      context,
      (dialogContext) => AppFormDialog(
        titleKey: ProductVariantsKeys.editVariant,
        saveLabelKey: ProductVariantsKeys.doneEditing,
        cancelLabelKey: ProductVariantsKeys.closeEditor,
        isEditing: false,
        dirty: false,
        onSave: () async => Navigator.of(dialogContext).pop(true),
        child: BlocBuilder<VariantsSectionCubit, VariantsSectionState>(
          bloc: widget.cubit,
          builder: (context, latestState) {
            final matches = latestState.rows.where(
              (row) => row.key == rowKey,
            );
            if (matches.isEmpty) {
              return const AppText(ProductVariantsKeys.variantNotFound);
            }
            final row = matches.first;
            return VariantRowCard(
              key: ValueKey('edit-' + row.key),
              row: row,
              state: latestState,
              cubit: widget.cubit,
              readOnly: !canManage,
            );
          },
        ),
      ),
    );
  }

  String? _colorName(VariantsSectionState state, VariantDraft row) {
    for (final color in state.colors) {
      if (row.productColorId != null && color.id == row.productColorId) return color.name;
      if (row.productColorTempId != null && color.tempId == row.productColorTempId) return color.name;
    }
    return null;
  }

  String? _unitLabel(VariantsSectionState state, VariantDraft row) {
    for (final unit in state.units) {
      if (row.unitId != null && unit.id == row.unitId) return unit.name;
    }
    return null;
  }

  String? _sizeName(VariantsSectionState state, VariantDraft row) {
    for (final size in state.sizes) {
      if (size.id == row.sizeId) return size.name;
    }
    return null;
  }
}
