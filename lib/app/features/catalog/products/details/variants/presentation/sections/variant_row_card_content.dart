import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_status_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/local_lookup_picker_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_spec.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_specs.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_single_picker_field.dart';
import '../cubit/variant_draft.dart';
import '../cubit/variants_section_cubit.dart';
import '../cubit/variants_section_state.dart';
import '../localization/variants_keys.dart';
import 'variant_sku_status_label.dart';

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
    required this.savedSkuUnlocked,
    required this.onConfirmSavedSkuEdit,
  });

  final VariantDraft row;
  final VariantsSectionState state;
  final VariantsSectionCubit cubit;
  final bool readOnly;
  final TextEditingController nameController;
  final TextEditingController skuController;
  final LookupPickerCubit unitsPicker;
  final String? unitName;
  final bool savedSkuUnlocked;
  final VoidCallback onConfirmSavedSkuEdit;

  String? _colorName() {
    for (final color in state.colors) {
      if (row.productColorId != null && color.id == row.productColorId) {
        return color.name;
      }
      if (row.productColorTempId != null &&
          color.tempId == row.productColorTempId) {
        return color.name;
      }
    }
    return null;
  }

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
    final colorName = _colorName();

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
          _sectionTitle(context, ProductVariantsKeys.attributesSection),
          AppText(
            ProductVariantsKeys.chooseColor,
            type: AppTextType.labelSmall,
          ),
          SizedBox(height: context.ui.spacing.xs),
          AppText.raw(
            colorName ??
                (row.productColorId != null
                    ? ProductVariantsKeys.unresolvedColorId.tr(
                        context: context,
                        namedArgs: {'id': row.productColorId.toString()},
                      )
                    : row.productColorTempId != null
                        ? ProductVariantsKeys.unresolvedColorReference.tr(
                            context: context,
                            namedArgs: {'id': row.productColorTempId!},
                          )
                        : ProductVariantsKeys.notSelected.tr(context: context)),
            type: AppTextType.bodySmall,
          ),
          if (!identityLocked) ...[
            SizedBox(height: context.ui.spacing.xs),
            AppText(
              ProductVariantsKeys.editColorInMatrix,
              type: AppTextType.bodySmall,
            ),
          ],
          SizedBox(height: context.ui.spacing.sm),
          LocalLookupPickerField(
            spec: LookupFieldSpecs.size.copyWith(
              selectionMode: LookupFieldSelectionMode.single,
              clearMaxSelected: true,
            ),
            items: [
              for (final size in state.sizes)
                CatalogLookup(id: size.id, name: size.name, code: size.code),
            ],
            value: row.sizeId == null ? const [] : [row.sizeId!],
            readOnly: identityLocked,
            enabled: !identityLocked,
            onChanged: (values) => cubit.updateSize(
              row.key,
              values.isEmpty ? null : values.first,
            ),
          ),
          if (row.sizeId != null &&
              !state.sizes.any((size) => size.id == row.sizeId)) ...[
            SizedBox(height: context.ui.spacing.xs),
            AppText.raw(
              ProductVariantsKeys.unresolvedSizeId.tr(
                context: context,
                namedArgs: {'id': row.sizeId.toString()},
              ),
              type: AppTextType.bodySmall,
            ),
          ],
          SizedBox(height: context.ui.spacing.md),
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
