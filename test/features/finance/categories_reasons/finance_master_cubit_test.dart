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

  test('public reference reads do not require a granted write permission', () async {
    await cubit.load();
    expect(repository.pageCalls, 1);
    expect(cubit.state.failure, isNull);
  });

  test('write fails closed until get_my_access is ready and grants manage', () async {
    const draft = FinanceMasterDraft(
      kind: FinanceMasterKind.expenseCategory,
      name: 'Office supplies',
    );
    final result = await cubit.save(draft);
    expect(result.isLeft(), isTrue);
    expect(repository.saveCalls, 0);
  });

  test('kind switch is applied to the server query and resets pagination', () async {
    await cubit.setKind(FinanceMasterKind.paymentReason);
    expect(repository.lastQuery?.kind, FinanceMasterKind.paymentReason);
    expect(repository.lastQuery?.page, 1);
  });
}
