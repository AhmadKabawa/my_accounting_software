import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/dialogs/product_type_size_system_picker.dart';
import 'package:accounting_software/app/features/catalog/size_systems/shared/domain/size_status_filter.dart';
import 'package:accounting_software/app/features/catalog/size_systems/systems/domain/entity/size_system.dart';
import 'package:accounting_software/app/features/catalog/size_systems/systems/domain/entity/size_system_list_query.dart';
import 'package:accounting_software/app/features/catalog/size_systems/systems/domain/repositories/size_systems_repository.dart';
import 'package:accounting_software/app/features/catalog/size_systems/systems/domain/usecase/size_systems_use_cases.dart';
import '../../../../../helpers/screen_matrix.dart';

class _Repository implements SizeSystemsRepository {
  final queries = <SizeSystemListQuery>[];

  static const system = SizeSystem(
    id: 1,
    name: 'European',
    code: 'EU',
    isActive: true,
  );

  @override
  Future<Either<Failure, PaginatedResult<SizeSystem>>> getSizeSystems(
    SizeSystemListQuery query,
  ) async {
    queries.add(query);
    return Right(
      PaginatedResult(
        items: const [system],
        totalCount: 1,
        currentPage: query.page,
        totalPages: 1,
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('SizeSystem picker keeps its use case and page size 100', (
    tester,
  ) async {
    for (final width in [360.0, 600.0, 900.0, 1200.0]) {
      for (final direction in [TextDirection.rtl, TextDirection.ltr]) {
        for (final dark in [false, true]) {
          final repository = _Repository();
          sl.registerSingleton<GetSizeSystemsUseCase>(
            GetSizeSystemsUseCase(repository),
          );
          SizeSystem? picked;
          await pumpScreenMatrix(
            tester,
            width: width,
            direction: direction,
            dark: dark,
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () async {
                    picked = await pickProductTypeSizeSystem(context);
                  },
                  child: const Text('Pick size system'),
                ),
              ),
            ),
          );
          await tester.tap(find.text('Pick size system'));
          await tester.pumpAndSettle();

          expect(repository.queries.single.pageSize, 100);
          expect(repository.queries.single.status, SizeStatusFilter.active);
          final picker = tester.widget<CoreEntityPickerField<int>>(
            find.byType(CoreEntityPickerField<int>),
          );
          expect(picker.options.single.value, 1);
          picker.onChanged([1]);
          await tester.pumpAndSettle();
          expect(picked?.id, 1);

          await tester.pumpWidget(const SizedBox.shrink());
          await sl.unregister<GetSizeSystemsUseCase>();
        }
      }
    }
  });
}
