import 'package:accounting_software/app/core/platform/print/print.dart';

import '../localization/product_print_keys.dart';

abstract final class ProductPrintFields {
  static final registry = PrintFieldRegistry([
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
    ),
  ]);
}
