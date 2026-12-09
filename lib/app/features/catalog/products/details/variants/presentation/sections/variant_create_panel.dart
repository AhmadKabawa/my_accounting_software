import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../cubit/variants_section_cubit.dart';
import '../cubit/variants_section_state.dart';
import '../localization/variants_keys.dart';

class VariantCreatePanel extends StatelessWidget {
  const VariantCreatePanel({super.key, required this.state, required this.cubit, required this.enabled});
  final VariantsSectionState state;
  final VariantsSectionCubit cubit;
  final bool enabled;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.colors.isEmpty)
          AppText(ProductVariantsKeys.noColors, type: AppTextType.bodySmall)
        else
          AppEntityPicker<String>(
            label: ProductVariantsKeys.chooseColor.tr(context: context),
            options: [for (final color in state.colors) AppEntityOption<String>(value: color.key, label: color.name)],
            selected: state.selectedColorKey == null ? const [] : [state.selectedColorKey!],
            enabled: enabled,
            onChanged: (values) => cubit.selectColorForNew(values.isEmpty ? null : values.first),
          ),
        SizedBox(height: context.ui.spacing.md),
        if (state.sizes.isEmpty)
          AppText(ProductVariantsKeys.noSizes, type: AppTextType.bodySmall)
        else
          AppEntityPicker<int>(
            label: ProductVariantsKeys.chooseSize.tr(context: context),
            options: [for (final size in state.sizes) AppEntityOption<int>(value: size.id, label: size.name, code: size.code)],
            selected: state.selectedSizeId == null ? const [] : [state.selectedSizeId!],
            enabled: enabled,
            onChanged: (values) => cubit.selectSizeForNew(values.isEmpty ? null : values.first),
          ),
        SizedBox(height: context.ui.spacing.md),
        if (state.units.isEmpty)
          AppText(ProductVariantsKeys.noUnits, type: AppTextType.bodySmall)
        else
          AppEntityPicker<int>(
            label: ProductVariantsKeys.chooseUnit.tr(context: context),
            options: [for (final unit in state.units) AppEntityOption<int>(value: unit.id, label: unit.label)],
            selected: state.selectedUnitId == null ? const [] : [state.selectedUnitId!],
            enabled: enabled,
            onChanged: (values) => cubit.selectUnitForNew(values.isEmpty ? null : values.first),
          ),
        SizedBox(height: context.ui.spacing.md),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: AppButton(ProductVariantsKeys.addVariant, onPressed: enabled ? cubit.addSelectedVariant : null, icon: AppIcons.add),
        ),
      ],
    ),
  );
}
