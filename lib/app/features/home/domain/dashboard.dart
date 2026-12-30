import 'package:dartz/dartz.dart' show Either;
import 'package:accounting_software/app/core/error/failures/failure.dart';

enum Indicator { sales, shift, lowStock, inbound, purchases, vouchers }

class DashboardScope {
  const DashboardScope({
    required this.branch,
    required this.user,
    required this.warehouses,
    this.showShiftSales = false,
  });

  final int branch;
  final String user;
  final List<int> warehouses;
  final bool showShiftSales;
}

typedef DailyCount = ({DateTime day, int count});

class DashboardValue {
  const DashboardValue(this.count, {this.shiftInvoices}) : week = const [];
  const DashboardValue._(this.count, this.week) : shiftInvoices = null;

  final int? shiftInvoices;

  final int count;
  final List<DailyCount> week;

  static const days = 7;
  static DateTime start(DateTime end) =>
      DateTime(end.year, end.month, end.day - days + 1);

  /// Calendar arithmetic avoids losing or duplicating a date across DST.
  /// Only the repository calls this after validating the complete result.
  static DashboardValue? sales(DateTime end, Iterable<DailyCount> rows) {
    final totals = <DateTime, int>{
      for (var i = days - 1; i >= 0; i--)
        DateTime(end.year, end.month, end.day - i): 0,
    };
    for (final row in rows) {
      final previous = totals[row.day];
      if (previous == null || row.count < 0) return null;
      totals[row.day] = previous + row.count;
    }
    return DashboardValue._(totals.values.reduce((a, b) => a + b), [
      for (final entry in totals.entries) (day: entry.key, count: entry.value),
    ]);
  }
}

abstract interface class DashboardRepository {
  Future<Either<Failure, DashboardValue>> read(
    Indicator indicator,
    DashboardScope scope,
    DateTime asOf,
  );
}
