import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/foundation/date/date_only.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding_method.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/finance/balances/domain/balance_models.dart';
import 'package:accounting_software/app/features/finance/balances/domain/balance_scope.dart';
import 'package:accounting_software/app/features/finance/balances/domain/balances_repository.dart';
import 'package:accounting_software/app/features/finance/insights/domain/insight.dart';
import 'package:accounting_software/app/features/finance/insights/domain/insight_scope.dart';

class BranchInsights implements InsightSource {
  BranchInsights(this.scope, this.api, this.balances, this.reports);

  final InsightScope scope;
  final IApiClient api;
  final BalancesRepository balances;
  final Future<Breakdown> Function(Topic, Window, bool Function()) reports;
  final _cancel = CancelToken();

  @override
  void close() => _cancel.cancel();

  @override
  Future<Breakdown> read(Topic topic, Window window) async {
    if (!scope.topics.contains(topic) || _cancel.isCancelled) {
      throw StateError('Scope unavailable');
    }
    if (topic == Topic.balances) return _accounts();
    if (topic == Topic.sales || topic == Topic.valuation) {
      return reports(topic, window, () => !_cancel.isCancelled);
    }
    final voucher = topic == Topic.vouchers;
    final result = await api.post<Breakdown>(
      voucher
          ? const AppEndpoint('/rest/v1/rpc/payment_voucher_list_summary')
          : const AppEndpoint('/rest/v1/rpc/branch_finance_activity'),
      data: {
        'p_branch': scope.branch.id,
        if (voucher) ...{
          'p_from': window.start.toUtc().toIso8601String(),
          'p_until': window.until.toUtc().toIso8601String(),
          'p_status': 'POSTED',
        } else ...{
          'p_topic': topic.name,
          'p_from': DateOnly.toApiString(window.start),
          'p_through': DateOnly.toApiString(window.end),
          'p_warehouses': topic == Topic.income
              ? <int>[] : scope.warehouses.keys.toList(),
        },
      },
      cancelToken: _cancel,
      fromJson: (json) => voucher
          ? voucherSummary(json)
          : _activity(topic, window, json),
    );
    return result.toEither().fold((_) => throw StateError('Read failed'), (v) => v);
  }

  static Breakdown voucherSummary(Map<String, dynamic> json) {
    final rows = <Entry>[];
    final seen = <Object>{};
    for (final item in json['totals_by_currency'] as List) {
      final measure = switch ((item['direction'], item['reversal'])) {
        ('IN', false) => Measure.received,
        ('OUT', false) => Measure.paid,
        ('IN', true) => Measure.reversedIn,
        ('OUT', true) => Measure.reversedOut,
        _ => throw const FormatException(),
      };
      final amount = Money.parse(item['amount'] as String, item['currency_id'] as int);
      if (!seen.add((measure, amount.currencyId)) || !amount.isPositive) {
        throw const FormatException();
      }
      rows.add(Entry.money(measure, amount));
    }
    return Breakdown(rows);
  }

  Breakdown _activity(Topic topic, Window window, Map<String, dynamic> json) {
    if (json['branch'] != scope.branch.id || json['topic'] != topic.name) {
      throw const FormatException();
    }
    final rows = <Entry>[];
    final seen = <Object>{};
    for (final row in json['rows'] as List) {
      if (topic == Topic.income) {
        final day = DateOnly.fromApiString(row['day'] as String);
        if (day == null || !window.contains(day) || !seen.add(day)) {
          throw const FormatException();
        }
        final currency = json['base'] as int;
        for (final m in [Measure.revenue, Measure.expense]) {
          rows.add(Entry.money(m, Money.parse(row[m.name] as String, currency), day: day));
        }
      } else {
        final warehouse = row['warehouse'] as int;
        final name = scope.warehouses[warehouse];
        final unit = row['unit'] as String;
        final m = Measure.values.byName(row['kind'] as String);
        final allowed = switch (m) {
          Measure.sold => topic == Topic.movement && scope.snapshot.permissions
              .any((p) => p.covers(Permissions.sales.view)),
          Measure.purchased => topic == Topic.movement && scope.snapshot.permissions
              .any((p) => p.covers(Permissions.purchasing.view)),
          Measure.stock => topic == Topic.stock,
          _ => false,
        };
        if (name == null || unit.trim().isEmpty || !allowed ||
            !seen.add((warehouse, m, unit))) {
          throw const FormatException();
        }
        rows.add(Entry.quantity(m, Decimal.parse(row['qty'] as String), unit, name));
      }
    }
    return Breakdown(rows);
  }

  Future<Breakdown> _accounts() async {
    final access = BalanceScope(scope.snapshot, isCurrent: () => !_cancel.isCancelled);
    final rows = <Entry>[];
    final seen = <Object>{};
    int? count;
    for (var page = 1; ; page++) {
      final response = await balances.read(BalanceQuery(
        tab: BalanceTab.accounts, branchId: scope.branch.id,
        page: page, pageSize: 100,
      ), access);
      final result = response.fold((_) => throw StateError('Balances'), (v) => v);
      count ??= result.totalCount;
      if (!result.totalIsExact || result.isFromCache || count != result.totalCount ||
          result.currentPage != page || !access.verifiedUnrestricted) {
        throw const FormatException();
      }
      for (final row in result.items) {
        if (row.branchId != scope.branch.id || !row.isAccount ||
            !seen.add(row.identity) || row.net?.currencyId != row.currencyId) {
          throw const FormatException();
        }
        final kind = switch (row.type) {
          'CASH' => Measure.cash,
          'BANK' => Measure.bank,
          _ => throw const FormatException(),
        };
        rows.add(Entry.money(kind, row.net!, label: row.name ?? row.id.toString()));
      }
      if (rows.length == count) return Breakdown(rows);
      if (rows.length > count || result.items.length != 100 || !result.hasNextPage) {
        throw const FormatException();
      }
    }
  }

  @override
  Future<Map<int, CurrencyDisplay>> currencies(Set<int> ids) async {
    if (ids.isEmpty) return const {};
    final result = await api.getPaginated<CurrencyDisplay>(
      const AppEndpoint('/rest/v1/currencies'),
      parser: PaginatedParserPresets.supabase,
      queryParameters: {
        'select': 'id,code,decimal_places,rounding_method',
        'id': 'in.(${ids.join(',')})',
      },
      cancelToken: _cancel,
      fromJson: (json) {
        final id = json['id'] as int;
        final code = json['code'] as String;
        final places = json['decimal_places'] as int;
        if (!ids.contains(id) || code.trim().isEmpty || places < 0 ||
            places > MoneyRounding.maxDecimalPlaces) {
          throw const FormatException();
        }
        return CurrencyDisplay(
          currencyId: id, decimalPlaces: places, label: code,
          roundingMethod: MoneyRoundingMethod.fromCode(json['rounding_method'] as String),
        );
      },
      page: 1, limit: ids.length,
    );
    final page = result.toEither().fold((_) => throw StateError('Currencies'), (v) => v);
    final map = {for (final c in page.items) c.currencyId: c};
    if (page.isFromCache || !page.totalIsExact || page.totalCount != ids.length ||
        page.items.length != ids.length || map.length != ids.length) {
      throw const FormatException();
    }
    return map;
  }
}
