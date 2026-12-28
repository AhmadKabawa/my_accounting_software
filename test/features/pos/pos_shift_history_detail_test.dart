import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/pos/data/pos_repository.dart';
import 'package:accounting_software/app/features/pos/domain/pos_keys.dart';
import 'package:accounting_software/app/features/pos/domain/pos_models.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_shift_history_detail_page.dart';
import '../../helpers/localized_app.dart';
import 'pos_cashier_test_fixture.dart';

void main() {
  setUpAll(() => registerFallbackValue(const Permission('test')));

  for (final scenario in [
    (open: true, privileged: false, expected: ['pos_shift_history_entry']),
    (
      open: true,
      privileged: true,
      expected: ['pos_shift_history_entry', 'pos_shift_balances'],
    ),
    (
      open: false,
      privileged: false,
      expected: ['pos_shift_history_entry', 'pos_closed_shift_detail'],
    ),
  ]) {
    testWidgets(
      'history detail uses only the authorized projection: $scenario',
      (tester) async {
        const locale = Locale('ar');
        useTranslations(locale);
        setScreenSize(tester, const Size(360, 850));
        final controller = cashierController();
        addTearDown(controller.close);
        final repository = _HistoryRepository(
          open: scenario.open,
          privileged: scenario.privileged,
        );
        await tester.pumpWidget(
          BlocProvider.value(
            value: controller.access,
            child: buildTestApp(
              locale: locale,
              textScale: 1.4,
              home: PosShiftHistoryDetailPage(
                session: 7,
                repository: repository,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(repository.requests, scenario.expected);
        expect(find.text(PosKeys.shiftHistoryDetail.ar), findsWidgets);
        if (scenario.open && !scenario.privileged) {
          expect(find.text(PosKeys.shiftCashierBlind.ar), findsOneWidget);
          expect(find.text(PosKeys.expected.ar), findsNothing);
        } else if (scenario.open) {
          expect(find.text(PosKeys.shiftBalances.ar), findsOneWidget);
        } else {
          expect(find.text(PosKeys.openingBalances.ar), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('shift detail waits for ready access and keeps an equivalent scope', (tester) async {
    useTranslations(const Locale('en'));
    setScreenSize(tester, const Size(900, 850));
    final controller = cashierController();
    final access = controller.access;
    final ready = access.state;
    var current = const AccessState(status: AccessStatus.loading);
    final states = StreamController<AccessState>.broadcast();
    addTearDown(states.close);
    when(() => access.state).thenAnswer((_) => current);
    when(() => access.stream).thenAnswer((_) => states.stream);
    final repository = _HistoryRepository(open: true, privileged: true);
    await tester.pumpWidget(BlocProvider.value(
      value: access,
      child: buildTestApp(home: PosShiftHistoryDetailPage(session: 7, repository: repository)),
    ));
    await tester.pump();
    expect(repository.requests, isEmpty);

    Future<void> switchAccess(AccessState next) async {
      current = next;
      states.add(next);
      await tester.pump();
      await tester.pump();
    }

    await switchAccess(ready);
    await tester.pumpAndSettle();
    expect(repository.requests, ['pos_shift_history_entry', 'pos_shift_balances']);
    expect(find.text(PosKeys.shiftBalances.en), findsOneWidget);

    await switchAccess(const AccessState(status: AccessStatus.loading));
    expect(find.text(PosKeys.shiftBalances.en), findsNothing);
    await switchAccess(ready);
    await tester.pumpAndSettle();
    expect(find.text(PosKeys.shiftBalances.en), findsOneWidget);
    expect(repository.requests, hasLength(2));

    await switchAccess(const AccessState());
    await tester.pumpAndSettle();
    expect(find.text(PosKeys.shiftBalances.en), findsNothing);
    expect(repository.requests, hasLength(2));
  });
}

class _Api extends Mock implements IApiClient {}

class _HistoryRepository extends PosRepository {
  _HistoryRepository({required this.open, required this.privileged})
    : super(_Api());

  final bool open, privileged;
  final requests = <String>[];

  PosJson get session => {
    'pos_session_id': 7,
    'branch_id': 1,
    'cashier_username': 'Cashier',
    'terminal_name': 'Till',
    'status': open ? 'OPEN' : 'CLOSED',
    'opened_at': '2026-12-26T08:00:00Z',
    'closed_at': open ? null : '2026-12-26T10:00:00Z',
    'invoices_count': 12,
    'can_view_balances': privileged,
  };

  @override
  Future<PosJson> rpc(String name, PosJson args) async {
    expect(args, {'p_session': 7});
    requests.add(name);
    switch (name) {
      case 'pos_shift_history_entry':
        return session;
      case 'pos_shift_balances':
        return {
          'session_id': 7,
          'lines': [
            {
              'currency_id': 3,
              'currency_code': 'TEST',
              'payment_method': 'CASH',
              'opening': '10',
              'receipts': '2.30',
              'payouts': '1',
              'change_given': '0',
              'expected': '11.30',
            },
          ],
        };
      case 'pos_closed_shift_detail':
        return {
          'session': session,
          'opening': [
            {
              'currency_id': 3,
              'currency_code': 'TEST',
              'decimal_places': 2,
              'amount': '125.50',
            },
          ],
          'receipts': [],
          'returns': [],
          'expenses': [],
          'reconciliations': [],
          'documents': [],
        };
    }
    throw StateError('Unexpected endpoint: $name');
  }
}
