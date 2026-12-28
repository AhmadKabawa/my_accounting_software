import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_lookups.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_allocation_plan.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_vouchers_repository.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/cubit/payment_editor_cubit.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/pages/payment_vouchers_screen.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/localized_app.dart';
import '../../purchasing/returns/return_fixture.dart';
import 'payment_fixture.dart';

class _Access extends Mock implements AccessRepository {}

class _Lookups extends VoucherRefs {
  final requests = <(String, Map<String, String>)>[];

  @override
  Future<List<Map<String, dynamic>>> rows(
    String table,
    String fields, [
    Map<String, String> filters = const {},
  ]) async {
    requests.add((table, filters));
    if (table == 'suppliers')
      return [
        {'party_id': 1},
      ];
    return [
      {
        'id': 7,
        'return_number': 'RET-7',
        'return_date': '2026-12-21',
        'currency_id': 1,
        'subtotal': filters['status'] == 'eq.DRAFT' ? '0' : '12.50',
        'original': {'exchange_rate': '1'},
      },
    ];
  }
}

void main() {
  test(
    'only the requested supplier DRAFT gets the calculated refund amount',
    () async {
      final refs = _Lookups();
      await refs.load();
      final expected = Money.parse('15.1234', 1);
      final supplier = await refs.returns(
        1,
        2,
        false,
        returnId: 7,
        amount: expected,
      );
      expect(refs.requests.single.$1, 'purchase_returns');
      expect(refs.requests.single.$2, {
        'suppliers.party_id': 'eq.1',
        'branch_id': 'eq.2',
        'status': 'eq.DRAFT',
        'id': 'eq.7',
        'settlement_method': 'eq.CASH_REFUND',
        'refund_payment_id': 'is.null',
      });
      expect(supplier.single.$1.id, 7);
      expect(supplier.single.$1.remaining, expected);
      expect(
        supplier.single.$1.documentKind,
        PaymentAllocationDocumentKind.purchaseReturn,
      );
      expect(
        await refs.returns(1, 2, false, returnId: 9, amount: expected),
        isEmpty,
      );
      expect(
        await refs.returns(
          1,
          2,
          false,
          returnId: 7,
          amount: Money.parse('1', 2),
        ),
        isEmpty,
      );

      final sales = await refs.returns(
        1,
        2,
        true,
        returnId: 7,
        amount: expected,
      );
      expect(refs.requests.last.$1, 'sales_returns');
      expect(refs.requests.last.$2, {
        'customers.party_id': 'eq.1',
        'branch_id': 'eq.2',
        'status': 'eq.POSTED',
        'refund_payment_id': 'is.null',
      });
      expect(
        sales.single.$1.documentKind,
        PaymentAllocationDocumentKind.salesReturn,
      );
      expect(sales.single.$1.remaining, Money.parse('12.50', 1));
      await refs.returns(1, 2, false);
      expect(refs.requests.last.$2['status'], 'eq.POSTED');
      expect(refs.requests.last.$2, isNot(contains('id')));
    },
  );

  test(
    'targeted supplier voucher produces a single incoming SUPPLIER_REFUND line',
    () async {
      final cubit = PaymentEditorCubit(
        VoucherRepo(),
        _Lookups(),
        1,
        type: PaymentVoucherType.refund,
        supplier: 5,
        returnId: 7,
        returnAmount: Money.parse('15.1234', 1),
      );
      addTearDown(cubit.close);
      await cubit.load();
      cubit.addLine();
      await cubit.setRefundDirection(true);
      final draft = cubit.draft();
      expect(cubit.customerRefund, isFalse);
      expect(draft.lines.single.lineType, PaymentLineType.supplierRefund);
      expect(draft.lines.single.direction, PaymentLineDirection.incoming);
      expect(draft.allocations.single.documentId, 7);
      expect(draft.allocations.single.settledAmount, Money.parse('15.1234', 1));
    },
  );

  testWidgets(
    'finance route opens the supplier voucher for the requested return',
    (tester) async {
      useTranslations(const Locale('en'));
      final repo = _Access();
      when(repo.getMyAccess).thenAnswer((_) async => Right(returnSnapshot()));
      final access = AccessCubit(getMyAccess: GetMyAccessUseCase(repo));
      await access.load();
      final lookups = _Lookups();
      sl.registerFactory<PaymentLookups>(() => lookups);
      sl.registerSingleton<PaymentVouchersRepository>(VoucherRepo());
      addTearDown(() async {
        await access.close();
        await sl.reset();
      });
      final home = Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => FinanceRoutes.launchSupplierRefund(
              context,
              returnId: 7,
              amount: Money.parse('15.1234', 1),
              branch: 1,
              supplierRoleId: 5,
            ),
            child: const Text('Open supplier refund'),
          ),
        ),
      );
      await tester.pumpWidget(
        BlocProvider.value(
          value: access,
          child: buildTestApp(home: home),
        ),
      );
      await tester.tap(find.text('Open supplier refund'));
      await tester.pumpAndSettle();
      expect(lookups.requests.last.$2['id'], 'eq.7');
      expect(find.text('RET-7'), findsWidgets);
      expect(find.text(K.direction.en), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
