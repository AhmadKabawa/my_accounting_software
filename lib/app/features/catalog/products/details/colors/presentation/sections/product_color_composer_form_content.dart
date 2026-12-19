import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/cubit/product_colors_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/localization/colors_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/sections/product_color_composer_parts.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/sections/product_color_editor_drafts.dart';

class ProductColorComposerFormContent extends StatelessWidget {
  const ProductColorComposerFormContent({
    super.key,
    required this.editing,
    required this.isNew,
    required this.dirty,
    required this.busy,
    required this.canManage,
    required this.errorKey,
    required this.nameController,
    required this.parts,
    required this.cubit,
    required this.onSave,
    required this.onMarkDirty,
    required this.onMutate,
    required this.onSuggestName,
    required this.onError,
    required this.onAddPart,
    required this.lockRemoval,
  });

  final bool editing;
  final bool isNew;
  final bool dirty;
  final bool busy;
  final bool canManage;
  final AppKey? errorKey;
  final TextEditingController nameController;
  final List<ProductColorPartDraft> parts;
  final ProductColorsCubit cubit;
  final Future<void> Function() onSave;
  final VoidCallback onMarkDirty;
  final ValueChanged<VoidCallback> onMutate;
  final VoidCallback onSuggestName;
  final ValueChanged<AppKey> onError;
  final VoidCallback onAddPart;
  final bool lockRemoval;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final references = cubit.state.references;
    final composite = parts.length > 1 || parts.first.components.length > 1;
    return AppFormDialog(
      titleKey: editing
          ? ProductColorsKeys.editColorTitle
          : ProductColorsKeys.addColorTitle,
      subtitleKey: isNew
          ? ProductColorsKeys.addColorDescription
          : ProductColorsKeys.composition,
      isEditing: editing,
      dirty: dirty,
      busy: busy,
      errorKey: errorKey,
      saveEnabled: canManage && !busy,
      saveLabelKey: ProductColorsKeys.save,
      cancelLabelKey: ProductColorsKeys.cancel,
      onSave: onSave,
      child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(ui.spacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                controller: nameController,
                labelKey: ProductColorsKeys.nameLabel,
                enabled: canManage && !busy,
                onChanged: (_) => onMarkDirty(),
              ),
              SizedBox(height: ui.spacing.md),
              if (composite) ...[
                ProductColorPreviewBar(parts: parts),
                SizedBox(height: ui.spacing.md),
              ],
              if (lockRemoval) ...[
                AppText(
                  ProductColorsKeys.usedByVariant,
                  type: AppTextType.bodySmall,
                ),
                SizedBox(height: ui.spacing.sm),
              ],
              for (var p = 0; p < parts.length; p++) ...[
                ProductColorPartCard(
                  parts: parts,
                  index: p,
                  references: references,
                  cubit: cubit,
                  canManage: canManage,
                  busy: busy,
                  lockRemoval: lockRemoval,
                  onMutate: onMutate,
                  onSuggestName: onSuggestName,
                  onError: onError,
                ),
                SizedBox(height: ui.spacing.md),
              ],
              if (canManage)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: AppButton(
                    ProductColorsKeys.addPart,
                    variant: AppButtonVariant.secondary,
                    onPressed: busy ? null : onAddPart,
                  ),
                ),
              SizedBox(height: ui.spacing.sm),
              AppText(
                composite
                    ? ProductColorsKeys.compositeColorHint
                    : ProductColorsKeys.simpleColorHint,
                type: AppTextType.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
