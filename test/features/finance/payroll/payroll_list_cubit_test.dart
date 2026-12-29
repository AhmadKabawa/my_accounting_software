import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/finance/payroll/data/payroll_remote.dart';
import 'package:accounting_software/app/features/finance/payroll/domain/payroll.dart';
import 'package:accounting_software/app/features/finance/payroll/domain/payroll_query.dart';
import 'package:accounting_software/app/features/finance/payroll/presentation/payroll_list_cubit.dart';

class _Api extends Fake implements IApiClient {}
class _Remote extends PayrollRemote {
  _Remote() : super(_Api());
  final pending = <Completer<ApiResult<PayrollData>>>[];

  @override
  Future<ApiResult<PayrollData>> page(int branch, PayrollQuery query) {
    expect(branch, 4);
    final response = Completer<ApiResult<PayrollData>>();
    pending.add(response);
    return response.future;
  }
}

PayrollData _payload(int id, String month) => PayrollData.fromJson({
  'month': month,
  'business_date': '2026-12-28',
  'employee_count': 1,
  'accrual_count': id,
  'outstanding_count': id,
  'employees': [{'id': id, 'name': 'Employee $id', 'active': true}],
  'advances': [],
  'accounts': [],
  'currencies': [],
});

void main() {
  test('A-B-A list reads cannot mix metadata from an obsolete A request', () async {
    final remote = _Remote();
    final a = PayrollQuery(month: DateTime(2026, 12));
    final b = PayrollQuery(month: DateTime(2026, 11));
    final cubit = PayrollListCubit(remote, 4, a.month, FlashMessages());
    addTearDown(cubit.close);

    final first = cubit.load();
    final second = cubit.change(b);
    final third = cubit.change(a);

    final fresh = _payload(3, '2026-12-01');
    remote.pending[2].complete(ApiSuccess(fresh));
    await third;
    expect(cubit.data, same(fresh));
    expect(cubit.state.result!.items.single.id, 3);
    expect(cubit.canUseRows, isTrue);

    remote.pending[1].complete(ApiSuccess(_payload(2, '2026-11-01')));
    await second;
    remote.pending[0].complete(ApiSuccess(_payload(1, '2026-12-01')));
    await first;
    expect(cubit.data, same(fresh));
    expect(cubit.data!.accrualCount, 3);
    expect(cubit.state.result!.items.single.id, 3);
  });

  test('new month clears old monetary rows; refresh failure keeps only matching snapshot', () async {
    final remote = _Remote();
    final cubit = PayrollListCubit(remote, 4, DateTime(2026, 12), FlashMessages());
    addTearDown(cubit.close);

    final load = cubit.load();
    final first = _payload(1, '2026-12-01');
    remote.pending[0].complete(ApiSuccess(first));
    await load;

    final refresh = cubit.refresh();
    expect(cubit.data, same(first));
    expect(cubit.canUseRows, isFalse);
    remote.pending[1].complete(ApiFailure(ApiException.unknown()));
    await refresh;
    expect(cubit.data, same(first));
    expect(cubit.canUseRows, isFalse);

    final next = cubit.change(PayrollQuery(month: DateTime(2026, 11)));
    expect(cubit.data, isNull);
    expect(cubit.state.result, isNull);
    expect(cubit.canUseRows, isFalse);
    final second = _payload(2, '2026-11-01');
    remote.pending[2].complete(ApiSuccess(second));
    await next;
    expect(cubit.data, same(second));
    expect(cubit.state.result!.items.single.id, 2);
    expect(cubit.canUseRows, isTrue);
  });

  test('latest same-query refresh wins even when an older refresh returns last', () async {
    final remote = _Remote();
    final cubit = PayrollListCubit(remote, 4, DateTime(2026, 12), FlashMessages());
    addTearDown(cubit.close);
    final old = cubit.load();
    final latest = cubit.refresh();
    final current = _payload(2, '2026-12-01');
    remote.pending[1].complete(ApiSuccess(current));
    await latest;
    remote.pending[0].complete(ApiSuccess(_payload(1, '2026-12-01')));
    await old;
    expect(cubit.data, same(current));
    expect(cubit.state.result!.items.single.id, 2);
    expect(cubit.canUseRows, isTrue);
  });
}
