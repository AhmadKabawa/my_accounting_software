import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/app_matrix_editor.dart';

/// Feature-facing entry point for editable product-variant matrices.
/// Color/size mapping and persistence remain in the consuming Feature.
class VariantMatrixEntry extends StatelessWidget {
  const VariantMatrixEntry({
    super.key,
    required this.controller,
    this.layout = AppMatrixLayout.auto,
    this.readOnly = false,
  });
  final MatrixController controller;
  final AppMatrixLayout layout;
  final bool readOnly;

  @override
  Widget build(BuildContext context) => AppMatrixEditor(
    controller: controller,
    layout: layout,
    allowEnableDisabledCells: false,
    readOnly: readOnly,
    showToolbar: !readOnly,
    showAxisMenus: !readOnly,
  );
}
