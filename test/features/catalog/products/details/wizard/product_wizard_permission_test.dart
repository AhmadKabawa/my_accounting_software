import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stepper/app_stepper.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/pages/product_wizard_page.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/localization/wizard_keys.dart';
import '../../../../../helpers/localized_app.dart';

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
  testWidgets(
    'denied user sees permission state and no create controls across layouts',
    (tester) async {
      useTranslations(const Locale('en'));
      final sizes = [
        const Size(360, 800),
        const Size(600, 900),
        const Size(900, 900),
        const Size(1200, 900),
      ];

      for (final size in sizes) {
        for (final direction in [TextDirection.rtl, TextDirection.ltr]) {
          for (final dark in [false, true]) {
            await sl.reset();
            tester.view.physicalSize = size;
            tester.view.devicePixelRatio = 1;
            final access = AccessCubit(
              getMyAccess: GetMyAccessUseCase(_AccessRepository()),
            );
            sl.registerSingleton<AccessCubit>(access);

            await tester.pumpWidget(
              buildTestApp(
                direction: direction,
                theme: dark ? AppTheme.dark() : AppTheme.light(),
                home: const ProductWizardPage(),
              ),
            );
            await tester.pumpAndSettle();

            expect(find.byType(AppEmptyState), findsOneWidget);
            expect(
              find.text(ProductWizardKeys.permissionTitle.en),
              findsOneWidget,
            );
            expect(find.byType(AppTextField), findsNothing);
            expect(find.byType(AppStepper), findsNothing);
            expect(tester.takeException(), isNull);

            await tester.pumpWidget(const SizedBox.shrink());
            await access.close();
          }
        }
      }
      await sl.reset();
      tester.view.reset();
    },
  );
}
