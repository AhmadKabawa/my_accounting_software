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
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_input.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/features/finance/payroll/data/payroll_remote.dart';
import 'package:accounting_software/app/features/finance/payroll/domain/payroll.dart';
import 'package:accounting_software/app/features/finance/payroll/presentation/payroll_action_form.dart';
import 'package:accounting_software/app/features/finance/payroll/presentation/payroll_keys.dart';
import 'package:accounting_software/app/features/finance/payroll/presentation/payroll_page.dart';

import '../../../helpers/localized_app.dart';

class _Access extends Mock implements AccessRepository {}

class _Api extends Mock implements IApiClient {}

class _Payroll extends PayrollRemote {
  _Payroll() : super(_Api());
  int reads = 0;
  bool paid = false;

  @override
  Future<ApiResult<PayrollData>> read(int branch, DateTime? month) async {
    expect(branch, 4);
    reads++;
    return ApiSuccess(
      PayrollData.fromJson({
        'month': '2026-12-01',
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
  Set<Permission> permissions,
) async {
  setScreenSize(tester, const Size(1050, 1600));
  useTranslations(const Locale('en'));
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
  await tester.pumpWidget(
    buildTestApp(
      home: BlocProvider.value(
        value: access,
        child: Scaffold(body: PayrollPage(remote: remote)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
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
    });
    final employee = tester.widget<CoreEntityPickerField<int>>(
      find.byType(CoreEntityPickerField<int>),
    );
    employee.onChanged([7]);
    await tester.pumpAndSettle();
    final actions = tester.widget<CoreEntityPickerField<PayrollFormAction>>(
      find.byType(CoreEntityPickerField<PayrollFormAction>),
    );
    actions.onChanged([PayrollFormAction.apply]);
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
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(remote.paid, isTrue);
    expect(remote.reads, 2);
    expect(
      tester
          .widgetList<AppMoneyText>(find.byType(AppMoneyText))
          .any((widget) => widget.money == Money.parse('20', 1)),
      isTrue,
    );
  });
}
