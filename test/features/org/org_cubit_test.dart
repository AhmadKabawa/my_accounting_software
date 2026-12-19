import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/features/org/presentation/org_screen.dart';
import 'package:accounting_software/app/features/org/presentation/org_keys.dart';
import '../../helpers/localized_app.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/org/domain/org_models.dart';
import 'package:accounting_software/app/features/org/domain/org_repository.dart';
import 'package:accounting_software/app/features/org/presentation/org_cubit.dart';

const _branch = Branch(id: 1, code: 'B1', name: 'Branch', isActive: true);
const _damaged = Warehouse(
  id: 10, branchId: 1, code: 'D', name: 'Damaged',
  type: WarehouseType.damaged, isSellable: false,
  isOnlineFulfillment: false, isActive: true,
);

PaginatedResult<T> _page<T>(List<T> items) => PaginatedResult(
  items: items, totalCount: items.length, currentPage: 1, totalPages: 1,
);

class _FakeRepository implements OrgRepository {
  int readCount = 0;
  int writeCount = 0;
  final scopes = <int?>[];
  int damagedCount = 1;
  bool countFails = false;
  Completer<Either<Failure, PaginatedResult<Branch>>>? nextBranches;

  @override
  Future<Either<Failure, PaginatedResult<Branch>>> branches(
    OrgQuery query, {
    int? branchId,
  }) async {
    readCount++;
    final pending = nextBranches;
    nextBranches = null;
    if (pending != null) return pending.future;
    return Right(_page([_branch]));
  }

  @override
  Future<Either<Failure, PaginatedResult<Warehouse>>> warehouses(
    OrgQuery query, {
    required int? branchId,
  }) async {
    scopes.add(branchId);
    return Right(_page(branchId == 1 ? [_damaged] : <Warehouse>[]));
  }

  @override
  Future<Either<Failure, Branch>> createBranch(BranchDraft draft) async {
    writeCount++;
    return const Right(_branch);
  }

  @override
  Future<Either<Failure, Branch>> updateBranch(int id, BranchDraft draft) =>
      createBranch(draft);

  @override
  Future<Either<Failure, Warehouse>> createWarehouse(
    WarehouseDraft draft,
  ) async {
    writeCount++;
    return const Right(_damaged);
  }

  @override
  Future<Either<Failure, Warehouse>> updateWarehouse(
    int id, WarehouseDraft draft,
  ) => createWarehouse(draft);

  @override
  Future<Either<Failure, Unit>> branchActive(int id, bool active) async {
    writeCount++;
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> warehouseActive(int id, bool active) =>
      branchActive(id, active);

  @override
  Future<Either<Failure, int>> activeDamagedCount(int branchId) async =>
      countFails ? const Left(NetworkFailure()) : Right(damagedCount);
}

void main() {
  late _FakeRepository repository;
  late OrgCubit cubit;
  late bool read;
  late bool write;
  late bool central;

  setUp(() {
    repository = _FakeRepository();
    read = true;
    write = true;
    central = false;
    cubit = OrgCubit(
      repository: repository, canRead: () => read,
      canManage: () => write, canCentral: () => central,
    );
  });

  tearDown(() => cubit.close());

  test('access failure is fail-closed without data reads', () async {
    read = false;
    await cubit.load();
    expect(repository.readCount, 0);
    expect(cubit.state.branches.failure, isA<PermissionFailure>());
  });

  test('read-only users cannot mutate even by calling the cubit', () async {
    write = false;
    await cubit.load();
    await cubit.saveBranch(const BranchDraft(code: 'B', name: 'Branch'));
    await cubit.setBranchActive(_branch, false);
    expect(repository.readCount, 1);
    expect(repository.writeCount, 0);
    expect(cubit.state.writeFailure, isA<PermissionFailure>());
  });

  test('warehouses are loaded in the selected branch scope', () async {
    await cubit.expand(1);
    expect(repository.scopes, [1]);
    expect(cubit.state.warehouses.result?.items, [_damaged]);
    await cubit.expand(null);
    expect(repository.scopes, [1]);
    central = true;
    await cubit.expand(null);
    expect(repository.scopes, [1, null]);
    expect(cubit.state.warehouses.result?.items, isEmpty);
  });

  test('last DAMAGED warning uses a server count and is conservative',
      () async {
    expect(await cubit.risksDamagedReceipt(_damaged), isTrue);
    repository.damagedCount = 2;
    expect(await cubit.risksDamagedReceipt(_damaged), isFalse);
    repository.countFails = true;
    expect(await cubit.risksDamagedReceipt(_damaged), isTrue);
  });

  test('new search invalidates an in-flight older request immediately',
      () async {
    final pending = Completer<Either<Failure, PaginatedResult<Branch>>>();
    repository.nextBranches = pending;
    final older = cubit.loadBranches();
    cubit.searchBranches('new');
    pending.complete(Right(_page([_branch])));
    await older;
    expect(cubit.state.branches.query.search, 'new');
    expect(cubit.state.branches.result, isNull);
    await cubit.loadBranches();
    expect(cubit.state.branches.query.search, 'new');
    expect(cubit.state.branches.result?.items, [_branch]);
  });

  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final direction in TextDirection.values) {
      for (final brightness in Brightness.values) {
        testWidgets('branch list $width $direction $brightness', (tester) async {
          setScreenSize(tester, Size(width, 900));
          final locale = direction == TextDirection.rtl
              ? const Locale('ar') : const Locale('en');
          useTranslations(locale);
          write = false;
          await cubit.load();
          await tester.pumpWidget(buildTestApp(
            home: BlocProvider.value(value: cubit, child: const OrgScreen()),
            locale: locale,
            direction: direction,
            theme: brightness == Brightness.dark
                ? AppTheme.dark() : AppTheme.light(),
          ));
          await tester.pumpAndSettle();
          expect(find.text(_branch.name), findsOneWidget);
          final add = direction == TextDirection.rtl
              ? OrgKeys.addBranch.ar : OrgKeys.addBranch.en;
          expect(find.text(add), findsNothing);
          final show = direction == TextDirection.rtl
              ? OrgKeys.showWarehouses.ar : OrgKeys.showWarehouses.en;
          await tester.ensureVisible(find.text(show));
          await tester.tap(find.text(show));
          await tester.pumpAndSettle();
          expect(find.text(_damaged.name), findsWidgets);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
        });
      }
    }
  }
}
