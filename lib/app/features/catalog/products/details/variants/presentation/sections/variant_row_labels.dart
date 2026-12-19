import '../cubit/variant_draft.dart';
import '../cubit/variants_section_state.dart';

extension VariantRowLabels on VariantDraft {
  String? colorName(VariantsSectionState state) {
    for (final color in state.colors) {
      if (productColorId != null && color.id == productColorId) {
        return color.name;
      }
      if (productColorTempId != null && color.tempId == productColorTempId) {
        return color.name;
      }
    }
    return null;
  }

  String? unitLabel(VariantsSectionState state) {
    for (final unit in state.units) {
      if (unitId != null && unit.id == unitId) return unit.name;
    }
    return null;
  }

  String? sizeName(VariantsSectionState state) {
    for (final size in state.sizes) {
      if (size.id == sizeId) return size.name;
    }
    return null;
  }
}
