import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stepper/app_stepper.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/pages/product_wizard_page.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/localization/wizard_keys.dart';
import '../../../../helpers/localized_app.dart';

class _AccessRepository implements AccessRepository {
  @override
  Future<Either<Failure, AccessSnapshot>> getMyAccess() async => const Right(
    AccessSnapshot(
      userId: 'user',
      username: 'user',
      email: null,
      isSuperAdmin: false,
      roles: [],
      permissions: {},
      branches: [],
      warehouses: [],
      posTerminals: [],
    ),
  );
}

void main() {
  testWidgets('denied user sees permission state and no create controls', (
    tester,
  ) async {
    await sl.reset();
    useTranslations(const Locale('en'));
    setScreenSize(tester, const Size(900, 900));
    final access = AccessCubit(
      getMyAccess: GetMyAccessUseCase(_AccessRepository()),
    );
    sl.registerSingleton<AccessCubit>(access);

    await tester.pumpWidget(buildTestApp(home: const ProductWizardPage()));
    await tester.pumpAndSettle();

    expect(find.byType(AppEmptyState), findsOneWidget);
    expect(find.text(ProductWizardKeys.permissionTitle.en), findsOneWidget);
    expect(find.byType(AppTextField), findsNothing);
    expect(find.byType(AppStepper), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await access.close();
    await sl.reset();
  });
}
