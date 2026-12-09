import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_snapshot_store.dart';
import '../../domain/variants_repository.dart';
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

class _VariantsContent extends StatelessWidget {
  const _VariantsContent({required this.cubit, required this.canManage});
  final VariantsSectionCubit cubit;
  final bool canManage;

  @override
  Widget build(BuildContext context) => BlocBuilder<VariantsSectionCubit, VariantsSectionState>(
    bloc: cubit,
    builder: (context, state) {
      if (state.status == VariantsLoadStatus.initial || state.status == VariantsLoadStatus.loading) {
        return const Center(child: AppLoadingIndicator());
      }
      if (state.status == VariantsLoadStatus.error) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InlineBanner(messageKey: state.failure?.messageKey ?? ProductVariantsKeys.loadFailed, variant: InlineBannerVariant.error),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: AppButton(ProductVariantsKeys.retry, onPressed: cubit.load, variant: AppButtonVariant.secondary),
            ),
          ],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText(ProductVariantsKeys.variantsDescription, type: AppTextType.bodyMedium),
          if (canManage) VariantCreatePanel(state: state, cubit: cubit, enabled: canManage),
          if (state.rows.isEmpty)
            const AppEmptyState(
              icon: AppIcons.products,
              titleKey: ProductVariantsKeys.noVariants,
              descriptionKey: ProductVariantsKeys.variantsDescription,
              compact: true,
            ),
          for (final row in state.rows)
            VariantRowCard(key: ValueKey(row.key), row: row, state: state, cubit: cubit, readOnly: !canManage),
        ],
      );
    },
  );
}
