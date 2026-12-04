import 'package:accounting_software/app/features/catalog/products/details/colors/domain/entities/product_color.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/sections/product_color_editor_drafts.dart';

ProductColor buildProductColorDraft({
  required String name,
  required String? tempId,
  required int sortOrder,
  required List<ProductColorPartDraft> parts,
  required int? initialId,
}) {
  var componentOrder = 0;
  return ProductColor(
    id: initialId,
    tempId: tempId,
    name: name,
    sortOrder: sortOrder,
    parts: List.unmodifiable([
      for (final part in parts)
        ProductColorPart(
          partName: part.nameController.text.trim().isEmpty
              ? null
              : part.nameController.text.trim(),
          components: List.unmodifiable([
            for (final component in part.components)
              _componentValue(component, componentOrder++),
          ]),
        ),
    ]),
  );
}

ProductColorComponent _componentValue(
  ProductColorComponentDraft draft,
  int index,
) {
  final reference = draft.reference;
  return ProductColorComponent(
    colorId: reference?.id ?? draft.original?.colorId ?? 0,
    colorName: reference?.name ?? draft.original?.colorName ?? '',
    code: reference?.code ?? draft.original?.code,
    percentage: int.tryParse(draft.percentageController.text.trim()) ?? 0,
    isPrimary: draft.isPrimary,
    sortOrder: index,
    isActive: reference?.isActive ?? false,
    hex: reference?.hex ?? draft.original?.hex,
    persistedColorId: reference?.id == draft.original?.colorId
        ? draft.original?.persistedColorId ?? draft.original?.colorId
        : null,
  );
}
