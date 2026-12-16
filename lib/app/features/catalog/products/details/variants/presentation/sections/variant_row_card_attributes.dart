import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/local_lookup_picker_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_spec.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_specs.dart';
import '../cubit/variant_draft.dart';
import '../cubit/variants_section_cubit.dart';
import '../cubit/variants_section_state.dart';
import '../localization/variants_keys.dart';

class VariantRowCardAttributes extends StatelessWidget {
  const VariantRowCardAttributes({
    super.key,
    required this.row,
    required this.state,
    required this.cubit,
    required this.identityLocked,
  });

  final VariantDraft row;
  final VariantsSectionState state;
  final VariantsSectionCubit cubit;
  final bool identityLocked;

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

  @override
  Widget build(BuildContext context) {
    final colorName = _colorName();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText(
          ProductVariantsKeys.attributesSection,
          type: AppTextType.labelMedium,
        ),
        SizedBox(height: context.ui.spacing.xs),
        AppText(ProductVariantsKeys.chooseColor, type: AppTextType.labelSmall),
        SizedBox(height: context.ui.spacing.xs),
        Tooltip(
          message: identityLocked
              ? ProductVariantsKeys.protectedVariant.tr(context: context)
              : ProductVariantsKeys.editColorInMatrix.tr(context: context),
          child: AppText.raw(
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
        ),
        if (!identityLocked) ...[
          SizedBox(height: context.ui.spacing.xs),
          AppText(
            ProductVariantsKeys.editColorInMatrix,
            type: AppTextType.bodySmall,
          ),
        ],
        SizedBox(height: context.ui.spacing.sm),
        Tooltip(
          message: identityLocked
              ? ProductVariantsKeys.protectedVariant.tr(context: context)
              : ProductVariantsKeys.editColorInMatrix.tr(context: context),
          child: LocalLookupPickerField(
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
      ],
    );
  }
}
