import 'dart:async';

import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_specs.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_single_picker_field.dart';
import '../cubit/variants_section_cubit.dart';
import '../cubit/variants_section_state.dart';
import '../localization/variants_keys.dart';
import 'variant_matrix_panel.dart';

class VariantCreatePanel extends StatefulWidget {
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
  State<VariantCreatePanel> createState() => _VariantCreatePanelState();
}

class _VariantCreatePanelState extends State<VariantCreatePanel> {
  late final LookupPickerCubit _unitsPicker;

  List<CatalogLookup> _unitItems() => [
    for (final unit in widget.state.units)
      CatalogLookup(id: unit.id, name: unit.label, code: unit.symbol),
  ];

  @override
  void initState() {
    super.initState();
    _unitsPicker = LookupPickerCubit.fromItems(
      kind: CatalogLookupKind.units,
      items: _unitItems(),
      selectedIds: {
        if (widget.state.selectedUnitId != null) widget.state.selectedUnitId!,
      },
    );
  }

  @override
  void didUpdateWidget(covariant VariantCreatePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state.units != widget.state.units) {
      _unitsPicker.replaceLocalItems(_unitItems());
    }
    if (oldWidget.state.selectedUnitId != widget.state.selectedUnitId) {
      _unitsPicker.setSelected({
        if (widget.state.selectedUnitId != null) widget.state.selectedUnitId!,
      });
    }
  }

  String? _selectedUnitName() {
    final id = widget.state.selectedUnitId;
    if (id == null) return null;
    for (final unit in widget.state.units) {
      if (unit.id == id) return unit.label;
    }
    return null;
  }

  @override
  void dispose() {
    unawaited(_unitsPicker.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText(ProductVariantsKeys.matrixDescription, type: AppTextType.bodySmall),
        SizedBox(height: context.ui.spacing.sm),
        if (widget.state.units.isEmpty)
          AppText(ProductVariantsKeys.noUnits, type: AppTextType.bodySmall)
        else
          LookupSinglePickerField(
            spec: LookupFieldSpecs.unit,
            cubit: _unitsPicker,
            selectedId: widget.state.selectedUnitId,
            selectedName: _selectedUnitName(),
            readOnly: !widget.enabled,
            enabled: widget.enabled,
            onChanged: (value) => widget.cubit.selectUnitForNew(value?.id),
          ),
        SizedBox(height: context.ui.spacing.md),
        VariantMatrixPanel(
          key: ValueKey([
            for (final color in widget.state.colors) '${color.key}:${color.name}',
            '|',
            for (final size in widget.state.sizes) '${size.id}:${size.name}',
            '|rows|',
            for (final row in widget.state.rows)
              '${row.key}:${row.productColorId}:${row.productColorTempId}:${row.sizeId}:${row.sku}:${row.isProtected}',
          ].join('|')),
          colors: widget.state.colors,
          sizes: widget.state.sizes,
          rows: widget.state.rows,
          modelCode: widget.state.modelCode,
          enabled: widget.enabled,
          onSelectionChanged: widget.cubit.syncMatrixSelection,
        ),
      ],
    ),
  );
}
