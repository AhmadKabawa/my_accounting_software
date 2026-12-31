import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/localization/keys/product_print_keys.dart';

/// Field IDs supported by the product-print data contract.
/// Kept in sync with ProductPrintFields.registry by a focused contract test.
abstract final class PrintTemplateEditorFieldCatalog {
  static AppKey label(String id) => switch (id) {
    printBrandLogoFieldId => ProductPrintKeys.brandLogo,
    'sku' => ProductPrintKeys.sku,
    'barcode' => ProductPrintKeys.barcode,
    'productName' => ProductPrintKeys.productName,
    'previousPrice' => ProductPrintKeys.previousPrice,
    'price' => ProductPrintKeys.price,
    'brand' => ProductPrintKeys.brand,
    'modelCode' => ProductPrintKeys.modelCode,
    'size' => ProductPrintKeys.size,
    'color' => ProductPrintKeys.color,
    'colorParts' => ProductPrintKeys.colorParts,
    'materials' => ProductPrintKeys.materials,
    'fabrics' => ProductPrintKeys.fabrics,
    'care' => ProductPrintKeys.care,
    'origin' => ProductPrintKeys.origin,
    'description' => ProductPrintKeys.description,
    'priceAll' => ProductPrintKeys.priceAll,
    _ => ProductPrintKeys.productName,
  };

  static const ids = <String>[
    printBrandLogoFieldId,
    'sku',
    'barcode',
    'productName',
    'previousPrice',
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
    'previousPrice': PrintFieldType.money,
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
    printBrandLogoFieldId: PrintFieldType.image,
  };
}
