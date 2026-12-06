import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/quick_create/quick_create_launcher.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_color_swatch/app_color_swatch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/repositories/product_color_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/services/product_color_composition_rules.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/cubit/product_colors_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/localization/colors_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/quick_add/product_color_quick_add_coordinator.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/sections/product_color_editor_drafts.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/sections/product_color_reference_picker.dart';

part 'product_color_composer_preview.part.dart';
part 'product_color_composer_part_card.part.dart';
part 'product_color_composer_component_row.part.dart';

/// Keeps exactly one primary color across all parts.
void syncPrimary(List<ProductColorPartDraft> parts) {
  final all = [for (final part in parts) ...part.components];
  if (all.isEmpty) return;
  final primaries = all.where((c) => c.isPrimary).toList();
  if (primaries.length == 1) return;
  for (final c in all) {
    c.isPrimary = false;
  }
  final keep = primaries.isEmpty ? all.first : primaries.first;
  keep.isPrimary = true;
}

/// Reads the percentage fields of [part] in order.
List<int> readPercentages(ProductColorPartDraft part) => [
  for (final c in part.components)
    int.tryParse(c.percentageController.text) ?? 0,
];

/// Writes [values] into the percentage fields of [part], in order.
void applyPercentages(ProductColorPartDraft part, List<int> values) {
  for (var i = 0; i < part.components.length && i < values.length; i++) {
    final controller = part.components[i].percentageController;
    final text = '${values[i]}';
    if (controller.text != text) controller.text = text;
  }
}

/// Rescales the shares of [part] so they sum to 100 again, after a removal.
void renormalize(ProductColorPartDraft part) {
  final values = readPercentages(part);
  if (values.isEmpty) return;
  applyPercentages(
    part,
    ProductColorPercentages.rebalance(values, 0, values.first),
  );
}

String _nameOf(ProductColorComponentDraft draft) =>
    draft.reference?.name ?? draft.original?.colorName ?? '';

String? _hexOf(ProductColorComponentDraft draft) => draft.reference?.hex;

Color? _colorOf(String? hex) {
  if (hex == null) return null;
  final clean = hex.startsWith('#') ? hex.substring(1) : hex;
  if (clean.length != 6) return null;
  final value = int.tryParse(clean, radix: 16);
  if (value == null) return null;
  return Color(0xFF000000 | value);
}

Color _textColorOn(BuildContext context, String? hex) {
  final clean = hex == null
      ? ''
      : (hex.startsWith('#') ? hex.substring(1) : hex);
  final value = clean.length == 6 ? int.tryParse(clean, radix: 16) : null;
  if (value == null) return Theme.of(context).colorScheme.onSurface;
  final r = (value >> 16) & 0xFF;
  final g = (value >> 8) & 0xFF;
  final b = value & 0xFF;
  return (0.299 * r + 0.587 * g + 0.114 * b) > 150
      ? Theme.of(context).colorScheme.onSurface
      : Theme.of(context).colorScheme.onInverseSurface;
}

