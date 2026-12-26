import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding_method.dart';

typedef PayrollTerms = ({Money amount, int dueDay});
typedef PayrollAccrual = ({
  int id,
  DateTime due,
  Money amount,
  Money remaining,
});
typedef PayrollAdvance = ({
  int id,
  int employee,
  DateTime date,
  Money remaining,
});
typedef PayrollAccount = ({int id, int currency, String name, bool isCash});
typedef PayrollCurrencyTotals = ({
  Money accrued,
  Money paid,
  Money outstanding,
});

class PayrollEmployee {
  PayrollEmployee.fromJson(Map<String, dynamic> json)
    : id = json['id'] as int,
      name = json['name'] as String,
      active = json['active'] as bool,
      terms = _terms(json),
      accrual = _accrual(json['accrual'] as Map<String, dynamic>?),
      paid = _paid(json);

  final int id;
  final String name;
  final bool active;
  final PayrollTerms? terms;
  final PayrollAccrual? accrual;
  final Money? paid;

  static Money? _paid(Map<String, dynamic> json) {
    final accrual = json['accrual'] as Map<String, dynamic>?;
    if (accrual == null || accrual['paid'] == null) return null;
    return Money.fromRaw(accrual['paid'], accrual['currency_id'] as int);
  }

  static PayrollTerms? _terms(Map<String, dynamic> json) {
    final currency = json['currency_id'] as int?;
    final day = json['due_day'] as int?;
    if (currency == null || day == null) return null;
    return (amount: Money.fromRaw(json['amount'], currency), dueDay: day);
  }

  static PayrollAccrual? _accrual(Map<String, dynamic>? json) {
    if (json == null) return null;
    final currency = json['currency_id'] as int;
    return (
      id: json['id'] as int,
      due: DateTime.parse(json['due_on'] as String),
      amount: Money.fromRaw(json['amount'], currency),
      remaining: Money.fromRaw(json['remaining'], currency),
    );
  }
}

class PayrollData {
  PayrollData.fromJson(Map<String, dynamic> json)
    : month = DateTime.parse(json['month'] as String),
      today = DateTime.parse(json['business_date'] as String),
      employeeCount = json['employee_count'] as int?,
      accrualCount = json['accrual_count'] as int?,
      outstandingCount = json['outstanding_count'] as int?,
      currencyTotals = [
        for (final row
            in (json['currency_totals'] as List? ?? const [])
                .cast<Map<String, dynamic>>())
          (
            accrued: Money.fromRaw(row['accrued'], row['currency_id'] as int),
            paid: Money.fromRaw(row['paid'], row['currency_id'] as int),
            outstanding: Money.fromRaw(
              row['outstanding'],
              row['currency_id'] as int,
            ),
          ),
      ],
      employees = _rows(
        json,
        'employees',
      ).map(PayrollEmployee.fromJson).toList(),
      advances = [
        for (final row in _rows(json, 'advances'))
          (
            id: row['id'] as int,
            employee: row['employee_id'] as int,
            date: DateTime.parse(row['date'] as String),
            remaining: Money.fromRaw(
              row['remaining'],
              row['currency_id'] as int,
            ),
          ),
      ],
      accounts = [
        for (final row in _rows(json, 'accounts'))
          (
            id: row['id'] as int,
            currency: row['currency_id'] as int,
            name: row['name'] as String,
            isCash: row['type'] == 'CASH',
          ),
      ],
      activeCurrencies = {
        for (final row in _rows(json, 'currencies'))
          if (row['active'] == true) row['id'] as int,
      },
      currencies = {
        for (final row in _rows(json, 'currencies'))
          row['id'] as int: CurrencyDisplay(
            currencyId: row['id'] as int,
            label: row['code'] as String,
            decimalPlaces: row['decimal_places'] as int,
            roundingMethod: MoneyRoundingMethod.fromCode(
              row['rounding_method'] as String,
            ),
          ),
      };

  static List<Map<String, dynamic>> _rows(
    Map<String, dynamic> json,
    String key,
  ) => (json[key] as List).cast<Map<String, dynamic>>();

  final DateTime month, today;
  final int? employeeCount, accrualCount, outstandingCount;
  final List<PayrollCurrencyTotals> currencyTotals;

  PayrollAccount? defaultCash(int? currency) =>
      accounts
          .where((row) => row.isCash && row.currency == currency)
          .firstOrNull ??
      accounts.where((row) => row.isCash).firstOrNull ??
      (accounts.length == 1 ? accounts.single : null);

  final List<PayrollEmployee> employees;
  final List<PayrollAdvance> advances;
  final List<PayrollAccount> accounts;
  final Set<int> activeCurrencies;
  final Map<int, CurrencyDisplay> currencies;
}
