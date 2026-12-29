import 'package:excel_community/excel_community.dart';
import 'package:accounting_software/app/core/platform/export/xlsx_report_encoder.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/features/finance/statements/presentation/statement_export_actions.dart';
import 'package:accounting_software/app/features/finance/statements/presentation/statement_export_sheet.dart';
import 'package:accounting_software/app/features/finance/statements/presentation/statement_pdf.dart';
import '../../../core/platform/print/print_test_fakes.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/storage/shared_preferences/app_settings_manager.dart';
import 'package:accounting_software/app/features/finance/statements/data/statement_repository.dart';
import 'package:accounting_software/app/features/finance/statements/data/statement_documents_repository.dart';
import 'package:accounting_software/app/features/finance/statements/domain/party_statement.dart';
import 'package:accounting_software/app/features/finance/statements/domain/statement_documents.dart';
import 'package:accounting_software/app/features/finance/statements/presentation/statement_page.dart';
import 'package:accounting_software/app/features/finance/statements/presentation/statement_keys.dart';
import '../../../helpers/localized_app.dart';

class _Access extends Mock implements AccessRepository {}

class _Settings extends Mock implements AppSettingsManager {}

class _Ledger extends Mock implements StatementRepository {}

class _Documents extends Mock implements StatementDocumentsRepository {}

Future<AccessCubit> _access(bool admin) async {
  final repo = _Access();
  when(repo.getMyAccess).thenAnswer(
    (_) async => Right(
      AccessSnapshot(
        userId: 'u',
        username: 'test',
        email: null,
        isSuperAdmin: admin,
        roles: [],
        permissions: {Permissions.finance.view},
        branches: [],
        warehouses: [],
        posTerminals: [],
      ),
    ),
  );
  final access = AccessCubit(getMyAccess: GetMyAccessUseCase(repo));
  await access.load();
  return access;
}

void main() {
  setUpAll(
    () => registerFallbackValue(StatementPeriod.thisMonth(DateTime.now())),
  );
  testWidgets('restricted statement never invokes repository', (tester) async {
    useTranslations(const Locale('en'));
    final access = await _access(false);
    expect(FinanceRoutes.canStatement(access), isFalse);
    final ledger = _Ledger();
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: StatementPage(
            partyId: 1,
            access: access,
            repository: ledger,
            documents: _Documents(),
            messages: FlashMessages(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(StatementKeys.scopePending.en), findsOneWidget);
    verifyZeroInteractions(ledger);
    expect(find.byType(StatementExportActions), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await access.close();
  });
  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final direction in TextDirection.values) {
      testWidgets('statement $width $direction', (tester) async {
        setScreenSize(tester, Size(width, 900));
        final locale = direction == TextDirection.rtl
            ? const Locale('ar')
            : const Locale('en');
        useTranslations(locale);
        final exerciseExport = width == 1200 && direction == TextDirection.rtl;
        final access = await _access(true);
        expect(FinanceRoutes.canStatement(access), isTrue);
        final settings = _Settings();
        when(
          () => settings.getViewMode(
            any(),
            deviceClass: any(named: 'deviceClass'),
          ),
        ).thenAnswer((_) async => null);
        sl.registerSingleton<AppSettingsManager>(settings);
        addTearDown(() async {
          await sl.unregister<AppSettingsManager>();
          await access.close();
        });
        final ledger = _Ledger(), docs = _Documents();
        when(
          () => ledger.party(1, cancelToken: any(named: 'cancelToken')),
        ).thenAnswer(
          (_) async => const Right(
            StatementParty(
              id: 1,
              name: 'Party A',
              customer: true,
              supplier: false,
              employee: false,
            ),
          ),
        );
        when(
          () => ledger.currencies(1, cancelToken: any(named: 'cancelToken')),
        ).thenAnswer(
          (_) async => const Right([
            StatementCurrency(2, 'USD', 2),
            StatementCurrency(3, 'EUR', 2),
          ]),
        );
        when(
          () => ledger.statement(
            1,
            any(),
            any(),
            cancelToken: any(named: 'cancelToken'),
          ),
        ).thenAnswer((invocation) async {
          final currency = invocation.positionalArguments[1] as int;
          final period = invocation.positionalArguments[2] as StatementPeriod;
          final entries = [
            if (exerciseExport && currency == 3)
              for (var index = 2; index <= 33; index++)
                LedgerEntry(
                  id: index,
                  date: period.start.add(Duration(minutes: index)),
                  type: index == 33 ? 'PAYMENT' : 'SALE',
                  debit: Money.parse('$index.125', currency),
                  credit: Money.zero(currency),
                  documentNumber: index == 33 ? 'EXCLUDED' : 'EUR-00$index',
                ),
            LedgerEntry(
              id: 1,
              date: period.start,
              type: 'SALE',
              debit: Money.parse('25', currency),
              credit: Money.zero(currency),
              documentNumber: 'S-1',
            ),
          ]..sort(StatementTotals.chronological);
          var running = Money.zero(currency);
          final movements = [
            for (final entry in entries)
              StatementMovement(entry, running += entry.delta),
          ];
          return Right(
            StatementTotals(
              opening: Money.zero(currency),
              debit: running,
              credit: Money.zero(currency),
              closing: running,
              movements: movements,
            ),
          );
        });
        when(
          () => docs.openDocuments(
            1,
            any(),
            cancelToken: any(named: 'cancelToken'),
          ),
        ).thenAnswer((_) async => const Right(<StatementOpenDocument>[]));
        when(
          () => docs.advances(1, any(), cancelToken: any(named: 'cancelToken')),
        ).thenAnswer((_) async => const Right(<StatementAdvance>[]));
        await tester.pumpWidget(
          buildTestApp(
            locale: locale,
            direction: direction,
            home: Scaffold(
              body: StatementPage(
                partyId: 1,
                access: access,
                repository: ledger,
                documents: docs,
                messages: FlashMessages(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Party A'), findsWidgets);
        if (exerciseExport) {
          final actions = find.byType(StatementExportActions);
          final context = tester.element(actions);
          final cubit = tester.widget<StatementExportActions>(actions).cubit;
          final usd = cubit.exportData()!;
          expect(usd.currency.code, 'USD');
          expect(usd.rows.single.entry.documentNumber, 'S-1');
          expect(usd.query.showRunning, isTrue);
          final usdSheet = StatementExportSheet(context, usd);
          expect(usdSheet.headers, contains(StatementKeys.running.ar));

          await cubit.setQuery(
            cubit.state.query.copyWith(
              currencyId: 3,
              page: 2,
              search: 'EUR-',
              type: 'SALE',
              sort: StatementSort.amount,
              ascending: false,
            ),
          );
          await tester.pumpAndSettle();
          final filtered = cubit.exportData()!;
          expect(filtered.currency.code, 'EUR');
          expect(filtered.rows.length, 31);
          expect(cubit.state.result!.items, hasLength(6));
          expect(filtered.rows.first.entry.documentNumber, 'EUR-0032');
          expect(filtered.rows.last.entry.documentNumber, 'EUR-002');
          expect(filtered.totals.movements.length, 33);
          expect(find.text(StatementKeys.exportPdf.ar), findsOneWidget);
          expect(find.text(StatementKeys.exportXlsx.ar), findsOneWidget);
          final report = StatementExportSheet(context, filtered);
          expect(report.rtl, isTrue);
          expect(report.headers, isNot(contains(StatementKeys.running.ar)));
          expect(report.totalsTitle, StatementKeys.fullPeriodTotals.ar);

          final encoded = encodeXlsxReport(
            rightToLeft: report.rtl,
            rows: report.workbookRows,
          );
          final workbook = Excel.decodeBytes(encoded).tables.values.single;
          expect(workbook.isRTL, isTrue);
          final last = workbook.rows.singleWhere(
            (row) => row.length > 3 && row[2]?.value.toString() == 'EUR-002',
          );
          expect(last[2]?.value, isA<TextCellValue>());
          expect(last[3]?.value, isA<DoubleCellValue>());
          expect(last[3]?.value.toString(), '2.125');
          expect(last[4]?.value, isA<IntCellValue>());
          final payment = workbook.rows
              .expand((row) => row)
              .any((cell) => cell?.value.toString() == 'EXCLUDED');
          expect(payment, isFalse);

          final document = composeStatementPdf(report);
          expect(document.records.length, 4);
          final system = FakeSystemPrintTransport();
          final service = testPrintService(
            settingsStore: PrinterSettingsStore(PrintTestStorage()),
            system: system,
            serial: FakeSerialGateway(),
          );
          final pdf = await tester.runAsync(() => service.exportPdf(document));
          expect(String.fromCharCodes(pdf!.take(5)), '%PDF-');
          expect(system.dialogCalls, 0);
        }
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }
}
