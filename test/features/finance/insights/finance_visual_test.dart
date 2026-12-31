import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_text.dart';
import 'package:accounting_software/app/features/finance/insights/domain/insight.dart';
import 'package:accounting_software/app/features/finance/insights/domain/insight_scope.dart';
import 'package:accounting_software/app/features/finance/insights/presentation/finance_report.dart';
import 'package:accounting_software/app/features/finance/insights/presentation/insight_detail.dart';
import 'package:accounting_software/app/features/finance/insights/presentation/localization/insight_keys.dart';
import '../../../helpers/localized_app.dart';
import '../../../helpers/product_line_evidence.dart';

const _usd = CurrencyDisplay(currencyId: 1, decimalPlaces: 2, label: 'USD');
const _syp = CurrencyDisplay(currencyId: 2, decimalPlaces: 0, label: 'SYP');

class _Preview implements InsightSource {
  _Preview(this.ar);
  final bool ar;
  @override
  Future<Breakdown> read(Topic topic, Window window) async {
    final prior = window.start.isBefore(Span.day.at(DateTime.now()).start);
    Entry money(Measure m, String amount, {int id = 1, String? label}) =>
        Entry.money(m, Money.parse(amount, id), label: label,
          day: topic == Topic.sales || topic == Topic.income ? window.start : null);
    final main = ar ? 'المستودع الرئيسي' : 'Main warehouse';
    return Breakdown(switch (topic) {
      Topic.balances => [
        money(Measure.cash, '3450.50', label: ar ? 'صندوق المبيعات' : 'Sales till'),
        money(Measure.bank, '21000', label: ar ? 'الحساب الجاري' : 'Current account'),
        money(Measure.cash, '3500000', id: 2, label: ar ? 'صندوق الفرع' : 'Branch till'),
      ],
      Topic.income => [
        money(Measure.revenue, prior ? '5100' : '6750'),
        money(Measure.expense, prior ? '5220' : '4920.75'),
      ],
      Topic.sales => [money(Measure.sales, '6450'), money(Measure.margin, '2250')],
      Topic.vouchers => [money(Measure.received, '4200'), money(Measure.paid, '1180')],
      Topic.stock => [Entry.quantity(Measure.stock, Decimal.parse('4570'), 'pcs', main)],
      Topic.movement => [
        Entry.quantity(Measure.sold, Decimal.parse('86'), 'pcs', main),
        Entry.quantity(Measure.purchased, Decimal.parse('120'), 'pcs', main),
      ],
      Topic.valuation => [money(Measure.valuation, '42650', label: main)],
    });
  }

  @override
  Future<Map<int, CurrencyDisplay>> currencies(Set<int> ids) async =>
      const {1: _usd, 2: _syp};
  @override
  void close() {}
}

void main() {
  if (!kIsWeb) setUpAll(loadProductLineRouteEvidenceFonts);
  for (final (width, ar) in [(1440.0, true), (360.0, true), (900.0, false), (1200.0, false), (390.0, true)]) {
    testWidgets('finance report layout $width rtl=$ar', (tester) async {
      final locale = Locale(ar ? 'ar' : 'en');
      useTranslations(locale);
      setScreenSize(tester, Size(width, 1100));
      final scope = InsightScope.resolve(AccessSnapshot(
        userId: 'fixture', username: 'fixture', email: null, isSuperAdmin: true,
        roles: const [], permissions: const {Permission.all},
        branches: [
          AccessBranch(id: 1, code: 'A', name: ar ? 'فرع المدينة' : 'City branch',
              canView: true, canOperate: false),
        ],
        warehouses: const [
          AccessWarehouse(id: 1, code: 'M', name: 'Main', type: 'BRANCH',
              branchId: 1, isSellable: true),
        ],
        posTerminals: const [],
      ), 1)!;
      await tester.pumpWidget(buildTestApp(
        locale: locale, direction: ar ? TextDirection.rtl : TextDirection.ltr,
        theme: width == 360 ? AppTheme.dark() : AppTheme.light(),
        debugShowCheckedModeBanner: false,
        textScale: width == 390 ? 1.3 : 1,
        home: RepaintBoundary(
          key: productLineRouteEvidenceKey,
          child: AppMoneyDisplayPreferences(
            preferences: const (branchId: 1, primary: 1, secondary: 2, mode: AppMoneyDisplayMode.both),
            load: (amounts, targets, kind, branch) async => {
              for (final amount in amounts)
                amount: {
                  if (amount.currencyId == 2)
                    1: AppMoneySecondary(money: Money.parse('350', 1), currency: _usd),
                  if (amount.currencyId == 1)
                    2: AppMoneySecondary(money: Money.parse('244505000', 2), currency: _syp),
                },
            },
            child: Scaffold(body: FinanceReport(scope: scope, create: (_) => _Preview(ar))),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      if (find.byType(InsightDetail).evaluate().isEmpty) {
        final balances = find.text(ar ? InsightKeys.balances.ar : InsightKeys.balances.en).first;
        await tester.ensureVisible(balances);
        await tester.tap(balances);
        await tester.pumpAndSettle();
      }
      expect(find.textContaining('24,800.50'), findsOneWidget);
      expect(find.textContaining('248,005,000'), findsOneWidget);
      expect(tester.takeException(), isNull);
      if (!kIsWeb) {
        await captureProductLineEvidence(tester, 'finance-balances-${width.toInt()}');
      }
      final compare = find.text(ar ? InsightKeys.compare.ar : InsightKeys.compare.en);
      if (compare.hitTestable().evaluate().isEmpty) await tester.ensureVisible(compare);
      await tester.tap(compare);
      await tester.pumpAndSettle();
      expect(find.textContaining('1,949.25'), findsOneWidget);
      expect(tester.takeException(), isNull);
      if (!kIsWeb) {
        await captureProductLineEvidence(tester, 'finance-income-${width.toInt()}');
      }
      final income = find.text(ar ? InsightKeys.income.ar : InsightKeys.income.en).first;
      await tester.ensureVisible(income);
      await tester.tap(income);
      await tester.pumpAndSettle();
      expect(find.byType(InsightDetail), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(FocusManager.instance.primaryFocus, isNotNull);
      expect(tester.takeException(), isNull);
    });
  }
}
