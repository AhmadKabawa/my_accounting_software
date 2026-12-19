import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_keys.dart';

class _UnusedApi implements IApiClient {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _DuplicateRemote extends FinanceMasterRemote {
  _DuplicateRemote() : super(_UnusedApi());

  @override
  Future<ApiResult<FinanceMasterRow>> save(
    FinanceMasterDraft draft,
    FinanceMasterRow? original,
  ) async => ApiFailure(ApiException.conflict(errorCode: '23505'));
}

void main() {
  test('SQLSTATE 23505 is mapped to the localized duplicate-code failure', () async {
    final repository = FinanceMasterRepositoryImpl(_DuplicateRemote());
    const draft = FinanceMasterDraft(
      kind: FinanceMasterKind.expenseCategory,
      name: 'Office supplies',
      code: 'OFFICE',
    );

    final result = await repository.save(draft);

    expect(
      result.fold((failure) => failure.messageKey, (_) => null),
      FinanceMasterKeys.duplicate,
    );
  });
}
