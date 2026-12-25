import 'package:accounting_software/app/core/network/api_end_points.dart';

abstract final class PurchaseInvoiceReferenceEndpoints {
  static const suppliers = AppEndpoint('/rest/v1/suppliers');
  static const products = AppEndpoint('/rest/v1/products');
  static const brands = AppEndpoint('/rest/v1/brands');
  static const productTypes = AppEndpoint('/rest/v1/product_types');
  static const variants = AppEndpoint('/rest/v1/v_variant_attributes');
  static const barcodes = AppEndpoint('/rest/v1/barcodes');
  static const currencies = AppEndpoint('/rest/v1/currencies');
  static const warehouses = AppEndpoint('/rest/v1/warehouses');
  static const accounts = AppEndpoint('/rest/v1/financial_accounts');

  static const supplierSelect =
      'id,party_id,company_name,supplier_code,default_currency_id,'
      'payment_terms_days,party:parties(name)';
  static const variantSelect =
      'variant_id,product_id,sku,variant_name,size_id,size_name,'
      'product_color_id,color_name';
  static const currencySelect =
      'id,code,name,symbol,is_base,decimal_places,'
      'rounding_increment,rounding_method';
}
