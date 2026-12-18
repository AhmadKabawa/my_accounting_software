import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/descriptive/data/datasources/product_descriptive_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/descriptive/data/repositories/product_descriptive_repository_impl.dart';

import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/catalog/products/details/descriptive/presentation/sections/product_descriptive_section.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_result.dart';
import '../../../support/fake_catalog_api_client.dart';

class _DescriptiveApiClient extends FakeCatalogApiClient {
  _DescriptiveApiClient(this.responses);

  final Map<String, List<Map<String, dynamic>>> responses;

  @override
  Future<ApiResult<T>> get<T>(
    AppEndpoint path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    JsonFactory<T>? fromJson,
    JsonListFactory<T>? fromJsonList,
    CancelToken? cancelToken,
    bool requiresAuth = true,
  }) async {
    final query = Map<String, dynamic>.of(queryParameters ?? const {});
    requests.add(
      CatalogApiRequest(
        method: 'GET',
        path: path.toStringPath(),
        query: query,
        options: options,
      ),
    );
    final rows = responses[path.toStringPath()] ?? const [];
    if (fromJsonList != null) return ApiSuccess<T>(fromJsonList(rows));
    throw StateError('A list response parser is required.');
  }
}

void main() {
  const now = '2026-12-08T12:00:00.000Z';

  test(
    'loads all eight product associations through their link tables',
    () async {
      final api = _DescriptiveApiClient({
        '/rest/v1/product_age_groups': [
          {'age_group_id': 1},
        ],
        '/rest/v1/product_seasons': [
          {'season_id': 2},
        ],
        '/rest/v1/product_collections': [
          {'collection_id': 3},
        ],
        '/rest/v1/product_sports': [
          {'sport_id': 4},
        ],
        '/rest/v1/product_tags': [
          {'tag_id': 5},
        ],
        '/rest/v1/product_materials': [
          {'material_id': 6, 'percentage': 60, 'is_primary': true},
          {'material_id': 7, 'percentage': 40, 'is_primary': false},
        ],
        '/rest/v1/product_fabrics': [
          {'fabric_type_id': 8, 'is_primary': true, 'notes': 'Rib knit'},
        ],
        '/rest/v1/product_care_instructions': [
          {'care_instruction_id': 9, 'sort_order': 4, 'notes': 'Wash cold'},
        ],
      });
      final section = ProductDescriptiveSection(
        productId: 91,
        repository: ProductDescriptiveRepositoryImpl(
          ProductDescriptiveRemoteDataSourceImpl(api),
        ),
      );

      await section.load();

      expect(section.isDirty, isFalse);
      expect(section.idsFor(CatalogLookupKind.ageGroups), [1]);
      expect(section.idsFor(CatalogLookupKind.seasons), [2]);
      expect(section.idsFor(CatalogLookupKind.collections), [3]);
      expect(section.idsFor(CatalogLookupKind.sports), [4]);
      expect(section.idsFor(CatalogLookupKind.tags), [5]);
      expect(section.idsFor(CatalogLookupKind.materials), [6, 7]);
      expect(section.idsFor(CatalogLookupKind.fabricTypes), [8]);
      expect(section.idsFor(CatalogLookupKind.careInstructions), [9]);
      expect(section.primaryMaterials, {6});
      expect(section.primaryFabrics, {8});
      final descriptive = section.buildPayload()['descriptive'] as Map;
      expect(descriptive['fabrics'], [
        {'fabric_type_id': 8, 'is_primary': true, 'notes': 'Rib knit'},
      ]);
      expect(descriptive['care_instructions'], [
        {'care_instruction_id': 9, 'sort_order': 4, 'notes': 'Wash cold'},
      ]);
      expect(api.requests, hasLength(8));
      expect(
        api.requests.every((request) => request.query['product_id'] == 'eq.91'),
        isTrue,
      );
    },
  );

  test(
    'builds the B-57 descriptive payload and validates material totals',
    () async {
      final api = _DescriptiveApiClient({
        '/rest/v1/product_age_groups': [],
        '/rest/v1/product_seasons': [],
        '/rest/v1/product_collections': [],
        '/rest/v1/product_sports': [],
        '/rest/v1/product_tags': [],
        '/rest/v1/product_materials': [],
        '/rest/v1/product_fabrics': [],
        '/rest/v1/product_care_instructions': [],
      });
      final section = ProductDescriptiveSection(
        productId: 91,
        repository: ProductDescriptiveRepositoryImpl(
          ProductDescriptiveRemoteDataSourceImpl(api),
        ),
      );
      await section.load();

      section.updateLookup(CatalogLookupKind.ageGroups, [1, 2]);
      section.updateLookup(CatalogLookupKind.seasons, [3]);
      section.updateLookup(CatalogLookupKind.collections, [4]);
      section.updateLookup(CatalogLookupKind.sports, [5]);
      section.updateLookup(CatalogLookupKind.tags, [6]);
      section.updateLookup(CatalogLookupKind.materials, [7, 8]);
      section.updateMaterialPercentage(7, '60');
      section.updateMaterialPercentage(8, '40');
      section.setPrimaryMaterial(7, true);
      section.updateLookup(CatalogLookupKind.fabricTypes, [9]);
      section.setPrimaryFabric(9, true);
      section.updateLookup(CatalogLookupKind.careInstructions, [10]);

      expect(section.validate(), isEmpty);
      expect(section.isDirty, isTrue);
      expect(section.buildPayload(), {
        'descriptive': {
          'age_groups': [1, 2],
          'seasons': [3],
          'collections': [4],
          'sports': [5],
          'tags': [6],
          'materials': [
            {'material_id': 7, 'percentage': 60, 'is_primary': true},
            {'material_id': 8, 'percentage': 40, 'is_primary': false},
          ],
          'fabrics': [
            {'fabric_type_id': 9, 'is_primary': true, 'notes': null},
          ],
          'care_instructions': [
            {'care_instruction_id': 10, 'sort_order': 0, 'notes': null},
          ],
        },
      });
    },
  );

  test(
    'selecting a single material defaults it to 100 percent and primary',
    () async {
      final section = ProductDescriptiveSection(
        productId: 0,
        repository: ProductDescriptiveRepositoryImpl(
          ProductDescriptiveRemoteDataSourceImpl(
            _DescriptiveApiClient(const {}),
          ),
        ),
      );
      await section.load();

      section.updateLookup(CatalogLookupKind.materials, [17]);

      expect(section.materialPercentages, {17: '100'});
      expect(section.primaryMaterials, {17});
      expect(section.validate(), isEmpty);
    },
  );

  test(
    'a single loaded material is normalized to 100 percent and primary',
    () async {
      final api = _DescriptiveApiClient({
        '/rest/v1/product_age_groups': [],
        '/rest/v1/product_seasons': [],
        '/rest/v1/product_collections': [],
        '/rest/v1/product_sports': [],
        '/rest/v1/product_tags': [],
        '/rest/v1/product_materials': [
          {'material_id': 17, 'percentage': 40, 'is_primary': false},
        ],
        '/rest/v1/product_fabrics': [],
        '/rest/v1/product_care_instructions': [],
      });
      final section = ProductDescriptiveSection(
        productId: 91,
        repository: ProductDescriptiveRepositoryImpl(
          ProductDescriptiveRemoteDataSourceImpl(api),
        ),
      );
      await section.load();

      expect(section.materialPercentages, {17: '100'});
      expect(section.primaryMaterials, {17});
      expect(section.isDirty, isTrue);
    },
  );

  test('fabric primary selection follows the unique server index', () async {
    final section = ProductDescriptiveSection(
      productId: 0,
      repository: ProductDescriptiveRepositoryImpl(
        ProductDescriptiveRemoteDataSourceImpl(_DescriptiveApiClient(const {})),
      ),
    );
    await section.load();

    section.updateLookup(CatalogLookupKind.fabricTypes, [18, 19]);
    section.setPrimaryFabric(18, true);
    section.setPrimaryFabric(19, true);

    expect(section.primaryFabrics, {19});
  });

  test('rejects incomplete or non-total material percentages', () async {
    final section = ProductDescriptiveSection(
      productId: 0,
      repository: ProductDescriptiveRepositoryImpl(
        ProductDescriptiveRemoteDataSourceImpl(_DescriptiveApiClient(const {})),
      ),
    );
    await section.load();
    section.updateLookup(CatalogLookupKind.materials, [1, 2]);

    expect(section.validate(), hasLength(2));

    section.updateMaterialPercentage(1, '45');
    section.updateMaterialPercentage(2, '45');
    expect(section.validate(), hasLength(1));

    section.updateMaterialPercentage(2, '55');
    expect(section.validate(), isEmpty);
  });

  test(
    'onSaved advances baseline and discard restores loaded associations',
    () async {
      final section = ProductDescriptiveSection(
        productId: 0,
        repository: ProductDescriptiveRepositoryImpl(
          ProductDescriptiveRemoteDataSourceImpl(
            _DescriptiveApiClient(const {}),
          ),
        ),
      );
      await section.load();
      section.updateLookup(CatalogLookupKind.tags, [11]);
      final payload = section.buildPayload();

      section.onSaved(
        ProductDefinitionSaveResult(
          productId: 91,
          updatedAt: DateTime.parse(now),
          colorIdMap: const {},
          variantIdMap: const {},
          barcodeIdMap: const {},
          generatedBarcodeMap: const {},
          productImageIdMap: const {},
          colorImageIdMap: const {},
          appliedSections: const ['descriptive'],
          storageCleanupPaths: const [],
        ),
        submittedPayload: payload,
      );
      expect(section.isDirty, isFalse);

      section.updateLookup(CatalogLookupKind.tags, [12]);
      expect(section.isDirty, isTrue);
      section.discard();
      expect(section.idsFor(CatalogLookupKind.tags), [11]);
      expect(section.isDirty, isFalse);
    },
  );

  test(
    'repeated load does not reload or overwrite an unsaved descriptive draft',
    () async {
      final api = _DescriptiveApiClient({
        '/rest/v1/product_age_groups': [],
        '/rest/v1/product_seasons': [],
        '/rest/v1/product_collections': [],
        '/rest/v1/product_sports': [],
        '/rest/v1/product_tags': [],
        '/rest/v1/product_materials': [],
        '/rest/v1/product_fabrics': [],
        '/rest/v1/product_care_instructions': [],
      });
      final section = ProductDescriptiveSection(
        productId: 91,
        repository: ProductDescriptiveRepositoryImpl(
          ProductDescriptiveRemoteDataSourceImpl(api),
        ),
      );

      await section.load();
      section.updateLookup(CatalogLookupKind.tags, [42]);
      final requestCount = api.requests.length;

      await section.load();

      expect(api.requests, hasLength(requestCount));
      expect(section.idsFor(CatalogLookupKind.tags), [42]);
      expect(section.isDirty, isTrue);
    },
  );

  test(
    'an unloaded section is not dirty and cannot clear saved associations',
    () {
      final section = ProductDescriptiveSection(
        productId: 91,
        repository: ProductDescriptiveRepositoryImpl(
          ProductDescriptiveRemoteDataSourceImpl(
            _DescriptiveApiClient(const {}),
          ),
        ),
      );
      expect(section.isDirty, isFalse);
      expect(section.buildPayload()['descriptive'], isNotNull);
    },
  );
}
