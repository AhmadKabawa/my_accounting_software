import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/presentation/cubit/product_preview_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/presentation/widgets/product_preview_column.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_snapshot_store.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product.dart';
import '../../../../../helpers/localized_app.dart';

class _MockAccessCubit extends Mock implements AccessCubit {}

Future<void> _awaitStage(Future<void> future, String stage) =>
    future.timeout(
      const Duration(seconds: 20),
      onTimeout: () => throw TestFailure('Preview test stalled at: $stage'),
    );

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets('mobile preview is collapsed and expands to show the product card', (tester) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final hub = ProductPreviewHub();
    final snapshots = ProductPreviewSnapshotStore(hub);
    final access = _MockAccessCubit();
    when(() => access.stream).thenAnswer((_) => const Stream<AccessState>.empty());
    when(() => access.can(const Permission('pricing.view'))).thenReturn(false);
    final cubit = ProductPreviewCubit(
      params: ProductPreviewCubitParams(
        snapshots: snapshots,
        productStatus: ProductStatus.draft,
        productName: 'Test product',
      ),
      accessCubit: access,
    );

    await _awaitStage(tester.pumpWidget(
      buildTestApp(
        theme: AppTheme.light(),
        locale: const Locale('en'),
        home: BlocProvider<ProductPreviewCubit>.value(
          value: cubit,
          child: const Scaffold(body: ProductPreviewColumn(isDesktop: false)),
        ),
      ),
    ), 'mobile initial mount');
    await _awaitStage(tester.pump(), 'mobile initial frame');

    expect(find.text('Test product'), findsOneWidget);
    expect(find.text('Price not set yet'), findsNothing);

    await _awaitStage(
      tester.tapAt(tester.getCenter(find.byType(InkWell).first)),
      'mobile expand tap',
    );
    await _awaitStage(tester.pump(), 'mobile expanded frame');

    expect(find.text('Test product'), findsNWidgets(2));
    expect(find.text('Price not set yet'), findsOneWidget);

    await _awaitStage(tester.pumpWidget(const SizedBox.shrink()), 'mobile unmount');
    await _awaitStage(cubit.close(), 'mobile cubit close');
    await _awaitStage(snapshots.close(), 'mobile snapshot store close');
    await _awaitStage(hub.close(), 'mobile hub close');
  });

  testWidgets('desktop preview keeps the product card visible', (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final hub = ProductPreviewHub();
    final snapshots = ProductPreviewSnapshotStore(hub);
    final access = _MockAccessCubit();
    when(() => access.stream).thenAnswer((_) => const Stream<AccessState>.empty());
    when(() => access.can(const Permission('pricing.view'))).thenReturn(true);
    final cubit = ProductPreviewCubit(
      params: ProductPreviewCubitParams(
        snapshots: snapshots,
        productStatus: ProductStatus.published,
        productName: 'Desktop product',
      ),
      accessCubit: access,
    );

    await _awaitStage(tester.pumpWidget(
      buildTestApp(
        theme: AppTheme.dark(),
        locale: const Locale('en'),
        home: BlocProvider<ProductPreviewCubit>.value(
          value: cubit,
          child: const Scaffold(body: ProductPreviewColumn(isDesktop: true)),
        ),
      ),
    ), 'desktop initial mount');
    await _awaitStage(tester.pump(), 'desktop initial frame');

    expect(find.text('Product preview'), findsOneWidget);
    expect(find.text('Desktop product'), findsOneWidget);
    expect(find.text('Price not set yet'), findsOneWidget);

    await _awaitStage(tester.pumpWidget(const SizedBox.shrink()), 'desktop unmount');
    await _awaitStage(cubit.close(), 'desktop cubit close');
    await _awaitStage(snapshots.close(), 'desktop snapshot store close');
    await _awaitStage(hub.close(), 'desktop hub close');
  });
}
