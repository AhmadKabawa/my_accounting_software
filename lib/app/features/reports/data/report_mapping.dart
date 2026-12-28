import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/features/reports/domain/report_query.dart';
import 'package:accounting_software/app/features/reports/domain/report_row.dart';

abstract final class ReportMapping {
  static String _day(DateTime date) => date.toIso8601String().split('T').first;

  static Map<String, Object?> request(ReportQuery query) => {
    'p_report': query.type.name,
    'p_from': query.isValuation ? null : _day(query.from),
    'p_through': query.isValuation ? null : _day(query.through),
    'p_branch_id': query.branchId,
    'p_warehouse_id': query.isValuation ? query.warehouseId : null,
    'p_cashier': query.isValuation ? '' : query.cashier.trim(),
    'p_search': query.search.trim(),
    'p_page': query.page,
    'p_page_size': query.pageSize,
    'p_sort': query.sort.name,
    'p_ascending': query.ascending,
  };

  static ReportRow row(Map<String, dynamic> json) {
    final currency = json['currency_id'] as int?;
    Money? money(String key) {
      final value = json[key];
      if (value == null) return null;
      if (currency == null || value is! String) {
        throw const FormatException('D1 monetary contract');
      }
      return Money.parse(value, currency);
    }
    final day = json['day'] as String?;
    final incomplete = json['incomplete'] as int;
    if (incomplete < 0 || (currency != null && json['currency_code'] is! String)) {
      throw const FormatException('D1 row contract');
    }
    return ReportRow(
      day: day == null ? null : DateTime.parse(day),
      branchId: json['branch_id'] as int?, branchName: json['branch_name'] as String?,
      warehouseId: json['warehouse_id'] as int?, warehouseName: json['warehouse_name'] as String?,
      cashierId: json['cashier_id'] as String?, cashierName: json['cashier_name'] as String?,
      currencyId: currency, currencyCode: json['currency_code'] as String?,
      gross: money('gross'), refunds: money('refunds'), net: money('net'),
      cost: money('cost'), profit: money('profit'), valuation: money('valuation'),
      incomplete: incomplete,
    );
  }

  static ReportPageResult page(Map<String, dynamic> json, ReportQuery query) {
    final count = json['total_count'] as int;
    final incomplete = json['incomplete_count'] as int;
    final rows = (json['rows'] as List).map((value) =>
      row(Map<String, dynamic>.from(value as Map))).toList(growable: false);
    if (count < 0 || incomplete < 0 || incomplete > count ||
        rows.length > query.pageSize || rows.length > count ||
        rows.map((row) => row.identity).toSet().length != rows.length) {
      throw const FormatException('D1 pagination contract');
    }
    return ReportPageResult(
      items: rows, totalCount: count, currentPage: query.page,
      totalPages: count == 0 ? 1 : (count + query.pageSize - 1) ~/ query.pageSize,
      incompleteCount: incomplete,
    );
  }
}
