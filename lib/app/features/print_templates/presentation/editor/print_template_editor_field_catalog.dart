import 'package:accounting_software/app/core/platform/print/print.dart';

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

  static const types = <String, PrintFieldType>{
    'sku': PrintFieldType.text,
    'barcode': PrintFieldType.barcode,
    'productName': PrintFieldType.text,
    'price': PrintFieldType.money,
    'brand': PrintFieldType.text,
    'modelCode': PrintFieldType.text,
    'size': PrintFieldType.text,
    'color': PrintFieldType.text,
    'colorParts': PrintFieldType.list,
    'materials': PrintFieldType.list,
    'fabrics': PrintFieldType.list,
    'care': PrintFieldType.list,
    'origin': PrintFieldType.text,
    'description': PrintFieldType.text,
    'priceAll': PrintFieldType.list,
  };
}
