import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/runtime/product_details_runtime.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_command.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_result.dart';
import 'package:accounting_software/app/features/catalog/products/domain/repositories/product_definition_repository.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/save_product_definition_use_case.dart';

class _UnusedAccessRepository implements AccessRepository {
  @override
  Future<Either<Failure, AccessSnapshot>> getMyAccess() async =>
      throw UnimplementedError('Access is not loaded in this runtime test');
}

class _UnusedSaveRepository implements ProductDefinitionRepository {
  @override
  Future<Either<Failure, String>> suggestModelCode(int? brandId) async =>
      throw UnimplementedError('Model-code suggestions are not used here');

  @override
  Future<Either<Failure, ProductDefinitionSaveResult>> save(
    ProductDefinitionSaveCommand command,
  ) async =>
      throw UnimplementedError('Saving is not part of this runtime test');
}

void main() {
  test(
    'scope retains the exact runtime preview hub and events closed by runtime',
    () async {
      final access = AccessCubit(
        getMyAccess: GetMyAccessUseCase(_UnusedAccessRepository()),
      );
      final runtime = ProductDetailsRuntime(
        productId: 41,
        accessCubit: access,
        saveProductDefinition: SaveProductDefinitionUseCase(
          _UnusedSaveRepository(),
        ),
        cleanupStoragePaths: (_) async {},
      );
      final previewDone = Completer<void>();
      final eventsDone = Completer<void>();
      runtime.scope.previewHub!.stream.listen(
        (_) {},
        onDone: () => previewDone.complete(),
      );
      runtime.scope.events!.stream.listen(
        (_) {},
        onDone: () => eventsDone.complete(),
      );

      expect(identical(runtime.scope.previewHub, runtime.previewHub), isTrue);
      expect(identical(runtime.scope.events, runtime.events), isTrue);

      await runtime.close();
      await Future.wait([previewDone.future, eventsDone.future]);
      await access.close();
    },
  );
}
