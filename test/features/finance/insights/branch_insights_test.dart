import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:dartz/dartz.dart' show Either, Right;
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/reports/domain/report_query.dart';
import 'package:accounting_software/app/features/reports/domain/report_row.dart';
import 'package:accounting_software/app/features/reports/domain/reports_repository.dart';
import 'package:accounting_software/app/routing/finance_insights.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/features/finance/insights/data/branch_insights.dart';
import 'package:accounting_software/app/features/finance/insights/domain/insight.dart';
import 'package:accounting_software/app/features/finance/insights/domain/insight_scope.dart';
import 'package:accounting_software/app/features/finance/insights/presentation/finance_report.dart';
import 'package:accounting_software/app/features/finance/insights/presentation/insight_detail.dart';
import 'package:accounting_software/app/features/finance/insights/presentation/insights_cubit.dart';
import 'package:accounting_software/app/features/finance/insights/presentation/localization/insight_keys.dart';
import '../../../helpers/localized_app.dart';

AccessSnapshot access(List<String> codes, {bool admin = false}) => AccessSnapshot(
  userId: 'owner', username: 'owner', email: null, isSuperAdmin: admin,
  roles: const [], permissions: {for (final code in codes) Permission(code)},
  branches: const [
    AccessBranch(id: 1, code: 'A', name: 'West', canView: true, canOperate: false),
  ],
  warehouses: const [], posTerminals: const [],
);

class _Source implements InsightSource {
  final calls = <(Topic, Window)>[];
  final pending = <Completer<Breakdown>>[];
  bool closed = false;

  @override
  Future<Breakdown> read(Topic topic, Window window) {
    calls.add((topic, window));
    if (pending.isNotEmpty) return pending.removeAt(0).future;
    return Future.value(Breakdown([
      Entry.money(Measure.sales, Money.parse('12.25', 1), day: window.start),
    ]));
  }

  @override
  Future<Map<int, CurrencyDisplay>> currencies(Set<int> ids) async =>
      const {1: CurrencyDisplay(currencyId: 1, decimalPlaces: 2, label: 'USD')};

  @override
  void close() => closed = true;
}

class _Reports implements ReportsRepository {
  _Reports({this.wrongBranch = false, this.duplicate = false, this.costGap = false});
  final bool wrongBranch, duplicate, costGap;

  @override
  Future<Either<Failure, ReportPageResult>> read(ReportQuery query) async {
    final count = query.page == 1 ? 100 : 1;
    return Right(ReportPageResult(
      totalCount: 101, currentPage: query.page, totalPages: 2, incompleteCount: costGap ? 1 : 0,
      items: [
        for (var index = 0; index < count; index++)
          ReportRow(
            day: query.from, currencyId: 1, currencyCode: 'USD',
            cashierId: (duplicate ? index : 100 * query.page + index).toString(),
            branchId: wrongBranch ? 2 : query.branchId,
            incomplete: costGap && query.page == 2 ? 1 : 0,
            net: Money.parse('0.01', 1),
            profit: costGap && query.page == 2 ? null : Money.parse('0.01', 1),
          ),
      ],
    ));
  }
}

void main() {
  test('D1 sums complete pages and rejects repeated or foreign groups', () async {
    final scope = InsightScope.resolve(access(['reports.view']), 1)!;
    Future<Breakdown> load(_Reports source) => reportBreakdown(
      source, scope, Topic.sales, Span.year.at(DateTime(2026)), () => true,
    );
    expect((await load(_Reports())).totals.single.money, Money.parse('1.01', 1));
    await expectLater(load(_Reports(duplicate: true)), throwsFormatException);
    await expectLater(load(_Reports(wrongBranch: true)), throwsFormatException);
  });

  test('a cost gap keeps net sales and suppresses partial daily and period profit', () async {
    final scope = InsightScope.resolve(access(['reports.view', 'costs.view']), 1)!;
    final result = await reportBreakdown(
      _Reports(costGap: true), scope, Topic.sales, Span.year.at(DateTime(2026)), () => true,
    );
    expect(result.incomplete, {Measure.margin});
    expect(result.totals.single.money, Money.parse('1.01', 1));
    expect(result.byDay.values.single.single.measure, Measure.sales);
  });

  test('variants with no unit stay separate from each other and from pieces', () {
    final totals = Breakdown([
      Entry.quantity(Measure.sold, Decimal.one, null, 'A', unresolved: 4),
      Entry.quantity(Measure.sold, Decimal.one, null, 'B', unresolved: 4),
      Entry.quantity(Measure.sold, Decimal.one, null, 'B', unresolved: 7),
      Entry.quantity(Measure.sold, Decimal.one, 'pcs', 'A'),
    ]).totals;
    expect(totals, hasLength(3));
    expect(totals.first.quantity, Decimal.parse('2'));
    expect(totals.last.unit, 'pcs');
  });

  test('calendar boundaries and leap day, no rolling year', () {
    final date = DateTime(2024, 2, 29);
    expect(Span.month.at(date).until, DateTime(2024, 3));
    expect(Span.year.at(date).until, DateTime(2025));
    expect(Span.day.previous(DateTime(2025)), DateTime(2024, 12, 31));
    expect(Span.month.at(Span.month.previous(DateTime(2025))).start,
        DateTime(2024, 12));
  });

  test('scope blocks unselected branch, cashier, restricted totals and costs', () {
    expect(InsightScope.resolve(access(['reports.view']), 2), isNull);
    expect(InsightScope.resolve(access(['finance.payments','pos.session']), 1), isNull);
    expect(InsightScope.resolve(access(['reports.view','accounting.view']), 1)!.topics,
        [Topic.sales]);
    expect(InsightScope.resolve(access(['finance.view'], admin: true), 1)!.topics,
        [Topic.balances]);
    expect(InsightScope.resolve(access(['reports.view','costs.view','accounting.view']), 1)!
        .topics, [Topic.income, Topic.sales]);
  });

  test('negative amounts, missing rates and target-specific consolidation', () {
    final native = Breakdown([
      Entry.money(Measure.cash, Money.parse('3.45', 1)),
      Entry.money(Measure.bank, Money.parse('-4.5', 1)),
      Entry.money(Measure.cash, Money.parse('2', 2)),
    ]).totals.map((v) => v.money!).toList();
    expect(native, [Money.parse('-1.05', 1), Money.parse('2', 2)]);
    expect(consolidated(native, 1, (_) => null), isNull);
    expect(consolidated(native, 1, (_) => Money.parse('6', 1)), Money.parse('4.95', 1));
    expect(consolidated(native, 2, (_) => Money.parse('-0.35', 2)), Money.parse('1.65', 2));
  });

  test('income is separate from movement, differences match units only', () {
    final day = DateTime(2026, 12, 30);
    final data = Breakdown([
      Entry.money(Measure.revenue, Money.parse('150', 1), day: day),
      Entry.money(Measure.expense, Money.parse('175', 1), day: day),
      Entry.quantity(Measure.sold, Decimal.parse('2.5'), 'kg', 'A'),
      Entry.quantity(Measure.sold, Decimal.parse('42'), 'pc', 'B'),
    ]);
    expect(data.byDay[day]!.last.money, Money.parse('-25', 1));
    final prior = Breakdown([
      Entry.quantity(Measure.sold, Decimal.parse('40'), 'pc', 'B'),
    ]);
    expect(differences(data, prior).single.quantity, Decimal.parse('2'));
  });

  test('posted reversal is never counted as a regular receipt', () {
    final result = BranchInsights.voucherSummary({
      'limited': false,
      'rows': [
        {'day': '2026-04-04', 'currency_id': 1, 'direction': 'IN', 'reversal': true, 'amount': '5'},
        {'day': '2026-04-04', 'currency_id': 1, 'direction': 'OUT', 'reversal': false, 'amount': '4'},
      ],
    }, Span.day.at(DateTime(2026, 4, 4)));
    expect(result.totals.map((v) => v.measure), [Measure.reversedIn, Measure.paid]);
  });

  test('ignore late failures, do not request historical account balances', () async {
    final source = _Source();
    final pending = Completer<Breakdown>();
    source.pending.add(pending);
    final cubit = InsightsCubit(source, [Topic.balances], Span.day.at(DateTime(2025)),
        Span.day.at(DateTime(2024)));
    final first = cubit.refresh();
    await cubit.refresh();
    pending.completeError(const FormatException());
    await first;
    expect(source.calls.length, 2);
    expect(cubit.state[(Topic.balances, false)], isA<Loaded>());
    await cubit.close();
    expect(source.closed, isTrue);
  });

  test('comparison changes preserve current readings and discard stale references', () async {
    final source = _Source();
    final period = Span.year.at(DateTime(2026));
    final cubit = InsightsCubit(source, [Topic.stock, Topic.sales], period, null);
    await cubit.refresh();
    final pending = Completer<Breakdown>();
    source.pending.add(pending);
    final old = cubit.changePeriods(period, Span.year.at(DateTime(2025)));
    await cubit.changePeriods(period, Span.year.at(DateTime(2024)));
    pending.completeError(const FormatException());
    await old;
    expect(source.calls.where((c) => c.$1 == Topic.stock), hasLength(1));
    expect(source.calls.where((c) => c.$1 == Topic.sales), hasLength(3));
    final prior = cubit.state[(Topic.sales, true)] as Loaded;
    expect(prior.data.rows.single.day, DateTime(2024));
    await cubit.changePeriods(period, null);
    expect(cubit.state.containsKey((Topic.sales, true)), isFalse);
    await cubit.close();
  });

  for (final wide in [false, true]) {
    testWidgets('inline details and comparison, wide=$wide', (tester) async {
      final locale = Locale(wide ? 'en' : 'ar');
      useTranslations(locale);
      setScreenSize(tester, Size(wide ? 1440 : 360, 1100));
      final scope = InsightScope.resolve(access(['reports.view']), 1)!;
      await tester.pumpWidget(buildTestApp(
        locale: locale, direction: wide ? TextDirection.ltr : TextDirection.rtl,
        theme: wide ? AppTheme.light() : AppTheme.dark(),
        home: Scaffold(body: FinanceReport(scope: scope, create: (_) => _Source())),
      ));
      await tester.pumpAndSettle();
      if (!wide) {
        expect(find.byType(InsightDetail), findsNothing);
        await tester.tap(find.text(InsightKeys.sales.ar).first);
        await tester.pumpAndSettle();
      }
      expect(find.byType(InsightDetail), findsOneWidget);
      await tester.tap(find.text(wide ? InsightKeys.compare.en : InsightKeys.compare.ar));
      await tester.pumpAndSettle();
      expect(find.text(wide ? InsightKeys.delta.en : InsightKeys.delta.ar), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
