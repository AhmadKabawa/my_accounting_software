import 'dart:convert';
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


int _posInt(Object? value) => value is int ? value : int.parse(value.toString());
String _posText(Object? value) => value?.toString() ?? '';

/// Typed session projection used by cashier workflows. The JSON representation
/// is deliberately unchanged for the encrypted local basket and frozen request.
final class PosShiftSession {
  const PosShiftSession(this.json);
  final PosJson json;
  int get id => _posInt(json['id']);
  String get uuid => _posText(json['uuid']);
  int get terminalId => _posInt(json['pos_terminal_id']);
  String get cashierUserId => _posText(json['cashier_user_id']);
  String get status => _posText(json['status']);
  DateTime? get openedAt => DateTime.tryParse(_posText(json['opened_at']));
  int get branchId => _posInt((json['pos_terminals'] as Map)['branch_id']);
  String get terminalName => _posText((json['pos_terminals'] as Map)['name']);
  Object? operator [](String key) => json[key];
}

final class PosCurrencyAmount {
  const PosCurrencyAmount({required this.currencyId, required this.amount});
  final int currencyId;
  final String amount;
  factory PosCurrencyAmount.fromJson(PosJson json) => PosCurrencyAmount(
    currencyId: _posInt(json['currency_id']), amount: _posText(json['amount']));
}

final class PosShiftTender {
  const PosShiftTender({required this.currencyId, required this.paymentMethod, required this.amount});
  final int currencyId;
  final String paymentMethod;
  final String amount;
  factory PosShiftTender.fromJson(PosJson json) => PosShiftTender(
    currencyId: _posInt(json['currency_id']),
    paymentMethod: _posText(json['payment_method']),
    amount: _posText(json['amount']));
}

final class PosShiftSummary {
  const PosShiftSummary({required this.invoiceCount, required this.heldCount,
    required this.countRecorded, required this.sales, required this.tenders});
  final int invoiceCount;
  final int heldCount;
  final bool countRecorded;
  /// Null is meaningful: amounts remain blind until the first count.
  final List<PosCurrencyAmount>? sales;
  final List<PosShiftTender>? tenders;
  factory PosShiftSummary.fromJson(PosJson json) => PosShiftSummary(
    invoiceCount: _posInt(json['invoice_count']),
    heldCount: _posInt(json['held_count']),
    countRecorded: json['count_recorded'] == true,
    sales: json['sales'] == null ? null :
      posRows(json['sales']).map(PosCurrencyAmount.fromJson).toList(),
    tenders: json['tenders'] == null ? null :
      posRows(json['tenders']).map(PosShiftTender.fromJson).toList());
}

final class PosCashCurrency {
  const PosCashCurrency({required this.accountId, required this.currencyId});
  final int accountId;
  final int currencyId;
  factory PosCashCurrency.fromJson(PosJson json) => PosCashCurrency(
    accountId: _posInt(json['account_id']), currencyId: _posInt(json['currency_id']));
}

final class PosCashCountResult {
  const PosCashCountResult({required this.accountId, required this.currencyId,
    required this.countedAmount, required this.expectedAmount, required this.difference});
  final int accountId;
  final int currencyId;
  final String countedAmount;
  final String expectedAmount;
  final String difference;
  factory PosCashCountResult.fromJson(PosJson json) => PosCashCountResult(
    accountId: _posInt(json['account_id']), currencyId: _posInt(json['currency_id']),
    countedAmount: _posText(json['counted_amount']),
    expectedAmount: _posText(json['expected_amount']),
    difference: _posText(json['difference']));
}

final class PosHeldDraft {
  const PosHeldDraft({required this.uuid, required this.invoiceNumber, required this.updatedAt,
    required this.customerName, required this.pieceCount, required this.totalAmount,
    required this.currencyId, required this.cashier});
  final String uuid;
  final String invoiceNumber;
  final DateTime? updatedAt;
  final String? customerName;
  final String pieceCount;
  final String totalAmount;
  final int currencyId;
  final String cashier;
  Object? operator [](String key) => switch (key) {
    'uuid' => uuid, 'invoice_number' => invoiceNumber, 'updated_at' => updatedAt?.toIso8601String(),
    'customer_name' => customerName, 'piece_count' => pieceCount, 'total_amount' => totalAmount,
    'currency_id' => currencyId, 'cashier' => cashier, _ => null,
  };
  factory PosHeldDraft.fromJson(PosJson json) => PosHeldDraft(
    uuid: _posText(json['uuid']), invoiceNumber: _posText(json['invoice_number']),
    updatedAt: DateTime.tryParse(_posText(json['updated_at'])),
    customerName: json['customer_name']?.toString(),
    pieceCount: _posText(json['piece_count']), totalAmount: _posText(json['total_amount']),
    currencyId: _posInt(json['currency_id']), cashier: _posText(json['cashier']));
}

final class PosPaymentAccount {
  const PosPaymentAccount({required this.accountId, required this.currencyId,
    required this.accountName, required this.accountType});
  final int accountId;
  final int currencyId;
  final String accountName;
  final String accountType;
  Object? operator [](String key) => switch (key) {
    'account_id' => accountId, 'currency_id' => currencyId,
    'account_name' => accountName, 'account_type' => accountType, _ => null,
  };
  factory PosPaymentAccount.fromJson(PosJson json) => PosPaymentAccount(
    accountId: _posInt(json['account_id']), currencyId: _posInt(json['currency_id']),
    accountName: _posText(json['account_name']), accountType: _posText(json['account_type']));
}

final class PosPaymentTender {
  const PosPaymentTender({required this.accountId,required this.method,required this.amount,
    required this.currencyId,this.settled,this.bookRate,this.settlementRate,
    this.sourceRateAt,this.targetRateAt});
  final int accountId;
  final String method;
  final String amount;
  final int currencyId;
  final String? settled;
  final String? bookRate;
  final String? settlementRate;
  final DateTime? sourceRateAt;
  final DateTime? targetRateAt;
  Object? operator [](String key) => switch (key) {
    'account_id' => accountId, 'method' => method, 'amount' => amount,
    'currency_id' => currencyId, 'settled' => settled, 'book_rate' => bookRate,
    'settlement_rate' => settlementRate,
    'source_rate_at' => sourceRateAt?.toIso8601String(),
    'target_rate_at' => targetRateAt?.toIso8601String(), _ => null,
  };
  factory PosPaymentTender.fromJson(PosJson json) => PosPaymentTender(
    accountId: _posInt(json['account_id']), method: _posText(json['method']),
    amount: _posText(json['amount']), currencyId: _posInt(json['currency_id']),
    settled: json['settled']?.toString(), bookRate: json['book_rate']?.toString(),
    settlementRate: json['settlement_rate']?.toString(),
    sourceRateAt: DateTime.tryParse(_posText(json['source_rate_at'])),
    targetRateAt: DateTime.tryParse(_posText(json['target_rate_at'])));
}

final class PosPaymentChange {
  const PosPaymentChange({required this.accountId,required this.currencyId,
    required this.amount,required this.parentIndex});
  final int accountId;
  final int currencyId;
  final String amount;
  final int parentIndex;
  Object? operator [](String key) => switch (key) {
    'account_id' => accountId, 'currency_id' => currencyId,
    'amount' => amount, 'parent_index' => parentIndex, _ => null,
  };
  factory PosPaymentChange.fromJson(PosJson json) => PosPaymentChange(
    accountId: _posInt(json['account_id']), currencyId: _posInt(json['currency_id']),
    amount: _posText(json['amount']), parentIndex: _posInt(json['parent_index']));
}

final class PosPaymentPlan {
  const PosPaymentPlan({required this.paid, required this.tenders, this.change, required this.json});
  final String paid;
  final List<PosPaymentTender> tenders;
  final PosPaymentChange? change;
  final PosJson json;
  factory PosPaymentPlan.fromJson(PosJson json) => PosPaymentPlan(
    paid: _posText(json['paid']),
    tenders: posRows(json['tenders'] ?? const []).map(PosPaymentTender.fromJson).toList(),
    change: json['change'] is Map
      ? PosPaymentChange.fromJson(Map<String,dynamic>.from(json['change'] as Map)) : null,
    json: Map<String,dynamic>.unmodifiable(json));
}

final class PosPaymentPreview {
  const PosPaymentPreview({required this.plan, required this.total, required this.paid,
    required this.remaining, required this.tenders, this.change});
  final PosPaymentPlan plan;
  final String total;
  final String paid;
  final String remaining;
  final List<PosPaymentTender> tenders;
  final PosPaymentChange? change;
  factory PosPaymentPreview.fromJson(PosJson json) => PosPaymentPreview(
    plan: PosPaymentPlan.fromJson(Map<String,dynamic>.from(json['plan'] as Map)),
    total: _posText(json['total']), paid: _posText(json['paid']),
    remaining: _posText(json['remaining']),
    tenders: posRows(json['tenders'] ?? const []).map(PosPaymentTender.fromJson).toList(),
    change: json['change'] is Map
      ? PosPaymentChange.fromJson(Map<String,dynamic>.from(json['change'] as Map)) : null);
}

final class PosRemainingTender {
  const PosRemainingTender({required this.amount, required this.settled,
    required this.currencyId, required this.plan});
  final String amount;
  final String settled;
  final int currencyId;
  final PosPaymentPlan plan;
  factory PosRemainingTender.fromJson(PosJson json) => PosRemainingTender(
    amount: _posText(json['amount']), settled: _posText(json['settled']),
    currencyId: _posInt(json['currency_id']),
    plan: PosPaymentPlan.fromJson(Map<String,dynamic>.from(json['plan'] as Map)));
}


final class PosShiftOpenResult {
  const PosShiftOpenResult({required this.sessionId,required this.status});
  final int sessionId;
  final String status;
  factory PosShiftOpenResult.fromJson(PosJson json) => PosShiftOpenResult(
    sessionId: _posInt(json['session_id']), status: _posText(json['status']));
}

final class PosShiftCloseResult {
  const PosShiftCloseResult({required this.sessionId,required this.status,required this.counts});
  final int sessionId;
  final String status;
  final List<PosCashCountResult> counts;
  factory PosShiftCloseResult.fromJson(PosJson json) => PosShiftCloseResult(
    sessionId: _posInt(json['session_id']), status: _posText(json['status']),
    counts: posRows(json['counts'] ?? const []).map(PosCashCountResult.fromJson).toList());
}


final class PosReconciliation {
  const PosReconciliation({required this.id,required this.sessionId,required this.currencyId,
    required this.countDate,required this.expectedAmount,required this.countedAmount,
    required this.differenceAmount,required this.status,this.reason,this.reversalOfId});
  final int id;
  final int sessionId;
  final int currencyId;
  final DateTime? countDate;
  final String expectedAmount;
  final String countedAmount;
  final String differenceAmount;
  final String status;
  final String? reason;
  final int? reversalOfId;
  factory PosReconciliation.fromJson(PosJson json) => PosReconciliation(
    id: _posInt(json['id']), sessionId: _posInt(json['session_id']),
    currencyId: _posInt(json['currency_id']),
    countDate: DateTime.tryParse(_posText(json['count_date'])),
    expectedAmount: _posText(json['expected_amount']),
    countedAmount: _posText(json['counted_amount']),
    differenceAmount: _posText(json['difference_amount']),
    status: _posText(json['status']), reason: json['reason']?.toString(),
    reversalOfId: json['reversal_of_id'] == null ? null : _posInt(json['reversal_of_id']));
}


/// Immutable blind-count attempt. Retrying identical input preserves its UUID;
/// a recount is a distinct attempt and must carry a non-empty reason.
final class PosCashCountAttempt {
  PosCashCountAttempt({required this.uuid,required List<PosJson> counts,this.recountReason})
      : counts = List.unmodifiable(counts.map((row)=>Map<String,dynamic>.unmodifiable(row))),
        _fingerprint = jsonEncode(counts);
  final String uuid;
  final List<PosJson> counts;
  final String? recountReason;
  final String _fingerprint;
  bool matches(List<PosJson> value) => jsonEncode(value) == _fingerprint;
  PosCashCountAttempt retry() => this;
  PosCashCountAttempt recount({required String newUuid,required List<PosJson> counts,
    required String reason}) {
    if(newUuid==uuid || reason.trim().isEmpty) {
      throw ArgumentError('A recount requires a new UUID and a reason');
    }
    return PosCashCountAttempt(uuid:newUuid,counts:counts,recountReason:reason.trim());
  }
}
