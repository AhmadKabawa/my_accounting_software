import 'dart:math';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/contracts/quick_create/quick_create_contract.dart';
import 'package:accounting_software/app/core/contracts/quick_create/quick_create_keys.dart';
import 'package:accounting_software/app/core/contracts/quick_create/quick_create_models.dart';
import 'package:accounting_software/app/core/contracts/quick_create/quick_create_resolver.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/quick_create/quick_create_launcher.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_picker_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/local_lookup_picker_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_single_picker_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/pickers/di/pickers_di.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/create_product_draft_command.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/create_product_draft_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/create_product_draft_result.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/create_product_draft_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/get_product_brand_slug_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/product_brand_slug_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/product_slug_generator.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/cubit/product_wizard_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/pages/product_wizard_page.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/localization/wizard_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/widgets/product_wizard_basics_step.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/widgets/product_wizard_catalog_step.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_command.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_result.dart';
import 'package:accounting_software/app/features/catalog/products/domain/repositories/product_definition_repository.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/suggest_product_model_code_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/lookup_page.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/lookup_query.dart';
import 'package:accounting_software/app/features/catalog/products/domain/repositories/catalog_lookup_repository.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/search_catalog_lookup_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/get_catalog_lookup_use_case.dart';
import '../../../../../helpers/localized_app.dart';

class _AccessRepository implements AccessRepository {
  _AccessRepository({required this.canManageMasterData});

  final bool canManageMasterData;

  @override
  Future<Either<Failure, AccessSnapshot>> getMyAccess() async => Right(
    AccessSnapshot(
      userId: 'test-user',
      username: 'test',
      email: null,
      isSuperAdmin: false,
      roles: [],
      permissions: {
        const Permission('catalog.manage'),
        if (canManageMasterData) const Permission('catalog.manage'),
      },
      branches: [],
      warehouses: [],
      posTerminals: [],
    ),
  );
}

class _QuickCreateContract implements QuickCreateContract {
  @override
  Future<Either<Failure, QuickCreateResult>> create(
    QuickCreateDraft draft,
  ) async => Right(QuickCreateResult(id: 99, name: draft.name));
}

class _QuickCreateLauncher implements QuickCreateLauncher {
  @override
  Future<int?> launch(QuickCreateKind kind, {String? initialName}) async =>
      null;
}

class _CatalogLookupRepository implements CatalogLookupRepository {
  List<CatalogLookup> _items(CatalogLookupKind kind) => switch (kind) {
    CatalogLookupKind.productTypes => const [
      CatalogLookup(id: 1, name: 'Shirt'),
    ],
    CatalogLookupKind.brands => const [CatalogLookup(id: 2, name: 'VAUDE')],
    CatalogLookupKind.countries => const [
      CatalogLookup(id: 3, name: 'Germany'),
    ],
    CatalogLookupKind.categories => const [
      CatalogLookup(id: 4, name: 'Clothing'),
    ],
    CatalogLookupKind.genders => const [CatalogLookup(id: 5, name: 'Men')],
    _ => const [],
  };

  @override
  Future<Either<Failure, List<CatalogLookup>>> getLookup(
    CatalogLookupKind kind, {
    bool activeOnly = true,
  }) async => Right(_items(kind));

  @override
  Future<Either<Failure, CatalogLookup?>> getLookupById(
    CatalogLookupKind kind,
    int id,
  ) async {
    for (final item in _items(kind)) {
      if (item.id == id) return Right(item);
    }
    return const Right(null);
  }

  @override
  Future<Either<Failure, LookupPage>> searchLookup(
    CatalogLookupKind kind,
    LookupQuery query,
  ) async {
    final items = _items(kind);
    return Right(
      LookupPage(
        items: items,
        totalCount: items.length,
        page: query.page,
        pageSize: query.pageSize,
      ),
    );
  }
}

class _DraftRepository implements CreateProductDraftRepository {
  @override
  Future<Either<Failure, CreateProductDraftResult>> create(
    CreateProductDraftCommand command,
  ) async => Left(const UnexpectedFailure());
}

class _UnusedProductDefinitionRepository implements ProductDefinitionRepository {
  @override
  Future<Either<Failure, String>> suggestModelCode(int? brandId) async =>
      const Left(UnexpectedFailure());

  @override
  Future<Either<Failure, ProductDefinitionSaveResult>> save(
    ProductDefinitionSaveCommand command,
  ) async => const Left(UnexpectedFailure());
}

class _BrandSlugRepository implements ProductBrandSlugRepository {
  @override
  Future<Either<Failure, String?>> getSlug(int brandId) async =>
      const Right('vaude');
}

void main() {
  testWidgets(
    'wizard W1 and W2 survive the full responsive, direction and theme matrix',
    (tester) async {
      const widths = [390.0, 768.0, 1366.0];
      const directions = [TextDirection.ltr, TextDirection.rtl];
      final themes = [AppTheme.light(), AppTheme.dark()];

      for (final width in widths) {
        for (final direction in directions) {
          for (final theme in themes) {
            for (final canManageMasterData in [true, false]) {
              final locale = direction == TextDirection.rtl
                  ? const Locale('ar')
                  : const Locale('en');
              final addNewLabel = direction == TextDirection.rtl
                  ? ProductWizardKeys.addNew.ar
                  : ProductWizardKeys.addNew.en;
              setScreenSize(tester, Size(width, 900));
              useTranslations(locale);
              await sl.reset();

              final access = AccessCubit(
                getMyAccess: GetMyAccessUseCase(
                  _AccessRepository(canManageMasterData: canManageMasterData),
                ),
              );
              await access.load();
              final lookups = _CatalogLookupRepository();
              final wizard = ProductWizardCubit(
                createDraft: CreateProductDraftUseCase(_DraftRepository()),
                getBrandSlug: GetProductBrandSlugUseCase(
                  _BrandSlugRepository(),
                ),
                slugGenerator: ProductSlugGenerator(random: Random(1)),
                suggestModelCode: SuggestProductModelCodeUseCase(
                  _UnusedProductDefinitionRepository(),
                ),
              );
              sl.registerSingleton<AccessCubit>(access);
              final quickCreateResolver = QuickCreateResolver()
                ..register(QuickCreateKeys.productType, _QuickCreateContract())
                ..register(QuickCreateKeys.brand, _QuickCreateContract());
              sl.registerSingleton<QuickCreateResolver>(quickCreateResolver);
              sl.registerSingleton<QuickCreateLauncher>(_QuickCreateLauncher());
              sl.registerSingleton<ProductWizardCubit>(wizard);
              sl.registerSingleton<SearchCatalogLookupUseCase>(
                SearchCatalogLookupUseCase(lookups),
              );
              sl.registerSingleton<GetCatalogLookupUseCase>(
                GetCatalogLookupUseCase(lookups),
              );
              registerPickersDi();

              await tester.pumpWidget(
                buildTestApp(
                  home: ProductWizardPage(),
                  theme: theme,
                  direction: direction,
                  locale: locale,
                ),
              );
              await tester.pumpAndSettle();
              expect(
                tester.takeException(),
                isNull,
                reason:
                    'W1 width=$width direction=$direction theme=${theme.brightness}',
              );
              expect(find.byType(ProductWizardBasicsStep), findsOneWidget);
              expect(find.byType(LookupSinglePickerField), findsNWidgets(3));
              expect(find.text(addNewLabel), findsNothing);
              wizard.updateName('Training shirt');
              wizard.selectProductType(1, 'Shirt');
              expect(wizard.continueToCategories(), isTrue);
              await tester.pumpAndSettle();
              expect(find.byType(ProductWizardCatalogStep), findsOneWidget);
              expect(find.byType(LookupPickerField), findsNWidgets(3));
              expect(find.byType(LookupPickerField), findsNWidgets(2));
              expect(find.byType(LocalLookupPickerField), findsOneWidget);
              expect(find.text(addNewLabel), findsNothing);
              expect(
                tester.takeException(),
                isNull,
                reason:
                    'W2 width=$width direction=$direction theme=${theme.brightness}',
              );

              await tester.pumpWidget(const SizedBox.shrink());
              await tester.pumpAndSettle();
              if (!wizard.isClosed) await wizard.close();
              await access.close();
              await sl.reset();
            }
          }
        }
      }
    },
  );
}
