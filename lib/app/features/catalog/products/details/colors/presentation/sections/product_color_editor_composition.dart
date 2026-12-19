import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/repositories/product_color_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/cubit/product_colors_cubit.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/localization/colors_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/sections/product_color_editor_component_fields.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/sections/product_color_editor_drafts.dart';

class ProductColorEditorComposition extends StatelessWidget {
  const ProductColorEditorComposition({
    super.key,
    required this.parts,
    required this.references,
    required this.cubit,
    required this.canManage,
    required this.busy,
    required this.onMutate,
    required this.onSuggestName,
    required this.onError,
  });

  final List<ProductColorPartDraft> parts;
  final List<ProductColorReference> references;
  final ProductColorsCubit cubit;
  final bool canManage;
  final bool busy;
  final ValueChanged<VoidCallback> onMutate;
  final VoidCallback onSuggestName;
  final ValueChanged<AppKey> onError;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (var index = 0; index < parts.length; index++)
        _buildPart(context, index),
    ],
  );

  Widget _buildPart(BuildContext context, int partIndex) {
    final part = parts[partIndex];
    return Card(
      child: Padding(
        padding: EdgeInsets.all(context.ui.spacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (parts.length > 1 || part.nameController.text.isNotEmpty)
              AppTextField(
                controller: part.nameController,
                labelKey: ProductColorsKeys.partNameLabel,
                enabled: canManage && !busy,
                onChanged: (_) => onMutate(() {}),
              ),
            for (var index = 0; index < part.components.length; index++)
              _buildComponent(context, partIndex, index),
            Wrap(
              spacing: context.ui.spacing.sm,
              runSpacing: context.ui.spacing.xs,
              children: [
                AppButton(
                  ProductColorsKeys.addComponent,
                  variant: AppButtonVariant.secondary,
                  size: AppButtonSize.small,
                  onPressed: canManage && !busy
                      ? () => onMutate(
                          () =>
                              part.components.add(ProductColorComponentDraft()),
                        )
                      : null,
                ),
                if (parts.length > 1)
                  AppButton(
                    ProductColorsKeys.removePart,
                    variant: AppButtonVariant.secondary,
                    size: AppButtonSize.small,
                    onPressed: canManage && !busy
                        ? () => onMutate(() {
                            part.dispose();
                            parts.removeAt(partIndex);
                          })
                        : null,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildComponent(
    BuildContext context,
    int partIndex,
    int componentIndex,
  ) {
    final part = parts[partIndex];
    return ProductColorEditorComponentFields(
      parts: parts,
      part: part,
      draft: part.components[componentIndex],
      componentIndex: componentIndex,
      references: references,
      cubit: cubit,
      canManage: canManage,
      busy: busy,
      onMutate: onMutate,
      onSuggestName: onSuggestName,
      onError: onError,
    );
  }
}
