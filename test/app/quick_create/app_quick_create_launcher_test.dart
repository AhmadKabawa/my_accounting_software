import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/quick_create/quick_create_launcher.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/lookup_page.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/lookup_query.dart';
import 'package:accounting_software/app/features/catalog/products/domain/repositories/catalog_lookup_repository.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/get_catalog_lookup_use_case.dart';
import 'package:accounting_software/app/quick_create/app_quick_create_launcher.dart';

class _LookupRepository implements CatalogLookupRepository {
  List<CatalogLookup> items = const [CatalogLookup(id: 1, name: 'Existing')];
  int getLookupCalls = 0;

  @override
  Future<Either<Failure, List<CatalogLookup>>> getLookup(
    CatalogLookupKind kind,
  ) async {
    getLookupCalls++;
    return Right(items);
  }

  @override
  Future<Either<Failure, LookupPage>> searchLookup(
    CatalogLookupKind kind,
    LookupQuery query,
  ) async => Right(
    LookupPage(items: const [], totalCount: 0, page: 1, pageSize: 20),
  );
}

void main() {
  testWidgets('returns the only newly created lookup ID', (tester) async {
    late BuildContext appContext;
    final repository = _LookupRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            appContext = context;
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    final launcher = AppQuickCreateLauncher(
      contextProvider: () => appContext,
      getLookup: GetCatalogLookupUseCase(repository),
      handlers: {
        QuickCreateKind.brand: (_) async {
          repository.items = [
            ...repository.items,
            const CatalogLookup(id: 2, name: 'New brand'),
          ];
          return true;
        },
      },
    );

    expect(await launcher.launch(QuickCreateKind.brand), 2);
    expect(repository.getLookupCalls, 2);
  });

  testWidgets('returns null when the dialog is cancelled', (tester) async {
    late BuildContext appContext;
    final repository = _LookupRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            appContext = context;
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    final launcher = AppQuickCreateLauncher(
      contextProvider: () => appContext,
      getLookup: GetCatalogLookupUseCase(repository),
      handlers: {QuickCreateKind.brand: (_) async => null},
    );

    expect(await launcher.launch(QuickCreateKind.brand), isNull);
    expect(repository.getLookupCalls, 1);
  });

  testWidgets('fails closed when multiple records appear concurrently', (
    tester,
  ) async {
    late BuildContext appContext;
    final repository = _LookupRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            appContext = context;
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    final launcher = AppQuickCreateLauncher(
      contextProvider: () => appContext,
      getLookup: GetCatalogLookupUseCase(repository),
      handlers: {
        QuickCreateKind.brand: (_) async {
          repository.items = [
            ...repository.items,
            const CatalogLookup(id: 2, name: 'New brand'),
            const CatalogLookup(id: 3, name: 'Concurrent brand'),
          ];
          return true;
        },
      },
    );

    expect(await launcher.launch(QuickCreateKind.brand), isNull);
    expect(repository.getLookupCalls, 2);
  });
}
