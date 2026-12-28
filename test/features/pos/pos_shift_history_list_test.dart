import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/storage/shared_preferences/app_settings_manager.dart';
import 'package:accounting_software/app/features/pos/data/pos_repository.dart';
import 'package:accounting_software/app/features/pos/domain/pos_list_query.dart';
import 'package:accounting_software/app/features/pos/domain/pos_models.dart';
import 'package:accounting_software/app/features/pos/domain/pos_shift_history.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_read_list_cubit.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_shift_history_page.dart';

import '../../helpers/localized_app.dart';
import '../../helpers/memory_storage.dart';
import 'pos_cashier_test_fixture.dart';

void main() {
  setUpAll(() => registerFallbackValue(const Permission('test')));

  testWidgets('shift history sends every filter to the paged server query', (
    tester,
  ) async {
    const locale = Locale('en');
    useTranslations(locale);
    setScreenSize(tester, const Size(1200, 900));
    final controller = cashierController();
    final repository = _HistoryRepository();
    final messages = FlashMessages();
    sl.registerSingleton(AppSettingsManager(storage: MemoryStorage()));
    addTearDown(() async {
      messages.dispose();
      await controller.close();
      await sl.unregister<AppSettingsManager>();
    });
    await tester.pumpWidget(
      BlocProvider.value(
        value: controller.access,
        child: buildTestApp(
          locale: locale,
          direction: TextDirection.ltr,
          home: PosShiftHistoryPage(repository: repository, messages: messages),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final data = tester.element(
      find.byWidgetPredicate(
        (widget) =>
            widget
                is CrudDataSection<
                  PosShiftHistoryRecord,
                  PosListQuery,
                  PosReadListCubit<PosShiftHistoryRecord>
                >,
      ),
    );
    final cubit = data.read<PosReadListCubit<PosShiftHistoryRecord>>();

    await cubit.apply(
      PosListQuery(
        search: 'Till',
        cashier: 'synthetic-cashier',
        terminal: 8,
        status: 'CLOSED',
        from: DateTime(2026, 12, 25),
        through: DateTime(2026, 12, 27),
        page: 2,
        pageSize: 10,
        sort: PosListSort.closed,
      ),
    );
    await tester.pumpAndSettle();
    expect(
      repository.queries,
      contains({
        'search': 'Till',
        'cashier_id': 'synthetic-cashier',
        'terminal_id': 8,
        'status': 'CLOSED',
        'from': '2026-12-25',
        'through': '2026-12-27',
        'limit': 10,
        'offset': 10,
        'sort': 'closed_desc',
      }),
    );
    expect(cubit.state.result?.totalCount, 50);
    expect(tester.takeException(), isNull);
  });
}

class _Api extends Mock implements IApiClient {}

class _HistoryRepository extends PosRepository {
  _HistoryRepository() : super(_Api());
  final queries = <PosJson>[];

  @override
  Future<PosJson> rpc(String name, PosJson args) async {
    if (name == 'pos_shift_history_options') {
      return {'total_count': 0, 'rows': []};
    }
    expect(name, 'pos_shift_history');
    queries.add(args['p_query'] as PosJson);
    return {
      'total_count': 50,
      'open_count': 10,
      'rows': [
        {
          'pos_session_id': 7,
          'branch_id': 1,
          'terminal_name': 'Till',
          'cashier_username': 'Cashier',
          'opened_at': '2026-12-25T08:00:00Z',
          'closed_at': '2026-12-25T10:00:00Z',
          'status': 'CLOSED',
          'invoices_count': 17,
          'can_view_balances': false,
        },
      ],
    };
  }
}
