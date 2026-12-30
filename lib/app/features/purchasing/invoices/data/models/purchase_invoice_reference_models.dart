import 'package:accounting_software/app/core/foundation/product_line/product_image_url_resolver.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_reference_data.dart';

abstract final class PurchaseInvoiceReferenceModels {
  static PurchaseSupplierOption supplier(Map<String, Object?> row) {
    final party = row['party'] as Map<String, Object?>?;
    final name = (row['company_name'] as String?)?.trim();
    final partyName = party?['name'] as String?;
    final code = row['supplier_code'] as String?;
    final id = _id(row['id']);
    return PurchaseSupplierOption(
      id: id,
      partyId: _id(row['party_id']),
      name: name == null || name.isEmpty ? partyName ?? code ?? '$id' : name,
      defaultCurrencyId: _optionalId(row['default_currency_id']),
      paymentTermsDays: _int(row['payment_terms_days']),
    );
  }

  static PurchaseProductOption product(Map<String, Object?> row) =>
      PurchaseProductOption(
        id: _id(row['id']),
        name: row['name'] as String,
        modelCode: row['model_code'] as String?,
        brandId: _optionalId(row['brand_id']),
        productTypeId: _optionalId(row['product_type_id']),
        imageUrl: _primaryImage(row['product_images']),
      );

  static String? _primaryImage(Object? images) {
    if (images is! List) return null;
    for (final image in images.whereType<Map<String, Object?>>()) {
      if (image['is_primary'] != true) continue;
      final url = ProductImageUrlResolver.resolve(image['image_url']);
      if (url != null) return url;
    }
    return null;
  }

  static PurchaseFilterOption filterOption(Map<String, Object?> row) =>
      PurchaseFilterOption(_id(row['id']), row['name'] as String);

  static PurchaseVariantOption variant(Map<String, Object?> row) =>
      PurchaseVariantOption(
        id: _id(row['variant_id']),
        productId: _id(row['product_id']),
        sku: row['sku'] as String,
        name: row['variant_name'] as String?,
        colorId: _optionalId(row['product_color_id']),
        colorName: row['color_name'] as String?,
        sizeId: _optionalId(row['size_id']),
        sizeName: row['size_name'] as String?,
      );

  static PurchaseCurrencyOption currency(Map<String, Object?> row) =>
      PurchaseCurrencyOption(
        id: _id(row['id']),
        code: row['code'] as String,
        name: row['name'] as String,
        symbol: row['symbol'] as String?,
        isBase: row['is_base'] as bool,
        rounding: MoneyRounding.fromCurrencyRow(
          decimalPlaces: _requiredInt(row['decimal_places']),
          roundingIncrement: row['rounding_increment'],
          roundingMethod: row['rounding_method'] as String,
        ),
      );

  static PurchaseWarehouseOption warehouse(Map<String, Object?> row) =>
      PurchaseWarehouseOption(
        id: _id(row['id']),
        code: row['code'] as String,
        name: row['name'] as String,
        type: row['warehouse_type'] as String,
        branchId: _optionalId(row['branch_id']),
      );

  static PurchaseAccountOption account(Map<String, Object?> row) =>
      PurchaseAccountOption(
        id: _id(row['id']),
        name: row['name'] as String,
        currencyId: _id(row['currency_id']),
        type: row['type'] as String,
        branchId: _optionalId(row['branch_id']),
        glAccountId: _optionalId(row['gl_account_id']),
      );

  static int barcodeVariantId(Map<String, Object?> row) =>
      _id(row['variant_id']);

  static int _id(Object? value) {
    final result = _int(value);
    if (result == null || result <= 0) {
      throw const FormatException('Missing lookup identity');
    }
    return result;
  }

  static int? _optionalId(Object? value) => value == null ? null : _id(value);

  static int _requiredInt(Object? value) {
    final result = _int(value);
    if (result == null) throw const FormatException('Missing integer');
    return result;
  }

  static int? _int(Object? value) {
    if (value == null) return null;
    final result = value is int ? value : int.tryParse('$value');
    if (result == null) throw const FormatException('Invalid integer');
    return result;
  }
}
