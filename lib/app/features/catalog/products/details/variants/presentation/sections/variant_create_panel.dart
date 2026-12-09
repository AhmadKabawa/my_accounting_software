import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../cubit/variants_section_cubit.dart';
import '../cubit/variants_section_state.dart';
import '../localization/variants_keys.dart';
import 'variant_matrix_panel.dart';

class VariantCreatePanel extends StatelessWidget {
  const VariantCreatePanel({
    super.key,
    required this.state,
    required this.cubit,
    required this.enabled,
  });

  final VariantsSectionState state;
  final VariantsSectionCubit cubit;
  final bool enabled;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText(ProductVariantsKeys.matrixDescription, type: AppTextType.bodySmall),
        SizedBox(height: context.ui.spacing.sm),
        if (state.units.isEmpty)
          AppText(ProductVariantsKeys.noUnits, type: AppTextType.bodySmall)
        else
          AppEntityPicker<int>(
            label: ProductVariantsKeys.chooseUnit.tr(context: context),
            options: [
              for (final unit in state.units)
                AppEntityOption<int>(value: unit.id, label: unit.label),
            ],
            selected: state.selectedUnitId == null ? const [] : [state.selectedUnitId!],
            enabled: enabled,
            onChanged: (values) => cubit.selectUnitForNew(values.isEmpty ? null : values.first),
          ),
        SizedBox(height: context.ui.spacing.md),
        VariantMatrixPanel(
          key: ValueKey([
            for (final color in state.colors) '${color.key}:${color.name}',
            '|',
            for (final size in state.sizes) '${size.id}:${size.name}',
            '|rows|',
            for (final row in state.rows)
              '${row.key}:${row.productColorId}:${row.productColorTempId}:${row.sizeId}:${row.sku}:${row.isProtected}',
          ].join('|')),
          colors: state.colors,
          sizes: state.sizes,
          rows: state.rows,
          modelCode: state.modelCode,
          enabled: enabled,
          onSelectionChanged: cubit.syncMatrixSelection,
        ),
      ],
    ),
  );
}
