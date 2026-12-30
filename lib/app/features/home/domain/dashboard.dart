import 'package:dartz/dartz.dart' show Either;
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';

enum Indicator {
  sales,
  receipts,
  supplierPayments,
  postedPurchases,
  shift,
  lowStock,
  inbound,
  purchases,
  vouchers;

  bool get isDocument =>
      this == receipts || this == supplierPayments || this == postedPurchases;
  bool get usesPeriod => this == sales || isDocument;
}

enum DashboardPeriod {
  today,
  week,
  month,
  previousMonth;

  DashboardWindow at(DateTime now) {
    final current = DateTime(now.year, now.month, now.day);
    final first = DateTime(now.year, now.month);
    return switch (this) {
      today => DashboardWindow(current, current, contextualWeek: true),
      week => DashboardWindow(
        DateTime(now.year, now.month, now.day - 6),
        current,
      ),
      month => DashboardWindow(first, current),
      previousMonth => DashboardWindow(
        DateTime(now.year, now.month - 1),
        DateTime(now.year, now.month, 0),
      ),
    };
  }
}

class DashboardWindow {
  const DashboardWindow(this.start, this.end, {this.contextualWeek = false});
  final bool contextualWeek;
  final DateTime start, end;

  DateTime get until => DateTime(end.year, end.month, end.day + 1);
  DateTime get chartStart =>
      contextualWeek ? DateTime(end.year, end.month, end.day - 6) : start;

  Iterable<DateTime> get days sync* {
    final first = chartStart;
    for (var i = 0; ; i++) {
      final day = DateTime(first.year, first.month, first.day + i);
      if (day.isAfter(end)) break;
      yield day;
    }
  }
}

class DashboardScope {
  const DashboardScope({
    required this.branch,
    required this.user,
    required this.warehouses,
    this.showShiftSales = false,
    this.showSalesAmounts = false,
  });

  final int branch;
  final String user;
  final List<int> warehouses;
  final bool showShiftSales;
  final bool showSalesAmounts;
}

typedef SalesRow = ({DateTime day, int count, Money? amount});
typedef SalesBucket = ({DateTime start, DateTime end, int count});
typedef SalesTotal = ({CurrencyDisplay currency, Money amount});

class DashboardValue {
  const DashboardValue(
    this.count, {
    this.shiftInvoices,
    this.trend = const [],
    this.amounts = const [],
  });
  final int? shiftInvoices;
  final int count;
  final List<SalesBucket> trend;
  final List<SalesTotal> amounts;

  /// Only verified, complete days enter the chart. The single-day view
  /// includes a contextual week, excluded from the selected totals.
  static DashboardValue? sales(
    DashboardWindow window,
    Iterable<SalesRow> rows, {
    Map<int, CurrencyDisplay> currencies = const {},
  }) {
    final daily = {for (final day in window.days) day: 0};
    final money = <int, Money>{};
    var count = 0;
    for (final row in rows) {
      final previous = daily[row.day];
      if (previous == null || row.count < 0) return null;
      daily[row.day] = previous + row.count;
      if (row.day.isBefore(window.start)) continue;
      count += row.count;
      if (row.amount case final amount?) {
        if (!currencies.containsKey(amount.currencyId)) return null;
        money.update(
          amount.currencyId,
          (old) => old + amount,
          ifAbsent: () => amount,
        );
      }
    }
    final dates = daily.keys.toList();
    final step = dates.length > 7 ? 7 : 1;
    final trend = <SalesBucket>[];
    for (var i = 0; i < dates.length; i += step) {
      final group = dates.skip(i).take(step);
      trend.add((
        start: group.first,
        end: group.last,
        count: group.fold<int>(0, (sum, day) => sum + daily[day]!),
      ));
    }
    final amounts = [
      for (final entry in money.entries)
        (currency: currencies[entry.key]!, amount: entry.value),
    ]..sort((a, b) => a.currency.label!.compareTo(b.currency.label!));
    return DashboardValue(count, trend: trend, amounts: amounts);
  }
}

abstract interface class DashboardRepository {
  Future<Either<Failure, DashboardValue>> read(
    Indicator indicator,
    DashboardScope scope,
    DateTime asOf, {
    DashboardPeriod period = DashboardPeriod.today,
  });
}
