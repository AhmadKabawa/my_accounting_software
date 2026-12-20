/// Field IDs supported by the product-print data contract.
/// Kept in sync with ProductPrintFields.registry by a focused contract test.
abstract final class PrintTemplateEditorFieldCatalog {
  static const ids = <String>[
    'sku',
    'barcode',
    'productName',
    'price',
    'brand',
    'modelCode',
    'size',
    'color',
    'colorParts',
    'materials',
    'fabrics',
    'care',
    'origin',
    'description',
    'priceAll',
  ];
}
