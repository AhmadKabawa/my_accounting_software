import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/keys/catalog_ui_keys.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/storage/shared_preferences/app_settings_manager.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/features/finance/deferred_expenses/domain/deferred_expense_query.dart';
import '../../../helpers/memory_storage.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_input.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/features/finance/deferred_expenses/data/deferred_expense_remote.dart';
import 'package:accounting_software/app/features/finance/deferred_expenses/domain/deferred_expense.dart';
import 'package:accounting_software/app/features/finance/deferred_expenses/presentation/deferred_expense_keys.dart';
import 'package:accounting_software/app/features/finance/deferred_expenses/presentation/deferred_expense_page.dart';

import '../../../helpers/localized_app.dart';
import '../../../helpers/screen_matrix.dart';

class _Access extends Mock implements AccessRepository {}

class _Api extends Mock implements IApiClient {}

class _Expenses extends DeferredExpenseRemote {
  _Expenses() : super(_Api());

  int reads = 0;
  Money? paid;

  @override
  Future<({DeferredExpenseBatch batch, List<DeferredExpense> rows})> page(
    int branch,
    DeferredExpenseQuery query,
  ) async {
    final batch = (await read(
      branch,
    )).when(success: (batch) => batch, failure: (error) => throw error);
    return (batch: batch, rows: batch.documents);
  }

  @override
  Future<ApiResult<DeferredExpenseBatch>> read(
    int branch, {
    int? before,
  }) async {
    expect(branch, 4);
    reads++;
    return ApiSuccess(
      DeferredExpenseBatch.fromJson({
        'business_date': '2026-12-25',
        'exact_count': 1,
        'open_count': 1,
        'settled_count': 0,
        'categories': [
          {'id': 5, 'name': 'Utilities'},
        ],
        'accounts': [
          {'id': 8, 'name': 'Main cash', 'currency_id': 1},
        ],
        'currencies': [
          {
            'id': 1,
            'code': 'USD',
            'active': true,
            'decimal_places': 2,
            'rounding_method': 'HALF_UP',
          },
          {
            'id': 2,
            'code': 'SYP',
            'active': true,
            'decimal_places': 0,
            'rounding_method': 'HALF_UP',
          },
        ],
        'documents': [
          {
            'id': 9,
            'notes': 'December electricity',
            'currency_id': 2,
            'expense_date': '2026-12-25',
            'amount': '3100',
            'remaining': paid == null ? '3100' : '1550',
          },
        ],
      }),
    );
  }

  @override
  Future<ApiResult<int>> settle({
    required int branch,
    required int accrual,
    required int account,
    required Money source,
    required DateTime date,
    required String requestId,
  }) async {
    expect((branch, accrual, account, date), (4, 9, 8, DateTime(2026, 12, 25)));
    expect(requestId, matches(RegExp(r'^[0-9a-f-]{36}$')));
    expect(paid, isNull);
    paid = source;
    return const ApiSuccess(12);
  }
}

Future<void> _pump(
  WidgetTester tester,
  _Expenses expenses,
  Set<Permission> permissions, {
  double width = 980,
  TextDirection direction = TextDirection.ltr,
  bool dark = false,
}) async {
  sl.registerSingleton<AppSettingsManager>(
    AppSettingsManager(storage: MemoryStorage()),
  );
  addTearDown(() => sl.unregister<AppSettingsManager>());
  useTranslations(Locale(direction == TextDirection.rtl ? 'ar' : 'en'));
  final repo = _Access();
  when(repo.getMyAccess).thenAnswer(
    (_) async => Right(
      AccessSnapshot(
        userId: 'user',
        username: 'operator',
        email: null,
        isSuperAdmin: false,
        roles: const [],
        permissions: permissions,
        branches: const [
          AccessBranch(
            id: 4,
            code: 'A',
            name: 'Branch',
            canView: true,
            canOperate: true,
          ),
        ],
        warehouses: const [],
        posTerminals: const [],
      ),
    ),
  );
  final access = AccessCubit(getMyAccess: GetMyAccessUseCase(repo));
  addTearDown(access.close);
  await access.load();
  await pumpScreenMatrix(
    tester,
    width: width,
    height: 1250,
    direction: direction,
    dark: dark,
    home: BlocProvider.value(
      value: access,
      child: Scaffold(
        body: DeferredExpensePage(remote: expenses, messages: FlashMessages()),
      ),
    ),
  );
}

void main() {
  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final direction in TextDirection.values) {
      for (final dark in [false, true]) {
        testWidgets('deferred expenses at $width $direction dark=$dark', (
          tester,
        ) async {
          final expenses = _Expenses();
          await _pump(
            tester,
            expenses,
            {const Permission('accounting.view')},
            width: width,
            direction: direction,
            dark: dark,
          );
          expect(find.byType(AppBatchedMoneyText), findsWidgets);
          expect(expenses.reads, 1);
        });
      }
    }
  }
  testWidgets('viewer sees the outstanding amount without a posting action', (
    tester,
  ) async {
    final expenses = _Expenses();
    await _pump(tester, expenses, {const Permission('accounting.view')});
    expect(find.byTooltip(CatalogUiKeys.moreActions.en), findsNothing);
    expect(
      tester
          .widgetList<AppBatchedMoneyText>(find.byType(AppBatchedMoneyText))
          .any((text) => text.money == Money.parse('3100', 2)),
      isTrue,
    );
    expect(find.byType(AppMoneyInput), findsNothing);
    expect(expenses.reads, 1);
  });

  testWidgets(
    'operator confirms a cash payment and reloads the foreign outstanding amount',
    (tester) async {
      final expenses = _Expenses();
      await _pump(tester, expenses, {
        DeferredExpensePage.accrue,
        DeferredExpensePage.pay,
      });
      final menu = find.byTooltip(CatalogUiKeys.moreActions.en);
      await tester.ensureVisible(menu);
      await tester.tap(menu);
      await tester.pumpAndSettle();
      await tester.tap(find.text(DeferredExpenseKeys.settle.en));
      await tester.pumpAndSettle();
      final selected = tester.widgetList<CoreEntityPickerField<int>>(
        find.byType(CoreEntityPickerField<int>),
      );
      selected
          .singleWhere((field) => field.options.any((item) => item.value == 8))
          .onChanged([8]);
      await tester.pumpAndSettle();

      final amount = find.descendant(
        of: find.byType(AppMoneyInput).last,
        matching: find.byType(TextFormField),
      );
      await tester.ensureVisible(amount);
      await tester.enterText(amount, '10');
      final settle = find.text(DeferredExpenseKeys.settle.en).last;
      await tester.ensureVisible(settle);
      await tester.tap(settle);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(find.text(DeferredExpenseKeys.confirmTarget.en));
      await tester.pumpAndSettle();

      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(expenses.paid, Money.parse('10', 1));
      expect(expenses.reads, 2);
      expect(
        tester
            .widgetList<AppBatchedMoneyText>(find.byType(AppBatchedMoneyText))
            .any((text) => text.money == Money.parse('1550', 2)),
        isTrue,
      );
    },
  );
}
