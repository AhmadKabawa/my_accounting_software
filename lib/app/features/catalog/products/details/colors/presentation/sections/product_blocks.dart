import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/screen_engine.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_snapshot_store.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/cubit/product_colors_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/cubit/product_colors_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/localization/colors_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/sections/product_color_composer_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/sections/product_color_card.dart';

void preloadProductColors(
  ProductDetailsScope scope,
  ProductPreviewSnapshotStore _snapshots,
) {
  final productId = scope.productId;
  final hub = scope.previewHub;
  if (productId == null || hub == null) return;
  // The hub publishes the loaded palette into the persistent preview snapshot.
  // Keep the store parameter in the shared preloader contract.
  final cubit =
      scope.ensure(
            ProductSectionKey.colors,
            () => sl<ProductColorsCubit>(
              param1: productId,
              param2: hub,
            ),
          )
          as ProductColorsCubit;
  if (cubit.state.status == ProductColorsLoadStatus.initial) {
    unawaited(cubit.load());
  }
}

ProductColorsCubit _colorsCubit(
  BuildContext context,
  ProductDetailsScope scope,
) {
  final productId = scope.productId;
  if (productId == null) {
    throw StateError('Product colors require a persisted product ID');
  }
  final cubit =
      scope.ensure(
            ProductSectionKey.colors,
            () => sl<ProductColorsCubit>(
              param1: productId,
              param2: context.read<ProductPreviewHub>(),
            ),
          )
          as ProductColorsCubit;
  if (cubit.state.status == ProductColorsLoadStatus.initial) {
    unawaited(cubit.load());
  }
  return cubit;
}

class ColorPaletteBlock extends StatelessWidget {
  const ColorPaletteBlock({super.key, required this.scope});
  final ProductDetailsScope scope;

  @override
  Widget build(BuildContext context) {
    final cubit = _colorsCubit(context, scope);
    return BlocProvider.value(
      value: cubit,
      child: _ColorPaletteContent(
        canManage: scope.canManage && !scope.readOnly,
      ),
    );
  }
}

class _ColorPaletteContent extends StatelessWidget {
  const _ColorPaletteContent({required this.canManage});
  final bool canManage;

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<ProductColorsCubit, ProductColorsState>(
    builder: (context, state) {
      if (state.status == ProductColorsLoadStatus.loading ||
          state.status == ProductColorsLoadStatus.initial) {
        return const Center(child: AppLoadingIndicator());
      }
      if (state.status == ProductColorsLoadStatus.error) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InlineBanner(
              messageKey: state.failure?.statusCode == 403
                  ? ProductColorsKeys.permissionDenied
                  : state.failure?.messageKey ?? ProductColorsKeys.loadError,
              variant: InlineBannerVariant.error,
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: AppButton(
                ProductColorsKeys.retry,
                variant: AppButtonVariant.secondary,
                onPressed: context.read<ProductColorsCubit>().load,
              ),
            ),
          ],
        );
      }
      if (state.colors.isEmpty) {
        return const AppEmptyState(
          icon: AppIcons.colors,
          titleKey: ProductColorsKeys.noColors,
          descriptionKey: ProductColorsKeys.paletteDescription,
          compact: true,
        );
      }
      return LayoutBuilder(
        builder: (context, constraints) {
          final columns =
              ScreenEngine.screenTypeForWidth(constraints.maxWidth) ==
                  ScreenType.mobile
              ? 1
              : 2;
          final itemWidth =
              (constraints.maxWidth - (columns - 1) * context.ui.spacing.md) /
              columns;
          return Wrap(
            spacing: context.ui.spacing.md,
            runSpacing: context.ui.spacing.md,
            children: [
              for (final color in state.colors)
                SizedBox(
                  width: itemWidth,
                  child: ProductColorCard(
                    color: color,
                    used: context.read<ProductColorsCubit>().isUsed(color),
                    readOnly: !canManage,
                    onEdit: () => showAppFormDialog<bool>(
                      context,
                      (_) => ProductColorComposerDialog(
                        cubit: context.read<ProductColorsCubit>(),
                        canManage: canManage,
                        initial: color,
                      ),
                    ),
                    onDuplicate: () => showAppFormDialog<bool>(
                      context,
                      (_) => ProductColorComposerDialog(
                        cubit: context.read<ProductColorsCubit>(),
                        canManage: canManage,
                        template: color,
                      ),
                    ),
                    onRemove: () =>
                        context.read<ProductColorsCubit>().remove(color),
                  ),
                ),
            ],
          );
        },
      );
    },
  );
}

class AddColorBlock extends StatelessWidget {
  const AddColorBlock({super.key, required this.scope});
  final ProductDetailsScope scope;

  @override
  Widget build(BuildContext context) {
    final cubit = _colorsCubit(context, scope);
    return BlocProvider.value(
      value: cubit,
      child: _AddColorActions(canManage: scope.canManage && !scope.readOnly),
    );
  }
}

class _AddColorActions extends StatelessWidget {
  const _AddColorActions({required this.canManage});
  final bool canManage;

  @override
  Widget build(BuildContext context) {
    if (!canManage) {
      return const AppText(
        ProductColorsKeys.paletteDescription,
        type: AppTextType.bodySmall,
      );
    }
    return BlocBuilder<ProductColorsCubit, ProductColorsState>(
      builder: (context, state) {
        final enabled =
            state.status != ProductColorsLoadStatus.loading &&
            state.status != ProductColorsLoadStatus.initial &&
            state.status != ProductColorsLoadStatus.error;
        return AppButton(
          ProductColorsKeys.addColor,
          icon: AppIcons.add,
          onPressed: enabled
              ? () => showAppFormDialog<bool>(
                  context,
                  (_) => ProductColorComposerDialog(
                    cubit: context.read<ProductColorsCubit>(),
                    canManage: canManage,
                  ),
                )
              : null,
        );
      },
    );
  }
}
