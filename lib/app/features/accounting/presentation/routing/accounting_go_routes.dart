import 'package:flutter/foundation.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:go_router/go_router.dart';
import '../../di/accounting_di.dart';
import '../../domain/ledger_query.dart';
import '../../domain/ledger_repository.dart';
import '../accounting_cubit.dart';
import '../accounting_screen.dart';
import '../ledger/journal_detail_page.dart';
import '../ledger/ledger_list_page.dart';
import 'accounting_routes.dart';

List<RouteBase> buildAccountingGoRoutes() => [
  for (final route in [AccountingRoutes.chart, AccountingRoutes.mapping])
    GoRoute(
      path: route.path,
      name: route.name,
      builder: (_, state) => AccountingScreen(
        mapping: route == AccountingRoutes.mapping,
        query: state.uri.queryParameters,
        createCubit: () => sl<AccountingCubit>(),
      ),
    ),
  for (final route in [AccountingRoutes.journal, AccountingRoutes.periods])
    GoRoute(
      path: route.path,
      name: route.name,
      builder: (_, state) {
        final kind = route == AccountingRoutes.journal ? LedgerKind.journal : LedgerKind.period;
        return LedgerListPage(
          kind: kind, query: LedgerQuery.fromUri(state.uri.queryParameters, kind),
          repository: sl<LedgerRepository>(),
          createJournal: createJournalListCubit, createPeriod: createPeriodListCubit,
        );
      },
    ),
  GoRoute(
    path: AccountingRoutes.journalDetail.path,
    name: AccountingRoutes.journalDetail.name,
    builder: (_, state) {
      final id = int.tryParse(state.pathParameters['id'] ?? '');
      return JournalDetailPage(key: ValueKey(id), createCubit: () => createJournalDetailCubit(id ?? 0));
    },
  ),
];
