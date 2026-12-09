import 'dart:async';

import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import '../cubit/variant_draft.dart';
import '../cubit/variants_section_cubit.dart';
import '../cubit/variants_section_state.dart';
import '../localization/variants_keys.dart';
import 'variant_row_card_content.dart';

class VariantRowCard extends StatefulWidget {
  const VariantRowCard({
    super.key,
    required this.row,
    required this.state,
    required this.cubit,
    required this.readOnly,
  });

  final VariantDraft row;
  final VariantsSectionState state;
  final VariantsSectionCubit cubit;
  final bool readOnly;

  @override
  State<VariantRowCard> createState() => _VariantRowCardState();
}

class _VariantRowCardState extends State<VariantRowCard> {
  late final TextEditingController _name;
  late final TextEditingController _sku;
  late final LookupPickerCubit _unitsPicker;
  bool _savedSkuUnlocked = false;

  List<CatalogLookup> _unitItems() => [
    for (final unit in widget.state.units)
      CatalogLookup(id: unit.id, name: unit.label, code: unit.symbol),
  ];

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.row.variantName);
    _sku = TextEditingController(text: widget.row.sku);
    _unitsPicker = LookupPickerCubit.fromItems(
      kind: CatalogLookupKind.units,
      items: _unitItems(),
      selectedIds: {
        if (widget.row.unitId != null) widget.row.unitId!,
      },
    );
  }

  @override
  void didUpdateWidget(covariant VariantRowCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.row.variantName != widget.row.variantName &&
        _name.text != widget.row.variantName) {
      _name.text = widget.row.variantName;
    }
    if (oldWidget.row.sku != widget.row.sku && _sku.text != widget.row.sku) {
      _sku.text = widget.row.sku;
    }
    if (oldWidget.state.units != widget.state.units) {
      _unitsPicker.replaceLocalItems(_unitItems());
    }
    if (oldWidget.row.unitId != widget.row.unitId) {
      _unitsPicker.setSelected({
        if (widget.row.unitId != null) widget.row.unitId!,
      });
    }
  }

  String? _unitName() {
    final id = widget.row.unitId;
    if (id == null) return null;
    for (final unit in widget.state.units) {
      if (unit.id == id) return unit.label;
    }
    return null;
  }

  Future<void> _confirmSavedSkuEdit() async {
    final confirmed = await showConfirmDialog(
      context,
      titleKey: ProductVariantsKeys.confirmSavedSkuEdit,
      messageKey: ProductVariantsKeys.confirmSavedSkuMessage,
      severity: ConfirmDialogSeverity.warning,
      impactKeys: const [ProductVariantsKeys.confirmSavedSkuImpact],
      targetName: widget.row.sku,
      confirmLabelKey: ProductVariantsKeys.confirmSavedSkuAction,
    );
    if (!mounted || !confirmed) return;
    setState(() => _savedSkuUnlocked = true);
  }

  @override
  Widget build(BuildContext context) => VariantRowCardContent(
    row: widget.row,
    state: widget.state,
    cubit: widget.cubit,
    readOnly: widget.readOnly,
    nameController: _name,
    skuController: _sku,
    unitsPicker: _unitsPicker,
    unitName: _unitName(),
    savedSkuUnlocked: _savedSkuUnlocked,
    onConfirmSavedSkuEdit: _confirmSavedSkuEdit,
  );

  @override
  void dispose() {
    _name.dispose();
    _sku.dispose();
    unawaited(_unitsPicker.close());
    super.dispose();
  }
}
