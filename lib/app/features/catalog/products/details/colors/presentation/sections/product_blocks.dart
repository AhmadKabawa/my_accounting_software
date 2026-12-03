import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/screen_engine.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/app_enums.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_color_swatch/app_color_swatch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/cubit/product_colors_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/cubit/product_colors_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/localization/colors_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/sections/product_color_editor_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/entities/product_color.dart';

ProductColorsCubit _colorsCubit(BuildContext context, ProductDetailsScope scope) {
  final productId = scope.productId;
  if (productId == null) {
    throw StateError('Product colors require a persisted product ID');
  }
  return scope.ensure(
    ProductSectionKey.colors,
    () {
      final cubit = sl<ProductColorsCubit>(
        param1: productId,
        param2: context.read<ProductPreviewHub>(),
      );
      unawaited(cubit.load());
      return cubit;
    },
  ) as ProductColorsCubit;
}

class ColorPaletteBlock extends StatelessWidget {
  const ColorPaletteBlock({super.key, required this.scope});
  final ProductDetailsScope scope;

  @override
  Widget build(BuildContext context) {
    final cubit = _colorsCubit(context, scope);
    return BlocProvider.value(
      value: cubit,
      child: _ColorPaletteContent(canManage: scope.canManage && !scope.readOnly),
    );
  }
}

class _ColorPaletteContent extends StatelessWidget {
  const _ColorPaletteContent({required this.canManage});
  final bool canManage;

  @override
  Widget build(BuildContext context) => BlocBuilder<ProductColorsCubit, ProductColorsState>(
    builder: (context, state) {
      if (state.status == ProductColorsLoadStatus.loading ||
          state.status == ProductColorsLoadStatus.initial) {
        return const Center(child: CircularProgressIndicator());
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
          final columns = ScreenEngine.screenTypeForWidth(constraints.maxWidth) == ScreenType.mobile ? 1 : 2;
          final itemWidth = (constraints.maxWidth -
                  (columns - 1) * context.ui.spacing.md) /
              columns;
          return Wrap(
            spacing: context.ui.spacing.md,
            runSpacing: context.ui.spacing.md,
            children: [
              for (final color in state.colors)
                SizedBox(
                  width: itemWidth,
                  child: _ProductColorCard(
                    color: color,
                    used: context.read<ProductColorsCubit>().isUsed(color),
                    readOnly: !canManage,
                    onEdit: () => showAppFormDialog<bool>(
                      context,
                      (_) => ProductColorEditorDialog(
                        cubit: context.read<ProductColorsCubit>(),
                        canManage: canManage,
                        initial: color,
                      ),
                    ),
                    onRemove: () => context.read<ProductColorsCubit>().remove(color),
                  ),
                ),
            ],
          );
        },
      );
    },
  );
}

class _ProductColorCard extends StatelessWidget {
  const _ProductColorCard({
    required this.color,
    required this.used,
    required this.readOnly,
    required this.onEdit,
    required this.onRemove,
  });

  final ProductColor color;
  final bool used;
  final bool readOnly;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final components = [for (final part in color.parts) ...part.components];
    final hasAnyHex = components.any((component) => component.hex != null);
    final details = color.parts.map((part) {
      final summary = part.components
          .map((component) => '${component.colorName} ${component.percentage}%')
          .join(' + ');
      return part.partName == null ? summary : '${part.partName}: $summary';
    }).join(' • ');
    return Card(
      child: Padding(
        padding: EdgeInsets.all(context.ui.spacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (hasAnyHex) ...[
                  if (components.length == 1)
                    AppColorSwatch(hex: components.single.hex)
                  else
                    AppColorSwatch.split(
                      hexes: [for (final component in components) component.hex],
                    ),
                  SizedBox(width: context.ui.spacing.sm),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText.raw(color.name, type: AppTextType.titleSmall),
                      AppText(
                        color.isComposite
                            ? ProductColorsKeys.composite
                            : ProductColorsKeys.simple,
                        type: AppTextType.labelSmall,
                      ),
                    ],
                  ),
                ),
                if (!readOnly)
                  AppButton(
                    ProductColorsKeys.edit,
                    size: AppButtonSize.small,
                    variant: AppButtonVariant.secondary,
                    onPressed: onEdit,
                  ),
                if (!readOnly)
                  AppButton(
                    ProductColorsKeys.remove,
                    size: AppButtonSize.small,
                    variant: AppButtonVariant.danger,
                    onPressed: used
                      ? null
                      : () async {
                          final confirmed = await showConfirmDialog(
                            context,
                            titleKey: ProductColorsKeys.removeConfirmTitle,
                            messageKey: ProductColorsKeys.removeConfirmMessage,
                            severity: ConfirmDialogSeverity.warning,
                            confirmLabelKey: ProductColorsKeys.remove,
                          );
                          if (confirmed) onRemove();
                        },
                  ),
              ],
            ),
            SizedBox(height: context.ui.spacing.sm),
            AppText.raw(details, type: AppTextType.bodySmall),
            if (used) ...[
              SizedBox(height: context.ui.spacing.xs),
              AppText(
                ProductColorsKeys.usedByVariant,
                type: AppTextType.labelSmall,
                color: context.ui.theme.semanticColors.warning,
              ),
            ],
            for (final component in components)
              if (!component.isActive)
                AppText(
                  ProductColorsKeys.inactive,
                  type: AppTextType.labelSmall,
                  color: context.ui.theme.semanticColors.warning,
                ),
          ],
        ),
      ),
    );
  }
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
        final enabled = state.status != ProductColorsLoadStatus.loading &&
            state.status != ProductColorsLoadStatus.initial &&
            state.status != ProductColorsLoadStatus.error;
        return Wrap(
          spacing: context.ui.spacing.sm,
          runSpacing: context.ui.spacing.sm,
          children: [
            AppButton(
              ProductColorsKeys.addSimpleColor,
              icon: AppIcons.add,
              onPressed: enabled
                  ? () => showAppFormDialog<bool>(
                      context,
                      (_) => ProductColorEditorDialog(
                        cubit: context.read<ProductColorsCubit>(),
                        canManage: canManage,
                      ),
                    )
                  : null,
            ),
            AppButton(
              ProductColorsKeys.addCompositeColor,
              variant: AppButtonVariant.secondary,
              icon: AppIcons.add,
              onPressed: enabled
                  ? () => showAppFormDialog<bool>(
                      context,
                      (_) => ProductColorEditorDialog(
                        cubit: context.read<ProductColorsCubit>(),
                        canManage: canManage,
                        composite: true,
                      ),
                    )
                  : null,
            ),
          ],
        );
      },
    );
  }
}
