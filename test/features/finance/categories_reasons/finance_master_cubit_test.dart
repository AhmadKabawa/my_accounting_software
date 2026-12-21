import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_models.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_repository.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_cubit.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_keys.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_list_config.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_list_actions.dart';

class _AccessRepository implements AccessRepository {
  @override
  Future<Either<Failure, AccessSnapshot>> getMyAccess() async =>
      const Left(PermissionFailure());
}

class _Repository implements FinanceMasterRepository {
  int pageCalls = 0;
  int saveCalls = 0;
  FinanceMasterQuery? lastQuery;

  @override
  Future<Either<Failure, PaginatedResult<FinanceMasterRow>>> page(
    FinanceMasterQuery query,
  ) async {
    pageCalls++;
    lastQuery = query;
    return Right(PaginatedResult(
      items: const [],
      totalCount: 0,
      currentPage: query.page,
      totalPages: 0,
    ));
  }

  @override
  Future<Either<Failure, List<FinanceGlAccount>>> glAccounts() async =>
      const Right([]);

  @override
  Future<Either<Failure, FinanceMasterRow>> save(
    FinanceMasterDraft draft, {
    FinanceMasterRow? original,
  }) async {
    saveCalls++;
    return const Left(UnexpectedFailure());
  }

  @override
  Future<Either<Failure, FinanceMasterRow>> setActive(
    FinanceMasterRow row,
    bool active,
  ) async => const Left(UnexpectedFailure());

  @override
  Future<Either<Failure, List<FinanceMasterRow>>> paymentReasons({
    required String appliesTo,
    String? paymentType,
  }) async => const Right([]);
}

void main() {
  late AccessCubit access;
  late _Repository repository;
  late FinanceMasterCubit cubit;

  setUp(() {
    access = AccessCubit(getMyAccess: GetMyAccessUseCase(_AccessRepository()));
    repository = _Repository();
    cubit = FinanceMasterCubit(repository, access, FlashMessages());
  });

  tearDown(() async {
    await cubit.close();
    await access.close();
  });

  test(
    'public reference reads do not require a granted write permission',
    () async {
    await cubit.load();
    expect(repository.pageCalls, 1);
    expect(cubit.state.failure, isNull);
  });

  test('manage and delete remain unavailable without write permission', () {
    expect(cubit.canManage, isFalse);
    expect(
      cubit.canDelete(const FinanceMasterRow(
        id: 1,
        kind: FinanceMasterKind.expenseCategory,
        name: 'Office',
        active: true,
      )),
      isFalse,
    );
  });

  test(
    'write fails closed until get_my_access is ready and grants manage',
    () async {
    const draft = FinanceMasterDraft(
      kind: FinanceMasterKind.expenseCategory,
      name: 'Office supplies',
    );
    final result = await cubit.save(draft);
    expect(result.isLeft(), isTrue);
    expect(repository.saveCalls, 0);
  });

  test(
    'kind switch clears incompatible filters and preserves search',
    () async {
    await cubit.setQuery(const FinanceMasterQuery(
      kind: FinanceMasterKind.paymentReason,
      search: 'Supplier',
      active: true,
      appliesTo: 'PAYMENT',
      paymentType: 'SUPPLIER_PAYMENT',
    ));

    await cubit.setKind(FinanceMasterKind.expenseCategory);

    expect(repository.lastQuery?.kind, FinanceMasterKind.expenseCategory);
    expect(repository.lastQuery?.page, 1);
    expect(repository.lastQuery?.search, 'Supplier');
    expect(repository.lastQuery?.active, isNull);
    expect(repository.lastQuery?.appliesTo, isNull);
    expect(repository.lastQuery?.paymentType, isNull);
    expect(repository.lastQuery?.paymentTypeUnset, isFalse);
  });

  test('kind selects the matching add/search labels and sort options', () {
    final list = config(() => cubit, FinanceMasterKind.expenseCategory);
    const category = FinanceMasterQuery();
    const reason = FinanceMasterQuery(
      kind: FinanceMasterKind.paymentReason,
    );

    expect(list.addLabelFor(category), FinanceMasterKeys.addCategory);
    expect(list.searchHintFor(category), FinanceMasterKeys.searchCategories);
    expect(list.addLabelFor(reason), FinanceMasterKeys.addReason);
    expect(list.searchHintFor(reason), FinanceMasterKeys.searchReasons);
    expect(
      list.sort.optionsFor(category, cubit).map((option) => option.key),
      [
        FinanceMasterSort.name.name,
        FinanceMasterSort.code.name,
        FinanceMasterSort.status.name,
      ],
    );
    expect(
      list.sort.optionsFor(reason, cubit).map((option) => option.key),
      [
        FinanceMasterSort.name.name,
        FinanceMasterSort.code.name,
        FinanceMasterSort.status.name,
        FinanceMasterSort.paymentType.name,
      ],
    );
  });

  test('summary-card selection preserves other dimensions', () {
    const current = FinanceMasterQuery(
      kind: FinanceMasterKind.paymentReason,
      active: true,
      appliesTo: 'PAYMENT',
      paymentType: 'SUPPLIER_PAYMENT',
    );

    final selected = financeMasterQueryForStat(current, 'applies:ADJUSTMENT');

    expect(selected.active, isTrue);
    expect(selected.appliesTo, 'ADJUSTMENT');
    expect(selected.paymentType, 'SUPPLIER_PAYMENT');
    expect(selected.paymentTypeUnset, isFalse);
    expect(selected.page, 1);
  });
  test('payment unset and concrete values are mutually exclusive', () {
    const current = FinanceMasterQuery(
      kind: FinanceMasterKind.paymentReason,
      active: true,
      paymentType: 'REFUND',
    );
    final unset = financeMasterQueryForStat(current, 'payment:unset');
    expect(unset.paymentType, isNull);
    expect(unset.paymentTypeUnset, isTrue);
    expect(unset.active, isTrue);
    final concrete = financeMasterQueryForStat(unset, 'payment:REFUND');
    expect(concrete.paymentTypeUnset, isFalse);
    expect(concrete.paymentType, 'REFUND');
    expect(financeMasterQueryForStat(concrete, 'payment:REFUND').paymentType, isNull);
  });

}
