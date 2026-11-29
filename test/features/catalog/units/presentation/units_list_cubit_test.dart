import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/catalog/units/domain/entity/catalog_unit.dart';
import 'package:accounting_software/app/features/catalog/units/domain/entity/unit_draft.dart';
import 'package:accounting_software/app/features/catalog/units/domain/entity/unit_list_query.dart';
import 'package:accounting_software/app/features/catalog/units/domain/entity/unit_stats.dart';
import 'package:accounting_software/app/features/catalog/units/domain/repositories/units_repository.dart';
import 'package:accounting_software/app/features/catalog/units/domain/usecase/delete_unit_use_case.dart';
import 'package:accounting_software/app/features/catalog/units/domain/usecase/get_units_use_case.dart';
import 'package:accounting_software/app/features/catalog/units/domain/usecase/set_unit_active_use_case.dart';
import 'package:accounting_software/app/features/catalog/units/presentation/cubit/units_list/units_list_cubit.dart';
import 'package:accounting_software/app/features/catalog/units/presentation/localization/units_keys.dart';

void main() {
  test('beforeDelete rejects unknown and positive usage but allows zero', () {
    final repository = _UnitsRepository();
    final cubit = UnitsListCubit(
      getUnits: GetUnitsUseCase(repository),
      setUnitActive: SetUnitActiveUseCase(repository),
      deleteUnit: DeleteUnitUseCase(repository),
      flashMessages: FlashMessages(),
    );
    addTearDown(cubit.close);

    expect(
      cubit.beforeDelete(_unit(usageCount: null))?.messageKey,
      UnitsKeys.unknownUsage,
    );
    expect(
      cubit.beforeDelete(_unit(usageCount: 2))?.messageKey,
      UnitsKeys.inUse,
    );
    expect(cubit.beforeDelete(_unit(usageCount: 0)), isNull);
  });
}

CatalogUnit _unit({required int? usageCount}) => CatalogUnit(
  id: 1,
  name: 'Piece',
  symbol: 'pc',
  type: UnitType.piece,
  isActive: true,
  usageCount: usageCount,
);

class _UnitsRepository implements UnitsRepository {
  @override
  Future<Either<Failure, UnitStats>> getUnitStats() =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, PaginatedResult<CatalogUnit>>> getUnits(
    UnitListQuery query,
  ) => throw UnimplementedError();

  @override
  Future<Either<Failure, CatalogUnit>> createUnit(UnitDraft draft) =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, CatalogUnit>> updateUnit({
    required int id,
    required UnitDraft draft,
  }) => throw UnimplementedError();

  @override
  Future<Either<Failure, Unit>> setUnitActive({
    required int id,
    required bool isActive,
  }) => throw UnimplementedError();

  @override
  Future<Either<Failure, Unit>> deleteUnit(int id) =>
      throw UnimplementedError();
}
