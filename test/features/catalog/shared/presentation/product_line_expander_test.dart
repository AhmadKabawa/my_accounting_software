import 'dart:async';
import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_variant_facts_repository.dart';

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_context.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_context_repository.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/line/product_line_expander.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/localized_app.dart';

class _Access extends Mock implements AccessCubit {}

class _ContextRepository extends Fake implements ProductContextRepository {
  final request = Completer<Either<Failure, ProductContext>>();
  final requestedIds = <int>[];

  @override
  void invalidate(int productId) {}

  @override
  Future<Either<Failure, ProductContext>> get(int productId) {
    requestedIds.add(productId);
    return request.future;
  }
}

class _FactsRepository extends Fake implements ProductVariantFactsRepository {
  final refresh = Completer<Either<Failure, Map<int, ProductVariantFacts>>>();
  int calls = 0;

  @override
  Future<Either<Failure, Map<int, ProductVariantFacts>>> load(
    int productId, {
    required int? branchId,
    int? priceListId,
  }) async {
    if (calls++ > 0) return refresh.future;
    return Right({
      10: ProductVariantFacts(price: Decimal.fromInt(11), quantity: Decimal.fromInt(7)),
    });
  }
}

void main() {
  setUpAll(() => registerFallbackValue(const <Permission>[]));
  const ready = AccessState(
    status: AccessStatus.ready,
    snapshot: AccessSnapshot(
      userId: 'reader',
      username: 'reader',
      email: null,
      isSuperAdmin: false,
      roles: [],
      permissions: {},
      branches: [],
      warehouses: [],
      posTerminals: [],
    ),
  );
  testWidgets('refresh of the same product retains the chosen measure', (
    tester,
  ) async {
    useTranslations(const Locale('en'));
    setScreenSize(tester, const Size(360, 900));
    final access = _Access();
    when(() => access.state).thenReturn(ready);
    when(() => access.canAny(any())).thenReturn(true);
    when(() => access.stream).thenAnswer((_) => const Stream.empty());
    final repo = _ContextRepository();
    final facts = _FactsRepository();
    repo.request.complete(Right(ProductContext(
      id: 7, name: 'Model', modelCode: null, status: 'published',
      activeCount: 1, inactiveCount: 0,
      colors: const [], sizes: const [],
      variants: const [ProductContextVariant(id: 10, sku: 'M-10', active: true)],
    )));
    Widget app(int revision) => buildTestApp(
      locale: const Locale('en'),
      direction: TextDirection.ltr,
      theme: AppTheme.light(),
      home: Scaffold(
        body: ProductLineExpander(
          key: const ValueKey(7),
          productId: 7,
          repository: repo,
          access: access,
          facts: facts,
          refreshRevision: revision,
        ),
      ),
    );
    await tester.pumpWidget(app(0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quantity'));
    await tester.pumpAndSettle();
    expect(find.text('\u20667\u2069'), findsOneWidget);
    await tester.pumpWidget(app(1));
    await tester.pump();
    expect(find.text('\u20667\u2069'), findsOneWidget);
    facts.refresh.complete(Right({
      10: ProductVariantFacts(price: Decimal.fromInt(12), quantity: Decimal.fromInt(8)),
    }));
    await tester.pumpAndSettle();
    expect(find.text('\u20668\u2069'), findsOneWidget);
    expect(find.text('\u206612\u2069'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final direction in TextDirection.values) {
      for (final dark in [false, true]) {
        testWidgets('variant disclosure $width $direction dark=$dark', (
          tester,
        ) async {
          setScreenSize(tester, Size(width, 900));
          final locale = Locale(direction == TextDirection.rtl ? 'ar' : 'en');
          useTranslations(locale);
          final access = _Access();
          when(() => access.state).thenReturn(ready);
          when(() => access.canAny(any())).thenReturn(false);
          when(() => access.stream).thenAnswer((_) => const Stream.empty());
          final theme = dark ? AppTheme.dark() : AppTheme.light();

          for (final hasVariants in [false, true]) {
            final repository = _ContextRepository();
            await tester.pumpWidget(
              buildTestApp(
                locale: locale,
                direction: direction,
                theme: theme,
                home: Scaffold(
                  body: ProductLineExpander(
                    key: ObjectKey(repository),
                    productId: 7,
                    repository: repository,
                    access: access,
                  ),
                ),
              ),
            );
            expect(find.byType(AppLoadingIndicator), findsOneWidget);

            repository.request.complete(
              Right(
                ProductContext(
                  id: 7,
                  name: 'Model',
                  modelCode: null,
                  status: 'published',
                  activeCount: hasVariants ? 1 : 0,
                  inactiveCount: 0,
                  colors: const [
                    ProductContextDimension(id: 8, name: 'Ink', count: 1),
                  ],
                  sizes: const [
                    ProductContextDimension(id: 9, name: 'XL', count: 1),
                  ],
                  variants: [
                    if (hasVariants)
                      const ProductContextVariant(
                        id: 10,
                        sku: 'MODEL-INK-XL',
                        active: true,
                        colorId: 8,
                        sizeId: 9,
                      ),
                  ],
                ),
              ),
            );
            await tester.pumpAndSettle();
            if (hasVariants) {
              expect(find.text('Ink'), findsOneWidget);
              expect(find.text('XL'), findsOneWidget);
              expect(find.text('MODEL-INK-XL'), findsOneWidget);
            } else {
              expect(
                find.byKey(const ValueKey('product-line-no-variants')),
                findsOneWidget,
              );
            }
            expect(repository.requestedIds, [7]);
            expect(tester.takeException(), isNull);
          }
        });
      }
    }
  }
}
