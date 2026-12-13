import 'dart:async';

import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_specs.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_single_picker_field.dart';
import '../../domain/variant_unit_record.dart';
import '../localization/variants_keys.dart';

class VariantMatrixUnitPicker extends StatefulWidget {
  const VariantMatrixUnitPicker({
    super.key,
    required this.units,
    required this.selectedUnitId,
    required this.enabled,
    required this.onChanged,
  });

  final List<VariantUnitRecord> units;
  final int? selectedUnitId;
  final bool enabled;
  final ValueChanged<int?> onChanged;

  @override
  State<VariantMatrixUnitPicker> createState() =>
      _VariantMatrixUnitPickerState();
}

class _VariantMatrixUnitPickerState extends State<VariantMatrixUnitPicker> {
  late final LookupPickerCubit _picker;

  List<CatalogLookup> _items() => [
    for (final unit in widget.units)
      CatalogLookup(id: unit.id, name: unit.name, code: unit.symbol),
  ];

  Set<int> _selection() => {
    if (widget.selectedUnitId != null) widget.selectedUnitId!,
  };

  String? _selectedName() {
    for (final unit in widget.units) {
      if (unit.id == widget.selectedUnitId) return unit.name;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _picker = LookupPickerCubit.fromItems(
      kind: CatalogLookupKind.units,
      items: _items(),
      selectedIds: _selection(),
    );
  }

  @override
  void didUpdateWidget(covariant VariantMatrixUnitPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.units != widget.units) {
      _picker.replaceLocalItems(_items());
    }
    if (oldWidget.selectedUnitId != widget.selectedUnitId) {
      _picker.setSelected(_selection());
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.units.isEmpty) {
      return const AppText(ProductVariantsKeys.noUnits);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText(
          ProductVariantsKeys.matrixUnitTitle,
          type: AppTextType.labelLarge,
        ),
        SizedBox(height: context.ui.spacing.xs),
        AppText(
          ProductVariantsKeys.matrixUnitHelp,
          type: AppTextType.bodySmall,
        ),
        SizedBox(height: context.ui.spacing.sm),
        LookupSinglePickerField(
          spec: LookupFieldSpecs.unit,
          cubit: _picker,
          selectedId: widget.selectedUnitId,
          selectedName: _selectedName(),
          readOnly: !widget.enabled,
          enabled: widget.enabled,
          onChanged: (value) => widget.onChanged(value?.id),
        ),
      ],
    );
  }

  @override
  void dispose() {
    unawaited(_picker.close());
    super.dispose();
  }
}
