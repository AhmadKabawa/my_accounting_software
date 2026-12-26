import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';

enum ExpensePayeeKind { none, supplier, employee, any }

class ExpenseOption {
  const ExpenseOption(
    this.id,
    this.name, {
    this.currencyId,
    this.active = true,
    this.cash = false,
    this.payeeKind,
    this.defaultAccountId,
    this.supplier = false,
    this.employee = false,
    this.customer = false,
  });
  final int id;
  final String name;
  final int? currencyId;
  final bool active;
  final bool cash, supplier, employee, customer;
  final ExpensePayeeKind? payeeKind;
  final int? defaultAccountId;
}

class ExpenseCurrency {
  const ExpenseCurrency(this.id, this.code, this.scale);
  final int id, scale;
  final String code;
  CurrencyDisplay get display =>
      CurrencyDisplay(currencyId: id, decimalPlaces: scale, label: code);
}

class ExpenseLookups {
  const ExpenseLookups(
    this.categories,
    this.accounts,
    this.parties,
    this.currencies,
  );
  final List<ExpenseOption> categories, accounts, parties;
  final List<ExpenseCurrency> currencies;
  ExpenseOption? category(int? id) =>
      categories.where((item) => item.id == id).firstOrNull;

  int? accountDefault(int? categoryId, int? lastCashAccount) {
    final active = accounts.where((account) => account.active).toList();
    final explicit = category(categoryId)?.defaultAccountId;
    if (active.any((account) => account.id == explicit)) return explicit;
    final cash = active.where((account) => account.cash).toList()
      ..sort((a, b) => a.id.compareTo(b.id));
    if (cash.any((account) => account.id == lastCashAccount))
      return lastCashAccount;
    return cash.firstOrNull?.id;
  }

  Iterable<ExpenseOption> eligiblePayees(ExpensePayeeKind? kind) =>
      parties.where(
        (party) =>
            party.active &&
            switch (kind) {
              ExpensePayeeKind.none => false,
              ExpensePayeeKind.supplier => party.supplier,
              ExpensePayeeKind.employee => party.employee,
              ExpensePayeeKind.any => true,
              null => !party.customer || party.supplier || party.employee,
            },
      );

  ExpenseCurrency? currency(int? id) =>
      currencies.where((c) => c.id == id).firstOrNull;
}

class Expense {
  const Expense({
    required this.id,
    required this.branchId,
    required this.categoryId,
    required this.accountId,
    required this.money,
    required this.currency,
    required this.date,
    required this.status,
    required this.category,
    required this.account,
    this.payeeId,
    this.payee,
    this.reference,
    this.notes,
    this.receipt,
    this.reviewed = false,
    this.reversal = false,
    this.quote,
    this.reviewedAt,
    this.reviewNote,
  });
  final int id, branchId, categoryId, accountId;
  final int? payeeId;
  final Money money;
  final ExpenseCurrency currency;
  final DateTime date;
  final String status, category, account;
  final String? payee, reference, notes, receipt, quote, reviewNote;
  final DateTime? reviewedAt;
  final bool reviewed, reversal;
  bool get draft => status == 'DRAFT';
  bool get posted => status == 'POSTED';
  bool get canAttach => posted && !reviewed && !reversal;
}

class ExpenseQuote {
  const ExpenseQuote({
    required this.baseCurrencyId,
    required this.quote,
    required this.multiplier,
  });
  final int baseCurrencyId;
  final String quote, multiplier;
}

class ExpenseDraft {
  const ExpenseDraft({
    required this.branchId,
    required this.categoryId,
    required this.accountId,
    required this.amount,
    required this.date,
    required this.rate,
    this.payeeId,
    this.reference,
    this.notes,
  });
  final int branchId, categoryId, accountId;
  final int? payeeId;
  final Money amount;
  final DateTime date;
  final ExpenseQuote rate;
  final String? reference, notes;

  Map<String, Object?> get fields => {
    'branch_id': branchId,
    'expense_category_id': categoryId,
    'financial_account_id': accountId,
    'payee_party_id': payeeId,
    'reference_number': reference,
    'amount': amount.toPlainString(),
    'currency_id': amount.currencyId,
    'exchange_rate': rate.multiplier,
    'expense_date': date.toUtc().toIso8601String(),
    'notes': notes,
  };
}

enum ExpenseSort { date, reference, amount, status }

class ExpenseQuery extends Equatable implements PagedQuery<ExpenseQuery> {
  const ExpenseQuery({
    this.search = '',
    this.page = 1,
    this.pageSize = 25,
    this.categoryId,
    this.accountId,
    this.status,
    this.unreviewed = false,
    this.date,
    this.dateThrough,
    this.ascending = false,
    this.sort = ExpenseSort.date,
  });
  @override
  final String search;
  @override
  final int page, pageSize;
  final int? categoryId, accountId;
  final String? status;
  final bool unreviewed;
  final DateTime? date, dateThrough;
  final bool ascending;
  final ExpenseSort sort;

  ExpenseQuery copyWith({
    String? search,
    int? page,
    int? pageSize,
    int? categoryId,
    int? accountId,
    String? status,
    bool? unreviewed,
    DateTime? date,
    DateTime? dateThrough,
    bool? ascending,
    ExpenseSort? sort,
    bool clearCategory = false,
    bool clearAccount = false,
    bool clearStatus = false,
    bool clearDate = false,
  }) => ExpenseQuery(
    search: search ?? this.search,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
    categoryId: clearCategory ? null : categoryId ?? this.categoryId,
    accountId: clearAccount ? null : accountId ?? this.accountId,
    status: clearStatus ? null : status ?? this.status,
    unreviewed: unreviewed ?? this.unreviewed,
    date: clearDate ? null : date ?? this.date,
    dateThrough: clearDate ? null : dateThrough ?? this.dateThrough,
    ascending: ascending ?? this.ascending,
    sort: sort ?? this.sort,
  );
  @override
  bool get hasActiveFilters =>
      search.isNotEmpty ||
      categoryId != null ||
      accountId != null ||
      status != null ||
      unreviewed ||
      date != null ||
      dateThrough != null;
  @override
  ExpenseQuery withSearch(String value) => copyWith(search: value, page: 1);
  @override
  ExpenseQuery withPage(int value) => copyWith(page: value);
  @override
  ExpenseQuery cleared() =>
      ExpenseQuery(pageSize: pageSize, ascending: ascending);
  @override
  List<Object?> get props => [
    search,
    page,
    pageSize,
    categoryId,
    accountId,
    status,
    unreviewed,
    date,
    dateThrough,
    ascending,
    sort,
  ];
}
