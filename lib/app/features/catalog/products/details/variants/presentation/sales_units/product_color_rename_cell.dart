import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_table_row.dart';
import '../cubit/variant_draft.dart';
import '../cubit/variants_section_cubit.dart';
import '../cubit/variants_section_state.dart';
import '../localization/variants_keys.dart';
import '../sections/product_color_rename_field.dart';

class ProductColorRenameCell extends StatefulWidget {
  const ProductColorRenameCell({
    super.key,
    required this.row,
    required this.state,
    required this.cubit,
    required this.enabled,
  });

  final SalesUnitsTableRow<Object> row;
  final VariantsSectionState state;
  final VariantsSectionCubit cubit;
  final bool enabled;

  @override
  State<ProductColorRenameCell> createState() => _ProductColorRenameCellState();
}

class _ProductColorRenameCellState extends State<ProductColorRenameCell> {
  late final TextEditingController _controller;
  String? _colorKey;
  bool _savedColor = false;
  AppKey? _errorKey;

  VariantDraft? get _variant =>
      widget.row.data is VariantDraft ? widget.row.data as VariantDraft : null;

  @override
  void initState() {
    super.initState();
    _syncColor();
    _controller = TextEditingController(text: _colorName());
  }

  void _syncColor() {
    final row = _variant;
    _colorKey = null;
    _savedColor = false;
    if (row == null) return;
    for (final color in widget.state.colors) {
      if ((row.productColorId != null && color.id == row.productColorId) ||
          (row.productColorTempId != null &&
              color.tempId == row.productColorTempId)) {
        _colorKey = color.key;
        _savedColor = color.id != null;
        return;
      }
    }
  }

  String _colorName() {
    final row = _variant;
    if (row == null) return '';
    for (final color in widget.state.colors) {
      if ((row.productColorId != null && color.id == row.productColorId) ||
          (row.productColorTempId != null &&
              color.tempId == row.productColorTempId)) {
        return color.name;
      }
    }
    return '';
  }

  int _variantCount() {
    final row = _variant;
    if (row == null) return 0;
    return widget.state.rows.where((item) =>
      (row.productColorId != null &&
          item.productColorId == row.productColorId) ||
      (row.productColorTempId != null &&
          item.productColorTempId == row.productColorTempId),
    ).length;
  }

  @override
  void didUpdateWidget(covariant ProductColorRenameCell oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncColor();
    final name = _colorName();
    if (_controller.text != name) _controller.text = name;
  }

  Future<void> _submit() async {
    final colorKey = _colorKey;
    if (colorKey == null) return;
    if (_savedColor) {
      final confirmed = await showConfirmDialog(
        context,
        titleKey: ProductVariantsKeys.renameColorConfirmTitle,
        messageKey: ProductVariantsKeys.renameColorConfirmMessage,
        messageArgs: {'count': _variantCount().toString()},
        severity: ConfirmDialogSeverity.warning,
        confirmLabelKey: ProductVariantsKeys.renameColorConfirmAction,
      );
      if (!mounted || !confirmed) return;
    }
    final error = widget.cubit.renameColor(colorKey, _controller.text);
    if (!mounted) return;
    setState(() {
      _errorKey = error;
      if (error == null) _controller.text = _colorName();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_colorKey == null) return const SizedBox.shrink();
    return ProductColorRenameField(
      controller: _controller,
      enabled: widget.enabled && !widget.cubit.isClosed,
      savedColor: _savedColor,
      errorKey: _errorKey,
      onSubmitted: _submit,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
