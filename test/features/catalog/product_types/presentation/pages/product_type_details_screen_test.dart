import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_attribute_link.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_care_instruction_link.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_draft.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_link_option.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_list_query.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_option_set_link.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_size_group_link.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/repositories/product_type_links_repository.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/repositories/product_types_repository.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_type_details/product_type_details_cubit.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/pages/product_type_details_screen.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/sections/product_type_attributes_section.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/widgets/product_type_link_cards.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/widgets/product_type_link_data_table.dart';
import '../../../../../helpers/localized_app.dart';
import '../../../../../helpers/screen_matrix.dart';

class _AccessRepository implements AccessRepository {
  _AccessRepository({required this.canManage});
  final bool canManage;

  @override
  Future<Either<Failure, AccessSnapshot>> getMyAccess() async => Right(
    AccessSnapshot(
      userId: 'test-user',
      username: 'test',
      email: null,
      isSuperAdmin: false,
      roles: [],
      permissions: {if (canManage) Permissions.masterData.manage},
      branches: [],
      warehouses: [],
      posTerminals: [],
    ),
  );
}

final _productType = ProductType(
  id: 9,
  name: 'Shoes',
  code: 'SHOE',
  sortOrder: 0,
  isActive: true,
  productCount: 0,
  sizeGroupCount: 0,
  attributeCount: 0,
  optionSetCount: 0,
  careInstructionCount: 0,
);

class _FakeTypesRepository implements ProductTypesRepository {
  @override
  bool get usageCountsAvailable => true;

  Failure? loadFailure;
  int getByIdCalls = 0;

  @override
  Future<Either<Failure, ProductType>> getById(int id) async {
    getByIdCalls++;
    final failure = loadFailure;
    return failure != null && getByIdCalls == 1
        ? Left(failure)
        : Right(_productType);
  }

  @override
  Future<Either<Failure, PaginatedResult<ProductType>>> getPage(
    ProductTypeListQuery query,
  ) async => const Right(
    PaginatedResult(items: [], totalCount: 0, currentPage: 1, totalPages: 0),
  );

  @override
  Future<Either<Failure, ProductType>> create(ProductTypeDraft draft) async =>
      Right(_productType);

  @override
  Future<Either<Failure, ProductType>> update({
    required int id,
    required ProductTypeDraft draft,
  }) async => Right(_productType);

  @override
  Future<Either<Failure, Unit>> setActive({
    required int id,
    required bool isActive,
  }) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> delete(int id) async => const Right(unit);
}

class _FakeLinksRepository implements ProductTypeLinksRepository {
  _FakeLinksRepository({
    this.publishedCount = 0,
    this.sizeGroupLinks = const [],
    this.attributeOptions = const [],
    this.sizeGroupOptions = const [],
    this.optionSetOptions = const [],
    this.careInstructionOptions = const [],
  });

  final int publishedCount;
  final List<ProductTypeSizeGroupLink> sizeGroupLinks;
  final List<ProductTypeLinkOption> attributeOptions;
  final List<ProductTypeLinkOption> sizeGroupOptions;
  final List<ProductTypeLinkOption> optionSetOptions;
  final List<ProductTypeLinkOption> careInstructionOptions;
  @override
  Future<Either<Failure, List<ProductTypeSizeGroupLink>>> getSizeGroupLinks(
    int id,
  ) async => Right(sizeGroupLinks);

  @override
  Future<Either<Failure, List<ProductTypeAttributeLink>>> getAttributeLinks(
    int id,
  ) async => const Right([]);

  @override
  Future<Either<Failure, List<ProductTypeOptionSetLink>>> getOptionSetLinks(
    int id,
  ) async => const Right([]);

  @override
  Future<Either<Failure, List<ProductTypeCareInstructionLink>>>
  getCareInstructionLinks(int id) async => const Right([]);

  @override
  Future<Either<Failure, List<ProductTypeLinkOption>>>
  getSizeGroupOptions() async => Right(sizeGroupOptions);

  @override
  Future<Either<Failure, List<ProductTypeLinkOption>>>
  getAttributeOptions() async => Right(attributeOptions);

  @override
  Future<Either<Failure, List<ProductTypeLinkOption>>>
  getOptionSetOptions() async => Right(optionSetOptions);

  @override
  Future<Either<Failure, List<ProductTypeLinkOption>>>
  getCareInstructionOptions() async => Right(careInstructionOptions);

  @override
  Future<Either<Failure, List<ProductTypeLinkOption>>>
  getGenderOptions() async => const Right([]);

  @override
  Future<Either<Failure, Unit>> createSizeGroupLink(
    Map<String, dynamic> body,
  ) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> patchSizeGroupLink(
    int id,
    Map<String, dynamic> body,
  ) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> deleteSizeGroupLink(int id) async =>
      const Right(unit);

  @override
  Future<Either<Failure, Unit>> deleteSizeGroupLinks(
    int productTypeId,
    List<int> linkIds,
  ) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> createAttributeLink(
    Map<String, dynamic> body,
  ) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> createAttributeLinks(
    List<Map<String, dynamic>> bodies,
  ) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> patchAttributeLink(
    int productTypeId,
    int attributeId,
    Map<String, dynamic> body,
  ) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> deleteAttributeLink(
    int productTypeId,
    int attributeId,
  ) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> deleteAttributeLinks(
    int productTypeId,
    List<int> attributeIds,
  ) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> createCareInstructionLink(
    Map<String, dynamic> body,
  ) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> createCareInstructionLinks(
    List<Map<String, dynamic>> bodies,
  ) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> patchCareInstructionLink(
    int productTypeId,
    int careInstructionId,
    Map<String, dynamic> body,
  ) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> deleteCareInstructionLink(
    int productTypeId,
    int careInstructionId,
  ) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> deleteCareInstructionLinks(
    int productTypeId,
    List<int> careInstructionIds,
  ) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> deleteAllProductTypeLinks(
    int productTypeId,
  ) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> createOptionSetLink(
    Map<String, dynamic> body,
  ) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> createOptionSetLinks(
    List<Map<String, dynamic>> bodies,
  ) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> patchOptionSetLink(
    int productTypeId,
    int optionSetId,
    Map<String, dynamic> body,
  ) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> deleteOptionSetLink(
    int productTypeId,
    int optionSetId,
  ) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> deleteOptionSetLinks(
    int productTypeId,
    List<int> optionSetIds,
  ) async => const Right(unit);

  @override
  Future<Either<Failure, int>> getPublishedProductCount(
    int productTypeId,
  ) async => Right(publishedCount);
}

void _register({
  int publishedCount = 0,
  Failure? loadFailure,
  List<ProductTypeLinkOption> attributeOptions = const [],
  List<ProductTypeLinkOption> sizeGroupOptions = const [],
  List<ProductTypeLinkOption> optionSetOptions = const [],
  List<ProductTypeLinkOption> careInstructionOptions = const [],
  List<ProductTypeSizeGroupLink> sizeGroupLinks = const [],
}) {
  final types = _FakeTypesRepository()..loadFailure = loadFailure;
  sl.registerFactory<ProductTypeDetailsCubit>(
    () => ProductTypeDetailsCubit(
      repository: _FakeLinksRepository(
        publishedCount: publishedCount,
        sizeGroupLinks: sizeGroupLinks,
        attributeOptions: attributeOptions,
        sizeGroupOptions: sizeGroupOptions,
        optionSetOptions: optionSetOptions,
        careInstructionOptions: careInstructionOptions,
      ),
      productTypesRepository: types,
    ),
  );
  addTearDown(() async => sl.reset());
}

Widget _home({required bool canManage}) => BlocProvider<AccessCubit>(
  create: (_) => AccessCubit(
    getMyAccess: GetMyAccessUseCase(_AccessRepository(canManage: canManage)),
  )..load(),
  child: const Scaffold(body: ProductTypeDetailsScreen(productTypeId: 9)),
);

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  for (final width in [280.0, 360.0, 600.0, 900.0, 1200.0]) {
    for (final direction in [TextDirection.ltr, TextDirection.rtl]) {
      for (final dark in [false, true]) {
        testWidgets(
          'product type details renders at $width, $direction, dark=$dark',
          (tester) async {
            _register();
            await pumpScreenMatrix(
              tester,
              width: width,
              direction: direction,
              dark: dark,
              textScale: width == 280 ? 1.5 : 1,
              home: _home(canManage: true),
            );

            expect(find.textContaining('Shoes'), findsOneWidget);
            expect(
              find.text(ProductTypesKeys.noSizeGroupOptions.en),
              findsOneWidget,
            );
            expect(
              find.text(ProductTypesKeys.addSizeGroupFromSystem.en),
              findsOneWidget,
            );
            expect(
              find.text(ProductTypesKeys.manageSizeSystems.en),
              findsOneWidget,
            );
            for (final tab in [
              ProductTypesKeys.attributes,
              ProductTypesKeys.optionSets,
              ProductTypesKeys.careInstructions,
            ]) {
              final tabFinder = find.text(tab.en);
              await tester.ensureVisible(tabFinder);
              await tester.tap(tabFinder);
              await tester.pumpAndSettle();
              final emptyKey = switch (tab) {
                ProductTypesKeys.attributes =>
                  ProductTypesKeys.noAttributesDefined,
                ProductTypesKeys.optionSets =>
                  ProductTypesKeys.noOptionSetOptions,
                ProductTypesKeys.careInstructions =>
                  ProductTypesKeys.noCareInstructionOptions,
                _ => ProductTypesKeys.noCareInstructions,
              };
              expect(find.text(emptyKey.en), findsOneWidget);
              if (tab == ProductTypesKeys.attributes) {
                expect(
                  find.byWidgetPredicate((widget) => widget is AppEntityPicker<int>),
                  findsOneWidget,
                );
                expect(
                  find.descendant(
                    of: find.byType(ProductTypeAttributesSection),
                    matching: find.byType(SearchableDropdown),
                  ),
                  findsNothing,
                );
              }
              final manageKey = switch (tab) {
                ProductTypesKeys.attributes =>
                  ProductTypesKeys.manageAttributes,
                ProductTypesKeys.optionSets =>
                  ProductTypesKeys.manageOptionSets,
                ProductTypesKeys.careInstructions =>
                  ProductTypesKeys.manageCareInstructions,
                _ => ProductTypesKeys.manageAttributes,
              };
              expect(find.text(manageKey.en), findsOneWidget);
            }
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }


  testWidgets(
    'attributes tab picker exposes localized filters, sorting and quick create',
    (tester) async {
      _register(
        attributeOptions: const [
          ProductTypeLinkOption(
            id: 101,
            name: 'Material',
            code: 'MAT',
            isActive: true,
            detail: 'text',
          ),
          ProductTypeLinkOption(
            id: 102,
            name: 'Weight',
            code: 'WGT',
            isActive: true,
            detail: 'number',
          ),
        ],
      );
      await pumpScreenMatrix(
        tester,
        width: 900,
        direction: TextDirection.ltr,
        dark: false,
        home: _home(canManage: true),
      );

      final tab = find.text(ProductTypesKeys.attributes.en);
      await tester.ensureVisible(tab);
      await tester.tap(tab);
      await tester.pumpAndSettle();

      final pickerFinder = find.byWidgetPredicate(
        (widget) => widget is AppEntityPicker<int>,
      );
      expect(pickerFinder, findsOneWidget);
      final picker = tester.widget<AppEntityPicker<int>>(pickerFinder);
      expect(picker.selectionMode, AppEntitySelectionMode.multi);
      expect(picker.options.map((option) => option.value), [101, 102]);
      expect(picker.options.map((option) => option.subtitle), ['Text', 'Number']);
      expect(picker.filters, hasLength(1));
      expect(
        picker.filters!.single.values.map((value) => value.label),
        ['Number', 'Text'],
      );
      expect(
        picker.sorts!.map((sort) => sort.id),
        ['name', 'code', 'data_type'],
      );
      expect(picker.quickAdd, isNotNull);
      expect(picker.canQuickAdd, isTrue);
      expect(
        find.descendant(
          of: find.byType(ProductTypeAttributesSection),
          matching: find.byType(SearchableDropdown),
        ),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'size group, option set and care instruction tabs use AppEntityPicker',
    (tester) async {
      _register(
        sizeGroupOptions: const [
          ProductTypeLinkOption(
            id: 201,
            name: 'Adult',
            code: 'ADULT',
            isActive: true,
            detail: 'EU',
          ),
        ],
        optionSetOptions: const [
          ProductTypeLinkOption(
            id: 301,
            name: 'Color',
            code: 'COLOR',
            isActive: true,
          ),
        ],
        careInstructionOptions: const [
          ProductTypeLinkOption(
            id: 401,
            name: 'Wash',
            code: 'WASH',
            isActive: true,
          ),
        ],
      );
      await pumpScreenMatrix(
        tester,
        width: 900,
        direction: TextDirection.ltr,
        dark: false,
        home: _home(canManage: true),
      );

      final pickerFinder = find.byWidgetPredicate(
        (widget) => widget is AppEntityPicker<int>,
      );
      expect(pickerFinder, findsOneWidget);
      expect(
        tester.widget<AppEntityPicker<int>>(pickerFinder).selectionMode,
        AppEntitySelectionMode.single,
      );
      for (final tab in [
        ProductTypesKeys.optionSets,
        ProductTypesKeys.careInstructions,
      ]) {
        final tabFinder = find.text(tab.en);
        await tester.ensureVisible(tabFinder);
        await tester.tap(tabFinder);
        await tester.pumpAndSettle();
        expect(pickerFinder, findsOneWidget);
        expect(
          tester.widget<AppEntityPicker<int>>(pickerFinder).selectionMode,
          AppEntitySelectionMode.multi,
        );
      }
      expect(tester.takeException(), isNull);
    },
  );

  for (final width in [280.0, 360.0, 600.0, 900.0, 1200.0]) {
    testWidgets('relationship layout selects cards or table at $width', (tester) async {
      _register(
        sizeGroupLinks: const [
          ProductTypeSizeGroupLink(
            id: 1,
            sizeGroupId: 10,
            sizeGroupName: 'Adult',
            sizeGroupCode: 'ADULT',
            sizeSystemName: 'EU',
            genderId: null,
            genderName: null,
            isDefault: false,
            sortOrder: 1,
          ),
        ],
      );
      await pumpScreenMatrix(
        tester,
        width: width,
        direction: TextDirection.ltr,
        dark: false,
        home: _home(canManage: true),
      );

      if (width < 600) {
        expect(find.byWidgetPredicate((widget) => widget is ProductTypeLinkCards), findsOneWidget);
        expect(find.byWidgetPredicate((widget) => widget is ProductTypeLinkDataTable), findsNothing);
      } else {
        expect(find.byWidgetPredicate((widget) => widget is ProductTypeLinkDataTable), findsOneWidget);
        expect(find.byWidgetPredicate((widget) => widget is ProductTypeLinkCards), findsNothing);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('failed details can be retried from the inline error state', (
    tester,
  ) async {
    _register(loadFailure: const ServerFailure());
    await pumpScreenMatrix(
      tester,
      width: 900,
      direction: TextDirection.ltr,
      dark: false,
      home: _home(canManage: true),
    );

    expect(find.text(ProductTypesKeys.retry.en), findsOneWidget);
    // The first request fails; retrying the action restores loaded data.
    await tester.tap(find.text(ProductTypesKeys.retry.en));
    await tester.pumpAndSettle();
    expect(find.textContaining('Shoes'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'published product count is not fetched during initial details load',
    (tester) async {
      _register(publishedCount: 2);
      await pumpScreenMatrix(
        tester,
        width: 900,
        direction: TextDirection.rtl,
        dark: false,
        home: _home(canManage: true),
      );

      expect(
        find.text(ProductTypesKeys.publishedProductsWarning.en),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('read-only users see sections without write controls', (
    tester,
  ) async {
    _register();
    await pumpScreenMatrix(
      tester,
      width: 900,
      direction: TextDirection.rtl,
      dark: true,
      home: _home(canManage: false),
    );

    expect(find.byType(SearchableDropdown), findsNothing);
    expect(find.byWidgetPredicate((widget) => widget is AppEntityPicker<int>), findsNothing);
    expect(find.byTooltip(ProductTypesKeys.removeLink.en), findsNothing);
    expect(find.text(ProductTypesKeys.addSizeGroupFromSystem.en), findsNothing);
    expect(find.text(ProductTypesKeys.manageSizeSystems.en), findsNothing);
    expect(find.byTooltip(ProductTypesKeys.moveAttributeUp.en), findsNothing);
    expect(find.byTooltip(ProductTypesKeys.moveOptionSetUp.en), findsNothing);
    expect(find.byTooltip(ProductTypesKeys.moveCareInstructionUp.en), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
