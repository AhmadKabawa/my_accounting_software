import 'dart:math';

import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';

typedef PosJson = Map<String, dynamic>;

List<PosJson> posRows(Object? value) =>
    (value as List<dynamic>).map((v) => Map<String, dynamic>.from(v as Map)).toList();

Decimal posDecimal(Object? value) => Decimal.parse(value.toString());

String posNumber(String input) => ScanInputNormalizer.normalize(input)
    .replaceAll('٫', '.')
    .replaceAll('٬', '')
    .replaceAll(',', '');

/// Generate a random RFC 4122 UUID without platform-specific APIs.
String posUuid() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 15) | 64;
  bytes[8] = (bytes[8] & 63) | 128;
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

/// Try the raw barcode first. The secondary candidate reverses common Arabic
/// PC keyboard mappings without changing valid Arabic barcode records.
List<String> posBarcodeCandidates(String raw) {
  final normalized = ScanInputNormalizer.normalize(raw);
  const keys = <String, String>{
    'ض':'q','ص':'w','ث':'e','ق':'r','ف':'t','غ':'y','ع':'u','ه':'i','خ':'o','ح':'p',
    'ج':'[','د':']','ش':'a','س':'s','ي':'d','ب':'f','ل':'g','ا':'h','ت':'j','ن':'k','م':'l',
    'ك':';','ط':"'",'ئ':'z','ء':'x','ؤ':'c','ر':'v','ى':'n','ة':'m','و':',','ز':'.','ظ':'/','ذ':'`',
  };
  // Lam-alef is a single physical key on the standard Arabic keyboard.
  final corrected = normalized.replaceAll('لا', 'b').split('').map((c) => keys[c] ?? c).join();
  return [normalized, if (corrected != normalized) corrected];
}

final class PosVariant {
  PosVariant(this.json);
  final PosJson json;
  int get id => json['variant_id'] as int;
  int? get productId => json['product_id'] as int?;
  int get warehouse => json['warehouse_id'] as int;
  int get currency => json['currency_id'] as int;
  String? get title => json['product_name']?.toString() ??
      json['sku']?.toString();
  String get details => [json['color_name'], json['size_name'], json['sku']]
      .where((v) => v != null && v.toString().isNotEmpty).join(' · ');
  Decimal get available => posDecimal(json['available'] ?? '0');
  Money? get price => json['unit_price'] == null ? null : Money.fromRaw(json['unit_price'], currency);
}

final class PosLine {
  PosLine({required this.variant, required this.quantity, required this.discount});
  final PosVariant variant;
  final Decimal quantity;
  final Decimal discount;
  Money get total => variant.price!.times(quantity) - Money(discount, variant.currency);
  PosJson toRequest() => {'variant_id':variant.id,'warehouse_id':variant.warehouse,
    'quantity':quantity.toString(),'discount':discount.toString(),'unit_price':variant.price!.amount.toString(),
    if(variant.json['tax_rate_id']!=null)'tax_rate_id':variant.json['tax_rate_id']};
  PosJson toJson() => {'variant':variant.json,'quantity':quantity.toString(),'discount':discount.toString()};
  factory PosLine.fromJson(PosJson j) => PosLine(variant:PosVariant(Map<String,dynamic>.from(j['variant'] as Map)),
    quantity:posDecimal(j['quantity']),discount:posDecimal(j['discount']));
  PosLine change({Decimal? quantity, Decimal? discount, PosVariant? variant}) =>
      PosLine(variant:variant ?? this.variant,quantity:quantity ?? this.quantity,discount:discount ?? this.discount);
}

/// Captured request is durable and never edited once submission has started.
final class PosBasket {
  PosBasket({required this.uuid,required this.listId,required this.currency,
    this.customerId,this.customerName,this.dueDate,this.discount='0',
    this.updatedAt,this.lines=const [],this.pending,this.receipt});
  final String uuid;
  final int listId;
  final int currency;
  final int? customerId;
  final String? customerName;
  final String? dueDate;
  final String discount;
  final String? updatedAt;
  final List<PosLine> lines;
  final PosJson? pending;
  final PosJson? receipt;
  Money get estimate => Money.sum(currency,lines.map((l)=>l.total))-Money.parse(discount,currency);
  PosJson get header => {'price_list_id':listId,'currency_id':currency,
    'customer_id':customerId,'due_date':dueDate,'discount':discount,
    if(updatedAt!=null) 'expected_updated_at':updatedAt};
  List<PosJson> get items => lines.map((l)=>l.toRequest()).toList();
  PosJson toJson() => {'uuid':uuid,'list_id':listId,'currency':currency,'customer_id':customerId,
    'customer_name':customerName,'due_date':dueDate,'discount':discount,'updated_at':updatedAt,
    'lines':lines.map((l)=>l.toJson()).toList(),'pending':pending,'receipt':receipt};
  factory PosBasket.fromJson(PosJson j) => PosBasket(uuid:j['uuid'] as String,listId:j['list_id'] as int,
    currency:j['currency'] as int,customerId:j['customer_id'] as int?,customerName:j['customer_name'] as String?,
    dueDate:j['due_date'] as String?,discount:j['discount'] as String,updatedAt:j['updated_at'] as String?,
    lines:posRows(j['lines']).map(PosLine.fromJson).toList(),
    pending:j['pending'] as PosJson?,receipt:j['receipt'] as PosJson?);
  factory PosBasket.fromDraft(PosJson j) => PosBasket(
    uuid:j['uuid'] as String,listId:j['price_list_id'] as int,currency:j['currency_id'] as int,
    customerId:j['customer_id'] as int?,customerName:j['customer_name'] as String?,
    dueDate:j['due_date'] as String?,discount:j['discount'].toString(),updatedAt:j['updated_at'] as String?,
    lines:posRows(j['items']).map((line)=>PosLine(variant:PosVariant(line),
      quantity:posDecimal(line['quantity']),discount:posDecimal(line['discount']))).toList());
  PosBasket change({List<PosLine>? lines, String? discount, String? updatedAt,
    int? listId,int? currency, int? customerId,String? customerName,String? dueDate,
    bool clearCustomer=false,PosJson? pending,bool clearPending=false,PosJson? receipt}) => PosBasket(
    uuid:uuid,listId:listId??this.listId,currency:currency??this.currency,
    customerId:clearCustomer?null:customerId??this.customerId,
    customerName:clearCustomer?null:customerName??this.customerName,
    dueDate:clearCustomer?null:dueDate??this.dueDate,discount:discount??this.discount,
    updatedAt:updatedAt??this.updatedAt,lines:lines??this.lines,
    pending:clearPending?null:pending??this.pending,receipt:receipt??this.receipt);
}

/// A failed scan must not poison the serial queue or reorder subsequent scans.
final class PosScanQueue {
  Future<void> _tail = Future<void>.value();
  Future<void> add(Future<void> Function() task) {
    final result = _tail.then((_) => task());
    _tail = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }
  Future<void> get drained => _tail;
}
