import 'package:accounting_software/app/core/platform/print/print.dart';

import '../localization/product_print_keys.dart';

abstract final class ProductPrintFields {
  static Set<String> selectedFields(PrintTemplate template) {
    final result = <String>{};
    void collect(PrintTemplateElement element) {
      switch (element) {
        case PrintTextFieldElement(:final fieldId, :final visible):
          if (visible) result.add(fieldId);
        case PrintBarcodeElement(:final fieldId):
          result.add(fieldId);
        case PrintTwoColumnRowElement(:final left, :final right):
          collect(left);
          collect(right);
        case PrintSectionElement(:final children):
          children.forEach(collect);
        case PrintImageElement(source: PrintImageSource.brandLogo):
          result.add(printBrandLogoFieldId);
        case PrintStaticTextElement():
        case PrintDividerElement():
        case PrintImageElement():
          break;
      }
    }

    template.elements.forEach(collect);
    return Set.unmodifiable(result);
  }

  /// Materialize a job-specific copy without changing the saved template.
  static PrintTemplate forJob(
    PrintTemplate source,
    Set<String> fields, {
    required bool prices,
    required bool multiplePrices,
  }) {
    final remaining = {...fields};
    if (!prices) remaining.removeWhere((id) => registry[id]?.group == 'price');
    if (!remaining.contains('price') || multiplePrices) remaining.remove('previousPrice');
    final replacePrice = multiplePrices && remaining.remove('price');
    if (replacePrice) remaining.add('priceAll');
    final enabled = {...remaining};
    final hasPriceElement = selectedFields(source).contains('price');
    var addedCombinedPrice = false;
    PrintTemplateElement? filter(PrintTemplateElement element) {
      switch (element) {
        case PrintImageElement(source: PrintImageSource.brandLogo):
          if (!enabled.contains(printBrandLogoFieldId)) return null;
          remaining.remove(printBrandLogoFieldId);
          return element;
        case PrintSectionElement(:final title, :final children):
          final selected = children
              .map(filter)
              .whereType<PrintTemplateElement>()
              .toList();
          return selected.isEmpty
              ? null
              : PrintSectionElement(title: title, children: selected);
        case PrintStaticTextElement():
        case PrintDividerElement():
        case PrintImageElement():
          return element;
        case PrintTwoColumnRowElement():
          final left = filter(element.left);
          final right = filter(element.right);
          if (left == null) return right;
          if (right == null) return left;
          return PrintTwoColumnRowElement(
            left: left,
            right: right,
            leftRatio: element.leftRatio,
            rightRatio: element.rightRatio,
          );
        case PrintTextFieldElement(:final fieldId) ||
            PrintBarcodeElement(:final fieldId):
          if (element is PrintTextFieldElement && !element.visible) return null;
          if (replacePrice &&
              fieldId == 'price' &&
              element is PrintTextFieldElement) {
            if (addedCombinedPrice) return null;
            addedCombinedPrice = true;
            remaining.remove('priceAll');
            return PrintTextFieldElement(
              fieldId: 'priceAll',
              caption: element.caption,
              fontSizePt: element.fontSizePt,
              bold: element.bold,
              alignment: element.alignment,
              priority: element.priority,
            );
          }
          if (replacePrice && hasPriceElement && fieldId == 'priceAll') {
            return null;
          }
          if (!enabled.contains(fieldId)) return null;
          remaining.remove(fieldId);
          return element;
      }
    }

    final elements = source.elements
        .map(filter)
        .whereType<PrintTemplateElement>()
        .toList();
    for (final id in remaining) {
      if (registry[id] == null) continue;
      elements.add(
        id == printBrandLogoFieldId
            ? const PrintImageElement.brandLogo(heightMm: 10)
            : id == 'barcode'
            ? PrintBarcodeElement(
                fieldId: id,
                symbology: BarcodeSymbology.code128,
              )
            : PrintTextFieldElement(
                fieldId: id,
                fontSizePt: 8,
                alignment: PrintTextAlignment.center,
              ),
      );
    }
    // A separator belongs between visible groups. Preserve intentional
    // borders in saved custom designs when all original fields are selected.
    if (!enabled.containsAll(selectedFields(source))) {
      for (var i = elements.length - 1; i >= 0; i--) {
        if (elements[i] is PrintDividerElement &&
            (i == 0 || i == elements.length - 1 || elements[i - 1] is PrintDividerElement)) {
          elements.removeAt(i);
        }
      }
    }
    if (elements.every((e) => e is PrintDividerElement)) elements.clear();
    return source.copyWith(elements: elements);
  }

  static final registry = PrintFieldRegistry([
    const PrintFieldDefinition(
      id: printBrandLogoFieldId,
      group: 'definition',
      type: PrintFieldType.image,
      labelKey: ProductPrintKeys.brandLogo,
    ),
    PrintFieldDefinition(
      id: 'sku',
      group: 'definition',
      type: PrintFieldType.text,
      labelKey: ProductPrintKeys.sku,
    ),
    PrintFieldDefinition(
      id: 'barcode',
      group: 'codes',
      type: PrintFieldType.barcode,
      labelKey: ProductPrintKeys.barcode,
      required: true,
    ),
    PrintFieldDefinition(
      id: 'productName',
      group: 'definition',
      type: PrintFieldType.text,
      labelKey: ProductPrintKeys.productName,
    ),
    const PrintFieldDefinition(
      id: 'previousPrice',
      group: 'price',
      type: PrintFieldType.money,
      labelKey: ProductPrintKeys.previousPrice,
    ),
    PrintFieldDefinition(
      id: 'price',
      group: 'price',
      type: PrintFieldType.money,
      labelKey: ProductPrintKeys.price,
      required: true,
    ),
    PrintFieldDefinition(
      id: 'brand',
      group: 'definition',
      type: PrintFieldType.text,
      labelKey: ProductPrintKeys.brand,
    ),
    PrintFieldDefinition(
      id: 'modelCode',
      group: 'definition',
      type: PrintFieldType.text,
      labelKey: ProductPrintKeys.modelCode,
    ),
    PrintFieldDefinition(
      id: 'size',
      group: 'size',
      type: PrintFieldType.text,
      labelKey: ProductPrintKeys.size,
    ),
    PrintFieldDefinition(
      id: 'color',
      group: 'color',
      type: PrintFieldType.text,
      labelKey: ProductPrintKeys.color,
    ),
    PrintFieldDefinition(
      id: 'colorParts',
      group: 'color',
      type: PrintFieldType.list,
      labelKey: ProductPrintKeys.colorParts,
    ),
    PrintFieldDefinition(
      id: 'materials',
      group: 'components',
      type: PrintFieldType.list,
      labelKey: ProductPrintKeys.materials,
    ),
    PrintFieldDefinition(
      id: 'fabrics',
      group: 'components',
      type: PrintFieldType.list,
      labelKey: ProductPrintKeys.fabrics,
    ),
    PrintFieldDefinition(
      id: 'care',
      group: 'details',
      type: PrintFieldType.list,
      labelKey: ProductPrintKeys.care,
    ),
    PrintFieldDefinition(
      id: 'origin',
      group: 'details',
      type: PrintFieldType.text,
      labelKey: ProductPrintKeys.origin,
    ),
    PrintFieldDefinition(
      id: 'description',
      group: 'details',
      type: PrintFieldType.text,
      labelKey: ProductPrintKeys.description,
    ),
    PrintFieldDefinition(
      id: 'priceAll',
      group: 'price',
      type: PrintFieldType.list,
      labelKey: ProductPrintKeys.priceAll,
      required: true,
    ),
  ]);
}
