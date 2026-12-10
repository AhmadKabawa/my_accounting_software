import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/app_enums.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/presentation/cubit/product_preview_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/presentation/widgets/product_preview_card.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/presentation/widgets/product_preview_column.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_snapshot_store.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product.dart';
import '../../../../../helpers/localized_app.dart';

class _MockAccessCubit extends Mock implements AccessCubit {}

Future<void> _disposePreviewHarness(
  WidgetTester tester,
  ProductPreviewCubit cubit,
  StreamController<AccessState> accessEvents,
  ProductPreviewSnapshotStore snapshots,
  ProductPreviewHub hub,
) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();

  // testWidgets runs in FakeAsync; close futures may need real microtask
  // progress, so dispose the harness inside runAsync after unmounting widgets.
  await tester.runAsync(() async {
    await cubit.close();
    await accessEvents.close();
    await snapshots.close();
    await hub.close();
  });
}

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets('mobile preview is collapsed and expands to show the product card', (tester) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final hub = ProductPreviewHub();
    final snapshots = ProductPreviewSnapshotStore(hub);
    final access = _MockAccessCubit();
    final accessEvents = StreamController<AccessState>.broadcast();
    when(() => access.stream).thenAnswer((_) => accessEvents.stream);
    when(() => access.can(const Permission('pricing.view'))).thenReturn(false);
    final cubit = ProductPreviewCubit(
      params: ProductPreviewCubitParams(
        snapshots: snapshots,
        productStatus: ProductStatus.draft,
        productName: 'Test product',
      ),
      accessCubit: access,
    );

    await tester.pumpWidget(
      buildTestApp(
        theme: AppTheme.light(),
        locale: const Locale('en'),
        home: BlocProvider<ProductPreviewCubit>.value(
          value: cubit,
          child: const Scaffold(body: ProductPreviewColumn(isDesktop: false)),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Test product'), findsOneWidget);
    expect(find.text('Price not set yet'), findsNothing);

    await tester.tapAt(tester.getCenter(find.byType(InkWell).first));
    await tester.pump();

    expect(find.text('Test product'), findsNWidgets(2));
    expect(find.text('Price not set yet'), findsOneWidget);

    await _disposePreviewHarness(
      tester,
      cubit,
      accessEvents,
      snapshots,
      hub,
    );
  });

  testWidgets('desktop preview keeps the product card visible', (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final hub = ProductPreviewHub();
    final snapshots = ProductPreviewSnapshotStore(hub);
    final access = _MockAccessCubit();
    final accessEvents = StreamController<AccessState>.broadcast();
    when(() => access.stream).thenAnswer((_) => accessEvents.stream);
    when(() => access.can(const Permission('pricing.view'))).thenReturn(true);
    final cubit = ProductPreviewCubit(
      params: ProductPreviewCubitParams(
        snapshots: snapshots,
        productStatus: ProductStatus.published,
        productName: 'Desktop product',
      ),
      accessCubit: access,
    );

    await tester.pumpWidget(
      buildTestApp(
        theme: AppTheme.dark(),
        locale: const Locale('en'),
        home: Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: 1200,
            child: SingleChildScrollView(
              child: BlocProvider<ProductPreviewCubit>.value(
                value: cubit,
                child: const ProductPreviewColumn(isDesktop: true),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final fullWidthCardSize = tester.getSize(find.byType(ProductPreviewCard));
    debugPrint('PRODUCT_PREVIEW_CARD_SIZE width=1200: $fullWidthCardSize');

    await tester.pumpWidget(
      buildTestApp(
        theme: AppTheme.dark(),
        locale: const Locale('en'),
        home: Builder(
          builder: (context) => Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: AppComponentSize.detailsPanelWidth.of(context),
              child: SingleChildScrollView(
                child: BlocProvider<ProductPreviewCubit>.value(
                  value: cubit,
                  child: const ProductPreviewColumn(isDesktop: true),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final panelCardSize = tester.getSize(find.byType(ProductPreviewCard));
    debugPrint('PRODUCT_PREVIEW_CARD_SIZE width=detailsPanel: $panelCardSize');

    expect(find.text('Product preview'), findsOneWidget);
    expect(find.text('Desktop product'), findsOneWidget);
    expect(find.text('Price not set yet'), findsOneWidget);

    await _disposePreviewHarness(
      tester,
      cubit,
      accessEvents,
      snapshots,
      hub,
    );
  });
}
