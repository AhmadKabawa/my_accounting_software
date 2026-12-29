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
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/storage/shared_preferences/app_settings_manager.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/features/finance/payroll/domain/payroll_query.dart';
import '../../../helpers/memory_storage.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_input.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/features/finance/payroll/data/payroll_remote.dart';
import 'package:accounting_software/app/features/finance/payroll/domain/payroll.dart';
import 'package:accounting_software/app/features/finance/payroll/presentation/payroll_keys.dart';
import 'package:accounting_software/app/features/finance/payroll/presentation/payroll_page.dart';

import '../../../helpers/localized_app.dart';
import '../../../helpers/screen_matrix.dart';

class _Access extends Mock implements AccessRepository {}

class _Api extends Mock implements IApiClient {}

class _Payroll extends PayrollRemote {
  _Payroll() : super(_Api());
  int reads = 0;
  bool paid = false;

  @override
  Future<ApiResult<PayrollData>> page(int branch, PayrollQuery query) =>
      read(branch, query.month);

  @override
  Future<ApiResult<PayrollData>> read(int branch, DateTime? month) async {
    expect(branch, 4);
    reads++;
    return ApiSuccess(
      PayrollData.fromJson({
        'month': '2026-12-01',
        'employee_count': 1,
        'accrual_count': 1,
        'outstanding_count': 1,
        'currency_totals': [
          {
            'currency_id': 1,
            'accrued': '30',
            'paid': paid ? '10' : '0',
            'outstanding': paid ? '20' : '30',
          },
        ],
        'business_date': '2026-12-25',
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
        'employees': [
          {
            'id': 7,
            'name': 'Employee A',
            'active': true,
            'amount': '30',
            'currency_id': 1,
            'due_day': 1,
            'accrual': {
              'id': 8,
              'due_on': '2026-12-01',
              'amount': '30',
              'currency_id': 1,
              'remaining': paid ? '20' : '30',
              'paid': paid ? '10' : '0',
            },
          },
        ],
        'accounts': [
          {'id': 9, 'name': 'Local cash', 'currency_id': 2},
        ],
        'advances': [
          {
            'id': 10,
            'employee_id': 7,
            'currency_id': 2,
            'remaining': '1550',
            'date': '2026-12-24',
          },
        ],
      }),
    );
  }

  @override
  Future<ApiResult<int>> move({
    required int branch,
    required int employee,
    required PayrollMovement movement,
    required DateTime date,
    required Money amount,
    required String request,
    int? accrual,
    int? account,
    int? advance,
  }) async {
    expect(
      (branch, employee, movement, accrual, account, advance),
      (4, 7, PayrollMovement.apply, 8, null, 10),
    );
    expect(amount, Money.parse('1550', 2));
    expect(date, DateTime(2026, 12, 25));
    expect(request, matches(RegExp(r'^[0-9a-f-]{36}$')));
    expect(paid, isFalse);
    paid = true;
    return const ApiSuccess(11);
  }
}

Future<void> _pump(
  WidgetTester tester,
  _Payroll remote,
  Set<Permission> permissions, {
  int? employee,
  double width = 1050,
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
        roles: [],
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
    height: 1600,
    direction: direction,
    dark: dark,
    home: BlocProvider.value(
      value: access,
      child: Scaffold(
        body: PayrollPage(
          remote: remote,
          messages: FlashMessages(),
          employee: employee,
        ),
      ),
    ),
  );
}

void main() {
  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final direction in TextDirection.values) {
      for (final dark in [false, true]) {
        testWidgets('monthly payroll at $width $direction dark=$dark', (
          tester,
        ) async {
          await _pump(
            tester,
            _Payroll(),
            {PayrollPage.read},
            width: width,
            direction: direction,
            dark: dark,
          );
          expect(find.text('Employee A'), findsWidgets);
        });
      }
    }
  }
  testWidgets('permissions gate confidential payroll before any request', (
    tester,
  ) async {
    final remote = _Payroll();
    await _pump(tester, remote, {const Permission('finance.payments')});
    expect(remote.reads, 0);
    expect(find.byType(CoreEntityPickerField<int>), findsNothing);
  });

  testWidgets('employee creation link requires HR and party management', (
    tester,
  ) async {
    final remote = _Payroll();
    await _pump(tester, remote, {
      const Permission('finance.manage'),
      const Permission('hr.view'),
      const Permission('hr.manage'),
      const Permission('parties.view'),
      const Permission('parties.manage'),
    });
    expect(find.text(PayrollKeys.addEmployee.en), findsOneWidget);
  });

  testWidgets('applying an advance refreshes the selected employee salary', (
    tester,
  ) async {
    final remote = _Payroll();
    await _pump(tester, remote, {
      const Permission('finance.manage'),
      const Permission('finance.payments'),
    }, employee: 7);
    await tester.tap(find.text(PayrollKeys.apply.en));
    await tester.pumpAndSettle();
    final pickers = tester.widgetList<CoreEntityPickerField<int>>(
      find.byType(CoreEntityPickerField<int>),
    );
    pickers.last.onChanged([10]);
    await tester.pumpAndSettle();
    final amount = find.descendant(
      of: find.byType(AppMoneyInput),
      matching: find.byType(TextFormField),
    );
    await tester.ensureVisible(amount);
    await tester.enterText(amount, '1550');
    final button = find.text(PayrollKeys.apply.en).last;
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(remote.paid, isTrue);
    expect(remote.reads, 2);
    expect(
      tester
          .widgetList<AppBatchedMoneyText>(find.byType(AppBatchedMoneyText))
          .any((widget) => widget.money == Money.parse('20', 1)),
      isTrue,
    );
  });
}
