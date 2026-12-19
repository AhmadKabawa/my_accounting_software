import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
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
    this.materialPicker,
    this.fabricPicker,
    required this.readOnly,
    this.showMaterials = true,
    this.showFabrics = true,
  });

  final ProductDescriptiveSection section;
  final LookupPickerCubit? materialPicker;
  final LookupPickerCubit? fabricPicker;
  final bool readOnly;
  final bool showMaterials;
  final bool showFabrics;

  @override
  State<DescriptiveMaterialCompositionFields> createState() =>
      _DescriptiveMaterialCompositionFieldsState();
}

class _DescriptiveMaterialCompositionFieldsState
    extends State<DescriptiveMaterialCompositionFields> {
  final Map<int, TextEditingController> _controllers = {};

  void _syncControllers() {
    final selected = widget.section.idsFor(CatalogLookupKind.materials).toSet();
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
    if (widget.showMaterials) _syncControllers();
    final materials = widget.section.idsFor(CatalogLookupKind.materials);
    final fabrics = widget.section.idsFor(CatalogLookupKind.fabricTypes);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.showMaterials && materials.isNotEmpty) ...[
          AppText(
            ProductDescriptiveKeys.materialCompositionTitle,
            type: AppTextType.titleSmall,
          ),
          SizedBox(height: context.ui.spacing.sm),
          AppText.raw(
            ProductDescriptiveKeys.materialPercentageSum.tr(
              context: context,
              namedArgs: {
                'total': materials
                    .fold<double>(
                      0,
                      (sum, id) =>
                          sum +
                          (double.tryParse(
                                (widget.section.materialPercentages[id] ?? '')
                                    .replaceAll(',', '.'),
                              ) ??
                              0),
                    )
                    .toStringAsFixed(2),
              },
            ),
            type: AppTextType.bodySmall,
          ),
          SizedBox(height: context.ui.spacing.sm),
          for (final id in materials)
            Padding(
              padding: EdgeInsets.only(bottom: context.ui.spacing.sm),
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppText.raw(
                      widget.materialPicker?.resolve(id)?.name ??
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
                    Row(
                      children: [
                        Radio<int>(
                          value: id,
                          groupValue: widget.section.primaryMaterials.isEmpty
                              ? null
                              : widget.section.primaryMaterials.first,
                          onChanged: widget.readOnly
                              ? null
                              : (_) =>
                                    widget.section.setPrimaryMaterial(id, true),
                        ),
                        Expanded(
                          child: AppText(
                            ProductDescriptiveKeys.primaryMaterialLabel,
                            type: AppTextType.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
        if (widget.showFabrics && fabrics.isNotEmpty) ...[
          for (final id in fabrics)
            Padding(
              padding: EdgeInsets.only(bottom: context.ui.spacing.sm),
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText.raw(
                      widget.fabricPicker?.resolve(id)?.name ??
                          CommonKeys.noValue.tr(context: context),
                      type: AppTextType.labelMedium,
                    ),
                    SizedBox(height: context.ui.spacing.xs),
                    Row(
                      children: [
                        Radio<int>(
                          value: id,
                          groupValue: widget.section.primaryFabrics.isEmpty
                              ? null
                              : widget.section.primaryFabrics.first,
                          onChanged: widget.readOnly
                              ? null
                              : (_) =>
                                    widget.section.setPrimaryFabric(id, true),
                        ),
                        Expanded(
                          child: AppText(
                            ProductDescriptiveKeys.primaryFabricLabel,
                            type: AppTextType.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ],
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
