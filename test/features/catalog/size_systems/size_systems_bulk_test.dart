import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/features/catalog/size_systems/shared/domain/failures/size_system_failure_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/catalog/size_systems/groups/domain/entity/size_group.dart';
import 'package:accounting_software/app/features/catalog/size_systems/groups/domain/entity/size_group_list_query.dart';
import 'package:accounting_software/app/features/catalog/size_systems/groups/domain/usecase/size_groups_use_cases.dart';
import 'package:accounting_software/app/features/catalog/size_systems/groups/presentation/cubit/size_groups_list/size_groups_list_cubit.dart';
import 'package:accounting_software/app/features/catalog/size_systems/sizes/domain/entity/catalog_size.dart';
import 'package:accounting_software/app/features/catalog/size_systems/sizes/domain/entity/catalog_size_list_query.dart';
import 'package:accounting_software/app/features/catalog/size_systems/sizes/domain/usecase/sizes_use_cases.dart';
import 'package:accounting_software/app/features/catalog/size_systems/sizes/presentation/cubit/sizes_list/sizes_list_cubit.dart';
import 'package:accounting_software/app/features/catalog/size_systems/systems/domain/entity/size_system.dart';
import 'package:accounting_software/app/features/catalog/size_systems/systems/domain/entity/size_system_list_query.dart';
import 'package:accounting_software/app/features/catalog/size_systems/systems/domain/usecase/size_systems_use_cases.dart';
import 'package:accounting_software/app/features/catalog/size_systems/systems/presentation/cubit/size_systems_list/size_systems_list_cubit.dart';

class _GetSystems implements GetSizeSystemsUseCase {
  @override
  Future<Either<Failure, PaginatedResult<SizeSystem>>> call(
    SizeSystemListQuery params,
  ) async => const Right(
    PaginatedResult(items: [], totalCount: 0, currentPage: 1, totalPages: 0),
  );
}

class _SetSystemActive implements SetSizeSystemActiveUseCase {
  final calls = <SetSizeSystemActiveParams>[];
  @override
  Future<Either<Failure, Unit>> call(SetSizeSystemActiveParams params) async {
    calls.add(params);
    return const Right(unit);
  }
}

class _DeleteSystem implements DeleteSizeSystemUseCase {
  final ids = <int>[];
  @override
  Future<Either<Failure, Unit>> call(int params) async {
    ids.add(params);
    return const Right(unit);
  }
}

class _GetGroups implements GetSizeGroupsUseCase {
  @override
  Future<Either<Failure, PaginatedResult<SizeGroup>>> call(
    SizeGroupListQuery params,
  ) async => const Right(
    PaginatedResult(items: [], totalCount: 0, currentPage: 1, totalPages: 0),
  );
}

class _SetGroupActive implements SetSizeGroupActiveUseCase {
  final calls = <SetSizeGroupActiveParams>[];
  @override
  Future<Either<Failure, Unit>> call(SetSizeGroupActiveParams params) async {
    calls.add(params);
    return const Right(unit);
  }
}

class _DeleteGroup implements DeleteSizeGroupUseCase {
  final ids = <int>[];
  @override
  Future<Either<Failure, Unit>> call(int params) async {
    ids.add(params);
    return const Right(unit);
  }
}

class _GetSizes implements GetSizesUseCase {
  @override
  Future<Either<Failure, PaginatedResult<CatalogSize>>> call(
    CatalogSizeListQuery params,
  ) async => const Right(
    PaginatedResult(items: [], totalCount: 0, currentPage: 1, totalPages: 0),
  );
}

class _SetSizeActive implements SetSizeActiveUseCase {
  final calls = <SetSizeActiveParams>[];
  @override
  Future<Either<Failure, Unit>> call(SetSizeActiveParams params) async {
    calls.add(params);
    return const Right(unit);
  }
}

class _DeleteSize implements DeleteSizeUseCase {
  final ids = <int>[];
  @override
  Future<Either<Failure, Unit>> call(int params) async {
    ids.add(params);
    return const Right(unit);
  }
}

void main() {
  group('size systems bulk actions', () {
    test('bulk activate and deactivate call the status use case', () async {
      final setActive = _SetSystemActive();
      final cubit = SizeSystemsListCubit(
        get: _GetSystems(),
        setActive: setActive,
        delete: _DeleteSystem(),
        flashMessages: FlashMessages(),
      );
      final items = [_system(1, 0), _system(2, 0)];

      await cubit.activateBulk(items);
      await cubit.deactivateBulk(items);

      expect(setActive.calls.map((call) => call.isActive), [
        true,
        true,
        false,
        false,
      ]);
      await cubit.close();
    });

    test(
      'bulk delete deletes only eligible systems and reports rejected usage',
      () async {
        final delete = _DeleteSystem();
        final cubit = SizeSystemsListCubit(
          get: _GetSystems(),
          setActive: _SetSystemActive(),
          delete: delete,
          flashMessages: FlashMessages(),
        );

        final individual = await cubit.delete(_system(9, null));
        expect(individual.isLeft(), isTrue);
        expect(delete.ids, isEmpty);

        final result = await cubit.deleteBulk([
          _system(1, 0),
          _system(2, null),
          _system(3, 2),
        ]);

        expect(delete.ids, [1]);
        expect(result.successCount, 1);
        expect(result.failures.map((failure) => failure.item.id), [2, 3]);
        expect(result.failures.map((failure) => failure.reason.messageKey), [
          CommonKeys.deleteBlockedUsageUnknown,
          SizeSystemFailureKeys.systemInUse,
        ]);
        await cubit.close();
      },
    );
  });

  group('size groups bulk actions', () {
    test('bulk activate and deactivate call the status use case', () async {
      final setActive = _SetGroupActive();
      final cubit = SizeGroupsListCubit(
        sizeSystemId: 1,
        get: _GetGroups(),
        setActive: setActive,
        delete: _DeleteGroup(),
        flashMessages: FlashMessages(),
      );
      final items = [_group(1, sizes: 0, types: 0, usage: 0)];

      await cubit.activateBulk(items);
      await cubit.deactivateBulk(items);

      expect(setActive.calls.map((call) => call.isActive), [true, false]);
      await cubit.close();
    });

    test(
      'bulk delete rejects unknown and in-use groups without deleting them',
      () async {
        final delete = _DeleteGroup();
        final cubit = SizeGroupsListCubit(
          sizeSystemId: 1,
          get: _GetGroups(),
          setActive: _SetGroupActive(),
          delete: delete,
          flashMessages: FlashMessages(),
        );

        final individual = await cubit.delete(
          _group(9, sizes: null, types: 0, usage: 0),
        );
        expect(individual.isLeft(), isTrue);
        expect(delete.ids, isEmpty);

        final result = await cubit.deleteBulk([
          _group(1, sizes: 0, types: 0, usage: 0),
          _group(2, sizes: 0, types: 0, usage: null),
          _group(3, sizes: null, types: 1, usage: 0),
        ]);

        expect(delete.ids, [1]);
        expect(result.successCount, 1);
        expect(result.failures.map((failure) => failure.item.id), [2, 3]);
        expect(result.failures.map((failure) => failure.reason.messageKey), [
          CommonKeys.deleteBlockedUsageUnknown,
          SizeSystemFailureKeys.groupInUse,
        ]);
        await cubit.close();
      },
    );
  });

  group('catalog sizes bulk actions', () {
    test('bulk activate and deactivate call the status use case', () async {
      final setActive = _SetSizeActive();
      final cubit = SizesListCubit(
        sizeGroupId: 2,
        get: _GetSizes(),
        setActive: setActive,
        delete: _DeleteSize(),
        flashMessages: FlashMessages(),
      );
      final items = [_size(1, 0)];

      await cubit.activateBulk(items);
      await cubit.deactivateBulk(items);

      expect(setActive.calls.map((call) => call.isActive), [true, false]);
      await cubit.close();
    });

    test(
      'bulk delete rejects unknown and in-use sizes without deleting them',
      () async {
        final delete = _DeleteSize();
        final cubit = SizesListCubit(
          sizeGroupId: 2,
          get: _GetSizes(),
          setActive: _SetSizeActive(),
          delete: delete,
          flashMessages: FlashMessages(),
        );

        final individual = await cubit.delete(_size(9, null));
        expect(individual.isLeft(), isTrue);
        expect(delete.ids, isEmpty);

        final result = await cubit.deleteBulk([
          _size(1, 0),
          _size(2, null),
          _size(3, 4),
        ]);

        expect(delete.ids, [1]);
        expect(result.successCount, 1);
        expect(result.failures.map((failure) => failure.item.id), [2, 3]);
        expect(result.failures.map((failure) => failure.reason.messageKey), [
          CommonKeys.deleteBlockedUsageUnknown,
          SizeSystemFailureKeys.sizeInUse,
        ]);
        await cubit.close();
      },
    );
  });
}

SizeSystem _system(int id, int? groups) => SizeSystem(
  id: id,
  name: 'System $id',
  code: 'S$id',
  isActive: true,
  groupCount: groups,
);

SizeGroup _group(
  int id, {
  required int? sizes,
  required int? types,
  required int? usage,
}) => SizeGroup(
  id: id,
  sizeSystemId: 1,
  name: 'Group $id',
  code: 'G$id',
  isActive: true,
  sizeCount: sizes,
  productTypeCount: types,
  productUsageCount: usage,
);

CatalogSize _size(int id, int? products) => CatalogSize(
  id: id,
  sizeGroupId: 2,
  name: 'Size $id',
  code: 'Z$id',
  sortOrder: id * 10,
  isActive: true,
  productCount: products,
);
