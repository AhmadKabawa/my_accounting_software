import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice.dart';
class PurchaseInvoiceModel {
 const PurchaseInvoiceModel(this.invoice); final PurchaseInvoice invoice;
 factory PurchaseInvoiceModel.fromJson(Map<String,dynamic> json,{required int baseCurrencyId}) {
  final id=_int(json['id']), supplierId=_int(json['supplier_id']), branchId=_int(json['branch_id']), currencyId=_int(json['currency_id']);
  if(id==null||supplierId==null||branchId==null||currencyId==null) throw const FormatException('Invalid purchase invoice identity');
  final supplier=_map(json['supplier']); final raw=json['purchase_invoice_items'];
  final items=raw is List?raw.whereType<Map<String,dynamic>>().map((r)=>_item(r,currencyId)).toList(growable:false):const <PurchaseInvoiceItem>[];
  return PurchaseInvoiceModel(PurchaseInvoice(id:id,supplierId:supplierId,branchId:branchId,currencyId:currencyId,baseCurrencyId:baseCurrencyId,exchangeRate:Decimal.parse('${json['exchange_rate']??'1'}'),invoiceDate:DateTime.parse('${json['invoice_date']}'),dueDate:DateTime.tryParse('${json['due_date']??''}'),invoiceNumber:json['invoice_number'] as String?,supplierName:supplier?['company_name'] as String?,notes:json['notes'] as String?,postedAt:DateTime.tryParse('${json['posted_at']??''}'),status:_status('${json['doc_status']??'DRAFT'}'),paymentStatus:_paymentStatus('${json['payment_status']??'UNPAID'}'),subtotal:Money.fromRaw(json['subtotal']??'0',currencyId),discount:Money.fromRaw(json['discount']??'0',currencyId),tax:Money.fromRaw(json['tax']??'0',currencyId),total:Money.fromRaw(json['total_amount']??'0',currencyId),totalBase:Money.fromRaw(json['total_base']??'0',baseCurrencyId),items:items));
 }
 static PurchaseInvoiceItem _item(Map<String,dynamic> j,int currencyId){final id=_int(j['id']),variantId=_int(j['variant_id']),warehouseId=_int(j['warehouse_id']);if(id==null||variantId==null||warehouseId==null)throw const FormatException('Invalid purchase invoice item identity');final v=_map(j['variant']);return PurchaseInvoiceItem(id:id,variantId:variantId,warehouseId:warehouseId,quantity:Decimal.parse('${j['quantity']}'),unitCost:Money.fromRaw(j['unit_cost'],currencyId),discount:Money.fromRaw(j['discount']??'0',currencyId),tax:Money.fromRaw(j['tax_amount']??'0',currencyId),totalCost:Money.fromRaw(j['total_cost'],currencyId),variantLabel:v?['variant_name'] as String?,sku:v?['sku'] as String?,notes:j['notes'] as String?);}
 static PurchaseInvoiceStatus _status(String v)=>switch(v){'DRAFT'=>PurchaseInvoiceStatus.draft,'POSTED'=>PurchaseInvoiceStatus.posted,'CANCELLED'=>PurchaseInvoiceStatus.cancelled,_=>throw FormatException('Unknown purchase invoice status: $v')};
 static PurchaseInvoicePaymentStatus _paymentStatus(String v)=>switch(v){'UNPAID'=>PurchaseInvoicePaymentStatus.unpaid,'PARTIAL'=>PurchaseInvoicePaymentStatus.partial,'PAID'=>PurchaseInvoicePaymentStatus.paid,_=>throw FormatException('Unknown payment status: $v')};
 static int? _int(Object? v)=>v is int?v:int.tryParse('$v'); static Map<String,dynamic>? _map(Object? v)=>v is Map<String,dynamic>?v:null;
}
