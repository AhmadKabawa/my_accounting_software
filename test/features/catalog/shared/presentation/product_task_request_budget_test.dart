import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_context.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_context_repository.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/variant_scope.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_module.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_task_keys.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_task_screen.dart';
import '../../../../helpers/localized_app.dart';

class _Access extends Mock implements AccessCubit {}

class _ContextRepository extends Fake implements ProductContextRepository {
  int calls = 0;
  @override
  Future<Either<Failure, ProductContext>> get(int productId) async {
    calls++;
    return Right(
      ProductContext(
        id: productId,
        name: 'Test model',
        modelCode: 'M1',
        status: 'published',
        activeCount: 1,
        inactiveCount: 0,
        colors: const [],
        sizes: const [],
        variants: const [],
      ),
    );
  }
}

void main() {
  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final direction in TextDirection.values) {
      for (final dark in [false, true]) {
        testWidgets('one context + one module: $width $direction dark=$dark', (
          tester,
        ) async {
          tester.view.physicalSize = Size(width, 900);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          final access = _Access();
          const view = Permission('costs.view');
          const act = Permission('costs.manage');
          when(() => access.state).thenReturn(const AccessState());
          when(() => access.stream).thenAnswer((_) => const Stream.empty());
          when(() => access.can(view)).thenReturn(true);
          when(() => access.can(act)).thenReturn(false);
          final repository = _ContextRepository();
          var moduleCalls = 0;
          final locale = direction == TextDirection.rtl
              ? const Locale('ar')
              : const Locale('en');
          useTranslations(locale);
          final module = ProductModule(
            id: 'cost',
            title: ProductTaskKeys.accountingCost,
            view: view,
            act: act,
            scopes: const {VariantScopeKind.wholeProduct},
            load: (_) async {
              moduleCalls++;
              return const Right<Failure, Object?>(null);
            },
            buildPanel: (request, _) {
              expect(request.readOnly, isTrue);
              return const SizedBox.shrink();
            },
            activityModule: 'cost',
          );
          await tester.pumpWidget(
            buildTestApp(
              locale: locale,
              direction: direction,
              theme: dark ? AppTheme.dark() : AppTheme.light(),
              home: Scaffold(
                body: ProductTaskScreen(
                  productId: 7,
                  module: module,
                  access: access,
                  repository: repository,
                  initialScope: const WholeProduct<int>(),
                  onClose: () {},
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(repository.calls, 1);
          expect(moduleCalls, 1);
          expect(find.text('Test model'), findsOneWidget);
          expect(tester.takeException(), isNull);
        });
      }
    }
  }

  testWidgets('denied task dispatches no context or module request', (
    tester,
  ) async {
    final access = _Access();
    const view = Permission('costs.view');
    const act = Permission('costs.manage');
    when(() => access.state).thenReturn(const AccessState());
    when(() => access.stream).thenAnswer((_) => const Stream.empty());
    when(() => access.can(view)).thenReturn(false);
    when(() => access.can(act)).thenReturn(false);
    final repository = _ContextRepository();
    useTranslations(const Locale('en'));
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: ProductTaskScreen(
            productId: 7,
            module: ProductModule(
              id: 'cost',
              title: ProductTaskKeys.accountingCost,
              view: view,
              act: act,
              scopes: const {},
              load: (_) async => throw StateError('forbidden'),
              buildPanel: (_, _) => const SizedBox.shrink(),
              activityModule: 'cost',
            ),
            access: access,
            repository: repository,
            initialScope: const WholeProduct<int>(),
            onClose: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(repository.calls, 0);
    expect(tester.takeException(), isNull);
  });
}
