import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';

enum TransferStatus {
  draft('DRAFT'),
  posted('POSTED'),
  cancelled('CANCELLED'),
  reversed('REVERSED');

  const TransferStatus(this.code);
  final String code;

  static TransferStatus parse(String code) =>
      values.firstWhere((status) => status.code == code);
}

enum TransferSort { date, sent }

class TransferQuery extends Equatable implements PagedQuery<TransferQuery> {
  const TransferQuery({
    this.search = '',
    this.page = 1,
    this.pageSize = 25,
    this.status,
    this.fromAccount,
    this.toAccount,
    this.start,
    this.end,
    this.sort = TransferSort.date,
    this.ascending = false,
  });

  @override
  final String search;
  @override
  final int page, pageSize;
  final TransferStatus? status;
  final int? fromAccount, toAccount;
  final DateTime? start, end;
  final TransferSort sort;
  final bool ascending;

  TransferQuery copyWith({
    String? search,
    int? page,
    int? pageSize,
    TransferStatus? status,
    bool clearStatus = false,
    int? fromAccount,
    bool clearFrom = false,
    int? toAccount,
    bool clearTo = false,
    DateTime? start,
    DateTime? end,
    bool clearDates = false,
    TransferSort? sort,
    bool? ascending,
  }) => TransferQuery(
    search: search ?? this.search,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
    status: clearStatus ? null : status ?? this.status,
    fromAccount: clearFrom ? null : fromAccount ?? this.fromAccount,
    toAccount: clearTo ? null : toAccount ?? this.toAccount,
    start: clearDates ? null : start ?? this.start,
    end: clearDates ? null : end ?? this.end,
    sort: sort ?? this.sort,
    ascending: ascending ?? this.ascending,
  );

  @override
  bool get hasActiveFilters =>
      search.trim().isNotEmpty || status != null || fromAccount != null ||
      toAccount != null || start != null || end != null;

  @override
  TransferQuery withSearch(String value) => copyWith(search: value, page: 1);
  @override
  TransferQuery withPage(int value) => copyWith(page: value);
  @override
  TransferQuery cleared() => TransferQuery(
    pageSize: pageSize,
    sort: sort,
    ascending: ascending,
  );

  @override
  List<Object?> get props =>
      [search, page, pageSize, status, fromAccount, toAccount, start, end, sort, ascending];
}

class TransferAccount extends Equatable {
  const TransferAccount({
    required this.id,
    required this.name,
    required this.currencyId,
    required this.currencyCode,
    required this.decimalPlaces,
    required this.active,
    required this.branchId,
    required this.glAccountId,
    this.balance,
  });

  final int id, currencyId, decimalPlaces;
  final int? branchId, glAccountId;
  final String name, currencyCode;
  final bool active;
  final Money? balance;

  @override
  List<Object?> get props => [
    id, name, currencyId, currencyCode, decimalPlaces, active, branchId, glAccountId, balance,
  ];
}

class TransferLeg extends Equatable {
  const TransferLeg(this.accountId, this.amount, this.account);
  final int accountId;
  final Decimal amount;
  final TransferAccount? account;

  /// A masked account may mask its currency; never infer it from the other leg.
  Money? get money {
    final currency = account?.currencyId;
    return currency == null ? null : Money(amount, currency);
  }

  @override
  List<Object?> get props => [accountId, amount, account];
}

class MoneyTransfer extends Equatable {
  const MoneyTransfer({
    required this.id,
    required this.from,
    required this.to,
    required this.date,
    required this.status,
    required this.updatedAt,
    this.uuid,
    this.exchangeRate,
    this.partyId,
    this.partyName,
    this.notes,
    this.reversalOfId,
  });

  final int id;
  final TransferLeg from, to;
  final DateTime date;
  final TransferStatus status;
  final String updatedAt;
  final String? uuid;
  final Decimal? exchangeRate;
  final int? partyId, reversalOfId;
  final String? partyName, notes;

  @override
  List<Object?> get props => [
    id, from, to, date, status, updatedAt, uuid, exchangeRate,
    partyId, partyName, notes, reversalOfId,
  ];
}
