import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding_method.dart';

typedef ExpenseLookup = ({int id, String label, int? currencyId});

class DeferredExpense {
  DeferredExpense.fromJson(Map<String, dynamic> json)
    : id = json['id'] as int,
      name = json['notes'] as String,
      category = json['category'] as String?,
      date = DateTime.parse(json['expense_date'] as String),
      amount = Money.fromRaw(json['amount'], json['currency_id'] as int),
      remaining = Money.fromRaw(json['remaining'], json['currency_id'] as int);

  final int id;
  final String name;
  final String? category;
  final DateTime date;
  final Money amount;
  final Money remaining;
}

class DeferredExpenseBatch {
  DeferredExpenseBatch.fromJson(Map<String, dynamic> json)
    : businessDate = DateTime.parse(json['business_date'] as String),
      exactCount = json['exact_count'] as int?,
      openCount = json['open_count'] as int?,
      settledCount = json['settled_count'] as int?,
      documents = _rows(json, 'documents')
          .take(
            json['exact_count'] == null
                ? pageSize
                : _rows(json, 'documents').length,
          )
          .map(DeferredExpense.fromJson)
          .toList(),
      hasNext = _rows(json, 'documents').length > pageSize,
      categories = _lookups(json, 'categories'),
      accounts = _lookups(json, 'accounts'),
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
      },
      activeCurrencies = {
        for (final row in _rows(json, 'currencies'))
          if (row['active'] == true) row['id'] as int,
      };

  static const pageSize = 25;
  final DateTime businessDate;
  final bool hasNext;
  final int? exactCount, openCount, settledCount;
  final List<DeferredExpense> documents;
  final List<ExpenseLookup> categories;
  final List<ExpenseLookup> accounts;
  final Map<int, CurrencyDisplay> currencies;
  final Set<int> activeCurrencies;

  static Iterable<Map<String, dynamic>> _rows(
    Map<String, dynamic> json,
    String key,
  ) => (json[key] as List).cast<Map<String, dynamic>>();

  static List<ExpenseLookup> _lookups(Map<String, dynamic> json, String key) =>
      _rows(json, key)
          .map(
            (row) => (
              id: row['id'] as int,
              label: row['name'] as String,
              currencyId: row['currency_id'] as int?,
            ),
          )
          .toList();
}
