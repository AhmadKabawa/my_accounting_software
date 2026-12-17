import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_status_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_specs.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_single_picker_field.dart';
import '../cubit/variant_draft.dart';
import '../cubit/variants_section_cubit.dart';
import '../cubit/variants_section_state.dart';
import '../localization/variants_keys.dart';
import 'variant_sku_status_label.dart';
import 'variant_row_card_attributes.dart';
import 'product_color_rename_field.dart';

class VariantRowCardContent extends StatelessWidget {
  const VariantRowCardContent({
    super.key,
    required this.row,
    required this.state,
    required this.cubit,
    required this.readOnly,
    required this.nameController,
    required this.skuController,
    required this.unitsPicker,
    required this.unitName,
    required this.colorNameController,
    required this.colorRenameError,
    required this.onRenameColor,
    required this.confirmColorRename,
    required this.colorRenameCount,
    required this.onConfirmColorRename,
    required this.onCancelColorRename,
    required this.savedSkuUnlocked,
    required this.confirmSavedSkuChange,
    required this.onConfirmSavedSkuEdit,
    required this.onAllowSavedSkuEdit,
    required this.onCancelSavedSkuEdit,
  });

  final VariantDraft row;
  final VariantsSectionState state;
  final VariantsSectionCubit cubit;
  final bool readOnly;
  final TextEditingController nameController;
  final TextEditingController skuController;
  final LookupPickerCubit unitsPicker;
  final String? unitName;
  final TextEditingController colorNameController;
  final AppKey? colorRenameError;
  final VoidCallback onRenameColor;
  final bool confirmColorRename;
  final int colorRenameCount;
  final VoidCallback onConfirmColorRename;
  final VoidCallback onCancelColorRename;
  final bool savedSkuUnlocked;
  final bool confirmSavedSkuChange;
  final VoidCallback onConfirmSavedSkuEdit;
  final VoidCallback onAllowSavedSkuEdit;
  final VoidCallback onCancelSavedSkuEdit;

  Widget _sectionTitle(BuildContext context, AppKey label) => Padding(
    padding: EdgeInsets.only(bottom: context.ui.spacing.xs),
    child: AppText(label, type: AppTextType.labelMedium),
  );

  @override
  Widget build(BuildContext context) {
    final identityLocked = readOnly || row.isProtected;
    final nameEnabled = cubit.canEditVariantName(row.key);
    final unitEnabled = cubit.canFillVariantUnit(row.key);
    final skuEnabled = !readOnly && (!row.isProtected || savedSkuUnlocked);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: context.ui.spacing.sm,
            runSpacing: context.ui.spacing.xs,
            children: [
              Directionality(
                textDirection: TextDirection.ltr,
                child: AppText.raw(
                  row.variantName.trim().isEmpty ? row.sku : row.variantName,
                  type: AppTextType.titleSmall,
                ),
              ),
              Wrap(
                spacing: context.ui.spacing.xs,
                runSpacing: context.ui.spacing.xs,
                children: [
                  AppStatusBadge(
                    isActive: row.isActive,
                    activeLabel: ProductVariantsKeys.activeVariant,
                    inactiveLabel: ProductVariantsKeys.inactiveVariant,
                  ),
                  AppBadge(
                    label: row.isPersisted
                        ? ProductVariantsKeys.savedVariant
                        : ProductVariantsKeys.draftVariant,
                    tone: row.isPersisted
                        ? AppBadgeTone.success
                        : AppBadgeTone.neutral,
                    size: AppBadgeSize.small,
                  ),
                  if (row.isDefault)
                    const AppBadge(
                      label: ProductVariantsKeys.defaultVariant,
                      tone: AppBadgeTone.info,
                      size: AppBadgeSize.small,
                    ),
                ],
              ),
            ],
          ),
          if (row.isProtected) ...[
            SizedBox(height: context.ui.spacing.sm),
            InlineBanner(
              messageKey: ProductVariantsKeys.protectedVariant,
              variant: InlineBannerVariant.warning,
            ),
          ],
          SizedBox(height: context.ui.spacing.md),
          VariantRowCardAttributes(
            row: row,
            state: state,
            cubit: cubit,
            identityLocked: identityLocked,
          ),
          if (row.productColorId != null || row.productColorTempId != null) ...[
            SizedBox(height: context.ui.spacing.sm),
            ProductColorRenameField(
              controller: colorNameController,
              enabled: !readOnly && cubit.state.colors.any((color) =>
                  (row.productColorId != null && color.id == row.productColorId) ||
                  (row.productColorTempId != null && color.tempId == row.productColorTempId)),
              savedColor: row.productColorId != null,
              errorKey: colorRenameError,
              onSubmitted: onRenameColor,
            ),
            if (confirmColorRename) ...[
              SizedBox(height: context.ui.spacing.xs),
              InlineBanner(
                messageKey: ProductVariantsKeys.renameColorConfirmMessage,
                messageArgs: {'count': colorRenameCount.toString()},
                variant: InlineBannerVariant.warning,
              ),
              Wrap(
                spacing: context.ui.spacing.sm,
                children: [
                  AppButton(
                    ProductVariantsKeys.renameColorConfirmAction,
                    onPressed: onConfirmColorRename,
                  ),
                  AppButton(
                    ProductVariantsKeys.cancelGeneration,
                    variant: AppButtonVariant.outlined,
                    onPressed: onCancelColorRename,
                  ),
                ],
              ),
            ],
          ],
          _sectionTitle(context, ProductVariantsKeys.unitSection),
          AppText(
            ProductVariantsKeys.rowUnitDescription,
            type: AppTextType.bodySmall,
          ),
          SizedBox(height: context.ui.spacing.xs),
          if (state.units.isEmpty)
            const AppText(ProductVariantsKeys.noUnits, type: AppTextType.bodySmall)
          else
            LookupSinglePickerField(
              spec: LookupFieldSpecs.unit,
              cubit: unitsPicker,
              selectedId: row.unitId,
              selectedName: unitName,
              readOnly: !unitEnabled,
              enabled: unitEnabled,
              onChanged: (value) => cubit.updateUnit(row.key, value?.id),
            ),
          if (row.unitId != null && unitName == null) ...[
            SizedBox(height: context.ui.spacing.xs),
            AppText.raw(
              ProductVariantsKeys.unresolvedUnitId.tr(
                context: context,
                namedArgs: {'id': row.unitId.toString()},
              ),
              type: AppTextType.bodySmall,
            ),
          ],
          SizedBox(height: context.ui.spacing.md),
          _sectionTitle(context, ProductVariantsKeys.identifiersSection),
          AppTextField(
            controller: nameController,
            labelKey: ProductVariantsKeys.variantName,
            enabled: nameEnabled,
            onChanged: (value) => cubit.updateVariantName(row.key, value),
          ),
          SizedBox(height: context.ui.spacing.md),
          AppTextField(
            controller: skuController,
            labelKey: ProductVariantsKeys.manualSku,
            enabled: skuEnabled,
            textDirection: TextDirection.ltr,
            onChanged: (value) {
              if (row.isProtected) {
                cubit.updatePersistedSku(
                  row.key,
                  value,
                  confirmed: savedSkuUnlocked,
                );
              } else {
                cubit.updateSku(row.key, value);
              }
            },
          ),
          SizedBox(height: context.ui.spacing.xs),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AppBadge(
              label: variantSkuStatusLabel(row),
              tone: row.isPersisted
                  ? AppBadgeTone.success
                  : row.isSkuManual
                      ? AppBadgeTone.info
                      : AppBadgeTone.neutral,
              size: AppBadgeSize.small,
            ),
          ),
          if (row.isProtected && !readOnly && !savedSkuUnlocked) ...[
            SizedBox(height: context.ui.spacing.xs),
            if (confirmSavedSkuChange) ...[
              InlineBanner(
                messageKey: ProductVariantsKeys.confirmSavedSkuMessage,
                variant: InlineBannerVariant.warning,
              ),
              AppText(ProductVariantsKeys.confirmSavedSkuImpact),
              Wrap(
                spacing: context.ui.spacing.sm,
                children: [
                  AppButton(
                    ProductVariantsKeys.confirmSavedSkuAction,
                    onPressed: onAllowSavedSkuEdit,
                  ),
                  AppButton(
                    ProductVariantsKeys.cancelGeneration,
                    variant: AppButtonVariant.outlined,
                    onPressed: onCancelSavedSkuEdit,
                  ),
                ],
              ),
            ] else
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: AppButton(
                  ProductVariantsKeys.confirmSavedSkuEdit,
                  variant: AppButtonVariant.text,
                  size: AppButtonSize.small,
                  onPressed: onConfirmSavedSkuEdit,
                ),
              ),
          ],
          SizedBox(height: context.ui.spacing.md),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: AppRowActions(
              primary: [
                AppRowAction(
                  icon: AppIcons.star,
                  labelKey: ProductVariantsKeys.defaultVariant,
                  iconColor: row.isDefault
                      ? context.ui.theme.colors.primary
                      : null,
                  onPressed: readOnly || (!row.isActive && !row.isDefault)
                      ? null
                      : () => cubit.setDefault(row.key, !row.isDefault),
                ),
                AppRowAction(
                  icon: row.isActive ? AppIcons.delete : AppIcons.check,
                  labelKey: row.isActive
                      ? ProductVariantsKeys.removeVariant
                      : ProductVariantsKeys.activateVariant,
                  destructive: row.isActive,
                  onPressed: readOnly
                      ? null
                      : () => cubit.toggleActive(row.key),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
