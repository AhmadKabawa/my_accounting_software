import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'pos_list_query.dart';
import 'pos_models.dart';

final class PosShiftExpenseRecord {
  PosShiftExpenseRecord.fromJson(PosJson json)
    : id = json['id'] as int,
      reference = json['reference'] as String?,
      category = json['category'] as String,
      date = DateTime.parse(json['expense_date'] as String),
      amount = Money.parse(
        json['amount'] as String,
        json['currency_id'] as int,
      ),
      currency = CurrencyDisplay(
        currencyId: json['currency_id'] as int,
        decimalPlaces: json['decimal_places'] as int,
        label: json['currency_code'] as String,
      ),
      status = json['review_status'] as String;

  final int id;
  final String? reference;
  final String category, status;
  final DateTime date;
  final Money amount;
  final CurrencyDisplay currency;
}

PaginatedResult<T> posReadPage<T>(
  PosJson json,
  PosListQuery query,
  T Function(PosJson) decode,
) {
  final total = json['total_count'] as int;
  return PaginatedResult(
    items: posRows(json['rows']).map(decode).toList(growable: false),
    totalCount: total,
    currentPage: query.page,
    totalPages: (total + query.pageSize - 1) ~/ query.pageSize,
  );
}
