import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/descriptive/presentation/localization/descriptive_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/descriptive/presentation/sections/product_descriptive_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

class DescriptiveMaterialCompositionFields extends StatefulWidget {
  const DescriptiveMaterialCompositionFields({
    super.key,
    required this.section,
    required this.materialPicker,
    required this.fabricPicker,
    required this.readOnly,
  });

  final ProductDescriptiveSection section;
  final LookupPickerCubit materialPicker;
  final LookupPickerCubit fabricPicker;
  final bool readOnly;

  @override
  State<DescriptiveMaterialCompositionFields> createState() =>
      _DescriptiveMaterialCompositionFieldsState();
}

class _DescriptiveMaterialCompositionFieldsState
    extends State<DescriptiveMaterialCompositionFields> {
  final Map<int, TextEditingController> _controllers = {};

  void _syncControllers() {
    final selected = widget.section
        .idsFor(CatalogLookupKind.materials)
        .toSet();
    final removed = _controllers.keys
        .where((id) => !selected.contains(id))
        .toList(growable: false);
    for (final id in removed) {
      _controllers.remove(id)?.dispose();
    }
    for (final id in selected) {
      _controllers.putIfAbsent(
        id,
        () => TextEditingController(
          text: widget.section.materialPercentages[id] ?? '',
        ),
      );
    }
    for (final entry in _controllers.entries) {
      final value = widget.section.materialPercentages[entry.key] ?? '';
      if (entry.value.text != value) {
        entry.value.value = TextEditingValue(
          text: value,
          selection: TextSelection.collapsed(offset: value.length),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    _syncControllers();
    final materials = widget.section.idsFor(CatalogLookupKind.materials);
    final fabrics = widget.section.idsFor(CatalogLookupKind.fabricTypes);
    if (materials.isEmpty && fabrics.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: EdgeInsets.only(top: context.ui.spacing.md),
      child: AppCard(
        padding: AppSpacing.md,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppText(
              ProductDescriptiveKeys.materialCompositionTitle,
              type: AppTextType.titleSmall,
            ),
            SizedBox(height: context.ui.spacing.md),
            for (final id in materials) ...[
              AppText.raw(
                widget.materialPicker.resolve(id)?.name ??
                    CommonKeys.noValue.tr(context: context),
                type: AppTextType.labelMedium,
              ),
              SizedBox(height: context.ui.spacing.xs),
              AppTextField(
                controller: _controllers[id]!,
                labelKey: ProductDescriptiveKeys.materialPercentageLabel,
                enabled: !widget.readOnly,
                readOnly: widget.readOnly,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                ],
                onChanged: (value) =>
                    widget.section.updateMaterialPercentage(id, value),
              ),
              SizedBox(height: context.ui.spacing.xs),
              AppSwitch(
                value: widget.section.primaryMaterials.contains(id),
                labelKey: ProductDescriptiveKeys.primaryMaterialLabel,
                onChanged: widget.readOnly
                    ? null
                    : (value) =>
                        widget.section.setPrimaryMaterial(id, value),
              ),
              SizedBox(height: context.ui.spacing.md),
            ],
            for (final id in fabrics) ...[
              AppText.raw(
                widget.fabricPicker.resolve(id)?.name ??
                    CommonKeys.noValue.tr(context: context),
                type: AppTextType.labelMedium,
              ),
              AppSwitch(
                value: widget.section.primaryFabrics.contains(id),
                labelKey: ProductDescriptiveKeys.primaryFabricLabel,
                onChanged: widget.readOnly
                    ? null
                    : (value) =>
                        widget.section.setPrimaryFabric(id, value),
              ),
              SizedBox(height: context.ui.spacing.md),
            ],
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }
}
