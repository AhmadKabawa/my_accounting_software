import 'package:accounting_software/app/core/foundation/money/money.dart';

typedef CollectionJson = Map<String, dynamic>;

List<CollectionJson> _rows(Object? value) =>
    (value as List).map((v) => Map<String, dynamic>.from(v as Map)).toList();

final class CollectionChoice {
  const CollectionChoice(this.id, this.name);
  factory CollectionChoice.fromJson(CollectionJson json) =>
      CollectionChoice(json['id'] as int, json['name'] as String);
  final int id;
  final String name;
}

final class CollectionCustomerPage {
  CollectionCustomerPage.fromJson(CollectionJson json)
      : sessionId = json['session_id'] as int,
        branchId = json['branch_id'] as int,
        rows = List.unmodifiable(_rows(json['rows']).map(CollectionChoice.fromJson)),
        hasMore = json['has_more'] as bool;
  final int sessionId, branchId;
  final List<CollectionChoice> rows;
  final bool hasMore;
}

final class CollectionCurrency {
  CollectionCurrency.fromJson(CollectionJson json)
      : debt = Money.fromRaw(json['amount'], json['currency_id'] as int),
        code = json['currency_code'] as String,
        decimals = json['decimal_places'] as int,
        accounts = List.unmodifiable(_rows(json['accounts']).map(CollectionChoice.fromJson));
  final Money debt;
  final String code;
  final int decimals;
  final List<CollectionChoice> accounts;
  int get id => debt.currencyId;
}

final class CollectionContext {
  CollectionContext.fromJson(CollectionJson json)
      : sessionId = json['session_id'] as int,
        branchId = json['branch_id'] as int,
        customer = CollectionChoice(json['customer_id'] as int, json['customer_name'] as String),
        currencies = List.unmodifiable(_rows(json['currencies']).map(CollectionCurrency.fromJson));
  final int sessionId, branchId;
  final CollectionChoice customer;
  final List<CollectionCurrency> currencies;
}

final class CollectionRequest {
  const CollectionRequest({
    required this.id,
    required this.session,
    required this.customer,
    required this.account,
    required this.amount,
  });
  factory CollectionRequest.fromJson(CollectionJson json) => CollectionRequest(
    id: json['request_id'] as String,
    session: json['session_id'] as int,
    customer: json['customer_id'] as int,
    account: json['account_id'] as int,
    amount: Money.parse(json['amount'] as String, json['currency_id'] as int),
  );
  final String id;
  final int session, customer, account;
  final Money amount;
  CollectionJson toJson() => {
    'request_id': id,
    'session_id': session,
    'customer_id': customer,
    'account_id': account,
    'currency_id': amount.currencyId,
    'amount': amount.toPlainString(),
  };
}

enum CollectionStatus { notFound, posted, reversed, cancelled, unknown }

final class CollectionAllocation {
  CollectionAllocation.fromJson(CollectionJson json, int currency)
      : invoice = json['invoice_number'].toString(),
        amount = Money.fromRaw(json['amount'], currency);
  final String invoice;
  final Money amount;
}

final class CollectionReceipt {
  CollectionReceipt.fromJson(CollectionJson json)
      : payment = json['payment_id'] as int,
        session = json['session_id'] as int,
        branch = json['branch_id'] as int,
        customer = json['customer_id'] as int,
        account = json['account_id'] as int,
        reference = json['reference'] as String,
        customerName = json['customer_name'] as String,
        terminal = json['terminal_name'] as String,
        amount = Money.fromRaw(json['amount'], json['currency_id'] as int),
        currencyCode = json['currency_code'] as String,
        decimals = json['decimal_places'] as int,
        date = DateTime.parse(json['payment_date'] as String),
        allocations = List.unmodifiable(_rows(json['allocations']).map(
          (v) => CollectionAllocation.fromJson(v, json['currency_id'] as int)));
  final int payment, session, branch, customer, account, decimals;
  final String reference, customerName, terminal, currencyCode;
  final DateTime date;
  final Money amount;
  final List<CollectionAllocation> allocations;
}

final class CollectionReply {
  CollectionReply.fromJson(CollectionJson json)
      : id = json['request_id'] as String,
        status = switch (json['status']) {
          'NOT_FOUND' => CollectionStatus.notFound,
          'POSTED' => CollectionStatus.posted,
          'REVERSED' => CollectionStatus.reversed,
          'CANCELLED' => CollectionStatus.cancelled,
          _ => CollectionStatus.unknown,
        },
        receipt = json['status'] == 'POSTED' || json['status'] == 'REVERSED'
            ? CollectionReceipt.fromJson(json)
            : null,
        branch = json['branch_id'] as int?,
        session = json['session_id'] as int?;
  final String id;
  final CollectionStatus status;
  final CollectionReceipt? receipt;
  final int? branch, session;
  bool get terminal => status == CollectionStatus.posted ||
      status == CollectionStatus.reversed || status == CollectionStatus.cancelled;
}

abstract interface class PosCollectionGateway {
  Future<CollectionCustomerPage> collectionCustomers(int session, String query, int offset);
  Future<CollectionContext> collectionContext(int session, int customer);
  Future<CollectionReply> collectionPost(CollectionRequest request);
  Future<CollectionReply> collectionStatus(String id);
  Future<CollectionReply> collectionCancel(CollectionRequest request);
}
