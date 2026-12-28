import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';

enum AccountType {
  asset,
  liability,
  equity,
  revenue,
  expense;

  NormalBalance get defaultBalance =>
      this == asset || this == expense
      ? NormalBalance.debit
      : NormalBalance.credit;
}

enum NormalBalance { debit, credit }

class GlAccount extends Equatable {
  const GlAccount({
    required this.id,
    required this.code,
    required this.name,
    required this.type,
    required this.normalBalance,
    required this.postable,
    required this.system,
    required this.active,
    this.parentId,
    this.updatedAt,
  });

  final int id;
  final int? parentId;
  final String code;
  final String name;
  final AccountType type;
  final NormalBalance normalBalance;
  final bool postable;
  final bool system;
  final bool active;
  final String? updatedAt;

  @override
  List<Object?> get props => [
    id, parentId, code, name, type, normalBalance, postable, system, active, updatedAt,
  ];
}

class AccountDraft extends Equatable {
  const AccountDraft({
    this.parentId,
    required this.code,
    required this.name,
    required this.type,
    required this.normalBalance,
    required this.postable,
    required this.active,
  });

  final int? parentId;
  final String code;
  final String name;
  final AccountType type;
  final NormalBalance normalBalance;
  final bool postable;
  final bool active;

  bool get valid =>
      code.trim().isNotEmpty &&
      code.trim().length <= 30 &&
      name.trim().isNotEmpty &&
      name.trim().length <= 200;

  @override
  List<Object?> get props => [
    parentId, code.trim(), name.trim(), type, normalBalance, postable, active,
  ];
}

class AccountBalance {
  const AccountBalance(this.accountId, this.debit, this.credit, this.balance);

  final int accountId;
  final Decimal debit;
  final Decimal credit;
  final Decimal balance;

  bool get hasMovement => debit > Decimal.zero || credit > Decimal.zero;
}

class AccountMapping extends Equatable {
  const AccountMapping(this.key, this.branchId, this.accountId, {this.updatedAt});

  final String key;
  final int? branchId;
  final int accountId;
  final String? updatedAt;

  @override
  List<Object?> get props => [key, branchId, accountId, updatedAt];
}

const knownMappingKeys = [
  'AP_SUPPLIERS',
  'AR_CUSTOMERS',
  'CASH_OVER',
  'CASH_SHORT',
  'COGS',
  'CUSTOMER_ADVANCES',
  'EMPLOYEE_ADVANCES',
  'FX_GAIN',
  'FX_LOSS',
  'INVENTORY',
  'INVENTORY_ADJUSTMENT',
  'INVENTORY_IN_TRANSIT',
  'OPENING_BALANCE_EQUITY',
  'OWNER_CAPITAL',
  'OWNER_DRAWINGS',
  'RETAINED_EARNINGS',
  'ROUNDING_DIFF',
  'SALARIES_PAYABLE',
  'SALES_DISCOUNT',
  'SALES_RETURNS',
  'SALES_REVENUE',
  'SUPPLIER_ADVANCES',
  'TAX_INPUT',
  'TAX_OUTPUT',
];

class AccountCounts {
  const AccountCounts(this.total, this.active, this.postable);
  final int? total;
  final int? active;
  final int? postable;
}

class AccountingSnapshot {
  const AccountingSnapshot({
    required this.accounts,
    required this.mappings,
    required this.balances,
    required this.baseCurrency,
    this.counts,
    this.accountsFailure,
    this.mappingsFailure,
    this.balancesFailure,
    this.currencyFailure,
  });

  final List<GlAccount> accounts;
  final List<AccountMapping> mappings;
  final Map<int, AccountBalance> balances;
  final CurrencyDisplay? baseCurrency;
  final AccountCounts? counts;
  final Failure? accountsFailure;
  final Failure? mappingsFailure;
  final Failure? balancesFailure;
  final Failure? currencyFailure;

  GlAccount? account(int? id) {
    for (final account in accounts) {
      if (account.id == id) return account;
    }
    return null;
  }

  List<String> get mappingKeys =>
      {...knownMappingKeys, ...mappings.map((row) => row.key)}.toList()..sort();

  AccountMapping? globalMapping(String key) {
    for (final row in mappings) {
      if (row.key == key && row.branchId == null) return row;
    }
    return null;
  }

  List<String> get missingKeys =>
      mappingKeys.where((key) => globalMapping(key) == null).toList();

  List<GlAccount> get postingAccounts =>
      accounts.where((row) => row.active && row.postable).toList();
}
