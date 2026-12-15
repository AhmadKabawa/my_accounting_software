import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_split_button.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/di/product_sales_units_variant_split_button.dart';
import '../../../../../helpers/localized_app.dart';

class _UnusedAccessRepository implements AccessRepository {
  @override
  Future<Either<Failure, AccessSnapshot>> getMyAccess() async =>
      Left(NetworkFailure());
}

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  late AccessCubit accessCubit;

  setUp(() async {
    await sl.reset();
    accessCubit = AccessCubit(
      getMyAccess: GetMyAccessUseCase(_UnusedAccessRepository()),
    );
    sl.registerSingleton<AccessCubit>(accessCubit);
  });

  tearDown(() async {
    await sl.reset();
    await accessCubit.close();
  });

  testWidgets('read-only scope disables variant creation and hides mutation actions', (
    tester,
  ) async {
    final registry = ProductDraftRegistry();
    final scope = ProductDetailsScope(
      productId: 7,
      readOnly: true,
      canManage: true,
      registry: registry,
    );
    addTearDown(() {
      scope.dispose();
      registry.dispose();
    });

    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: ProductSalesUnitsVariantSplitButton(
            scope: scope,
            variants: null,
          ),
        ),
      ),
    );

    final splitButton = tester.widget<AppSplitButton>(
      find.byType(AppSplitButton),
    );
    expect(splitButton.onPressed, isNull);
    expect(splitButton.entries, isEmpty);
    expect(tester.takeException(), isNull);
  });
}
