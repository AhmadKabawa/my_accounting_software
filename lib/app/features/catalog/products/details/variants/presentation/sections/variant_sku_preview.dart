import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_data_view.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/screen_engine.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_snapshot_store.dart';
import '../../domain/variants_repository.dart';
import '../cubit/variant_draft.dart';
import '../cubit/variants_section_cubit.dart';
import '../cubit/variants_section_state.dart';
import '../localization/variants_keys.dart';
import 'variant_create_panel.dart';
import 'variant_row_card.dart';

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
  String? _editingRowKey;

  @override
  Widget build(BuildContext context) => BlocBuilder<VariantsSectionCubit, VariantsSectionState>(
    bloc: widget.cubit,
    builder: (context, state) {
      if (state.status == VariantsLoadStatus.initial || state.status == VariantsLoadStatus.loading) {
        return const Center(child: AppLoadingIndicator());
      }
      if (state.status == VariantsLoadStatus.error) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InlineBanner(
              messageKey: state.failure?.messageKey ?? ProductVariantsKeys.loadFailed,
              variant: InlineBannerVariant.error,
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: AppButton(ProductVariantsKeys.retry, onPressed: widget.cubit.load, variant: AppButtonVariant.secondary),
            ),
          ],
        );
      }

      final rows = state.rows;
      final canManage = widget.canManage;
      final isMobile = ScreenEngine.isMobile(context);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText(ProductVariantsKeys.variantsDescription, type: AppTextType.bodyMedium),
          if (canManage)
            VariantCreatePanel(state: state, cubit: widget.cubit, enabled: canManage),
          AppDataView<VariantDraft>(
            rows: rows,
            rowId: (row) => row.key,
            columns: [
              DataTableColumn<VariantDraft>(
                labelKey: ProductVariantsKeys.variantName,
                priority: DataTableColumnPriority.primary,
                cellBuilder: (context, row) => row.variantName.trim().isEmpty
                    ? Directionality(textDirection: TextDirection.ltr, child: AppText.raw(row.sku, type: AppTextType.bodyMedium))
                    : AppText.raw(row.variantName, type: AppTextType.bodyMedium),
              ),
              DataTableColumn<VariantDraft>(
                labelKey: ProductVariantsKeys.manualSku,
                priority: DataTableColumnPriority.secondary,
                cellBuilder: (context, row) => Directionality(
                  textDirection: TextDirection.ltr,
                  child: AppText.raw(row.sku, type: AppTextType.bodyMedium),
                ),
              ),
              DataTableColumn<VariantDraft>(
                labelKey: ProductVariantsKeys.chooseColor,
                priority: DataTableColumnPriority.secondary,
                cellBuilder: (context, row) => _colorName(state, row) == null
                    ? AppText(ProductVariantsKeys.notSelected, type: AppTextType.bodySmall)
                    : AppText.raw(_colorName(state, row)!, type: AppTextType.bodySmall),
              ),
              DataTableColumn<VariantDraft>(
                labelKey: ProductVariantsKeys.chooseSize,
                priority: DataTableColumnPriority.secondary,
                cellBuilder: (context, row) => _sizeName(state, row) == null
                    ? AppText(ProductVariantsKeys.notSelected, type: AppTextType.bodySmall)
                    : AppText.raw(_sizeName(state, row)!, type: AppTextType.bodySmall),
              ),
              DataTableColumn<VariantDraft>(
                labelKey: ProductVariantsKeys.manualOverride,
                priority: DataTableColumnPriority.secondary,
                cellBuilder: (context, row) => AppText(
                  row.isSkuManual ? ProductVariantsKeys.manualOverride : ProductVariantsKeys.generatedSku,
                  type: AppTextType.bodySmall,
                ),
              ),
              DataTableColumn<VariantDraft>(
                labelKey: ProductVariantsKeys.defaultVariant,
                priority: DataTableColumnPriority.secondary,
                cellBuilder: (context, row) => AppText(
                  row.isDefault ? ProductVariantsKeys.defaultVariant : ProductVariantsKeys.notSelected,
                  type: AppTextType.bodySmall,
                ),
              ),
              DataTableColumn<VariantDraft>(
                labelKey: ProductVariantsKeys.activeVariant,
                priority: DataTableColumnPriority.secondary,
                cellBuilder: (context, row) => AppText(
                  row.isActive ? ProductVariantsKeys.activeVariant : ProductVariantsKeys.inactiveVariant,
                  type: AppTextType.bodySmall,
                ),
              ),
            ],
            cardBuilder: (context, row) => VariantRowCard(
              key: ValueKey(row.key),
              row: row,
              state: state,
              cubit: widget.cubit,
              readOnly: !canManage,
            ),
            rowActionsBuilder: isMobile
                ? null
                : (context, row) => AppRowActions(
                    primary: [
                      AppRowAction(
                        icon: AppIcons.edit,
                        labelKey: ProductVariantsKeys.editVariant,
                        onPressed: !canManage || row.isProtected
                            ? null
                            : () => setState(() => _editingRowKey = row.key),
                        disabledReasonKey: row.isProtected
                            ? ProductVariantsKeys.protectedVariant
                            : null,
                      ),
                    ],
                  ),
            emptyState: const AppEmptyState(
              icon: AppIcons.products,
              titleKey: ProductVariantsKeys.noVariants,
              descriptionKey: ProductVariantsKeys.variantsDescription,
              compact: true,
            ),
          ),
          if (!isMobile && _editingRowKey != null)
            for (final row in rows)
              if (row.key == _editingRowKey)
                VariantRowCard(
                  key: ValueKey('edit-' + row.key),
                  row: row,
                  state: state,
                  cubit: widget.cubit,
                  readOnly: !canManage,
                ),
        ],
      );
    },
  );

  String? _colorName(VariantsSectionState state, VariantDraft row) {
    for (final color in state.colors) {
      if (row.productColorId != null && color.id == row.productColorId) return color.name;
      if (row.productColorTempId != null && color.tempId == row.productColorTempId) return color.name;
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
