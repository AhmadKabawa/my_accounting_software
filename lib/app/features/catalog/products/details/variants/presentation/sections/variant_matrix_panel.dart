import 'package:flutter/material.dart';
import 'package:dartz/dartz.dart' show Either;
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../cubit/variant_draft.dart';
import '../../domain/variant_unit_record.dart';
import '../../domain/variant_inheritance_copy.dart';
import '../localization/variants_keys.dart';
import 'variant_matrix_unit_picker.dart';
import '../logic/variant_matrix_suggestions.dart';
import '../logic/variant_combination_calculator.dart';
import '../logic/variant_matrix_inheritance.dart';
import 'variant_matrix_inheritance_fields.dart';

part 'variant_matrix_panel_state.part.dart';

class VariantMatrixPanel extends StatefulWidget {
  const VariantMatrixPanel({
    super.key,
    required this.productId,
    required this.colors,
    required this.sizes,
    required this.rows,
    required this.modelCode,
    required this.units,
    required this.selectedUnitId,
    required this.enabled,
    this.requiresVariantOptionValues = false,
    this.actionLabelKey = ProductVariantsKeys.generateVariants,
    required this.onUnitChanged,
    required this.onSelectionChanged,
    this.onPreflightSelection,
  });

  final int productId;
  final List<VariantColorOption> colors;
  final List<VariantSizeOption> sizes;
  final List<VariantDraft> rows;
  final String modelCode;
  final List<VariantUnitRecord> units;
  final int? selectedUnitId;
  final bool enabled;
  final bool requiresVariantOptionValues;
  final AppKey actionLabelKey;
  final ValueChanged<int?> onUnitChanged;
  final ValueChanged<List<({String? colorKey, int? sizeId, String sku})>>
  onSelectionChanged;
  final Future<bool> Function(
    List<({String? colorKey, int? sizeId, String sku})>, {
    Map<VariantCombination, VariantInheritanceCopy>? inheritance,
  })?
  onPreflightSelection;

  @override
  State<VariantMatrixPanel> createState() => _VariantMatrixPanelState();
}
