import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/data/datasources/product_attributes_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/data/repositories/product_attributes_repository_impl.dart';

import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/presentation/localization/attributes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/presentation/sections/product_attribute_values_section.dart';
import '../../../support/fake_catalog_api_client.dart';

void main() {
  test(
    'loads product option sets and sends a complete replacement on change',
    () async {
      final api = _OptionSetApiClient({
        '/rest/v1/v_product_type_attribute_defs': [
          {
            'kind': 'option_set',
            'item_id': 7,
            'option_set_id': 7,
            'name': 'Fabric',
            'is_required': true,
            'sort_order': 1,
          },
          {
            'kind': 'option_set',
            'item_id': 8,
            'option_set_id': 8,
            'name': 'Care',
            'is_required': false,
            'sort_order': 2,
          },
        ],
        '/rest/v1/v_product_attributes': [],
        '/rest/v1/product_option_values': [
          {'option_set_id': 7, 'option_id': 71, 'sort_order': 0},
          {'option_set_id': 8, 'option_id': 81, 'sort_order': 0},
        ],
        '/rest/v1/option_sets': [
          {
            'id': 7,
            'name': 'Fabric',
            'selection_type': 'single',
            'is_active': true,
          },
          {
            'id': 8,
            'name': 'Care',
            'selection_type': 'multiple',
            'is_active': true,
          },
        ],
        '/rest/v1/options': [
          {
            'id': 71,
            'name': 'Cotton',
            'option_set_id': 7,
            'sort_order': 0,
            'is_active': true,
          },
          {
            'id': 72,
            'name': 'Silk',
            'option_set_id': 7,
            'sort_order': 1,
            'is_active': true,
          },
          {
            'id': 81,
            'name': 'Wash',
            'option_set_id': 8,
            'sort_order': 0,
            'is_active': true,
          },
          {
            'id': 82,
            'name': 'Iron',
            'option_set_id': 8,
            'sort_order': 1,
            'is_active': true,
          },
          {
            'id': 83,
            'name': 'Inactive saved option',
            'option_set_id': 8,
            'sort_order': 2,
            'is_active': false,
          },
        ],
      });
      final section = ProductAttributesSection(
        productId: 91,
        repository: ProductAttributesRepositoryImpl(
          ProductAttributesRemoteDataSourceImpl(api),
        ),
      );

      await section.load(4);

      expect(section.failed, isFalse);
      expect(section.optionSets.map((set) => set.selectionType), [
        'single',
        'multiple',
      ]);
      expect(section.optionSets.last.options.map((option) => option.id), [
        81,
        82,
        83,
      ]);
      expect(section.selectedOptionIds(7), [71]);
      expect(section.selectedOptionIds(8), [81]);
      expect(section.isDirty, isFalse);
      expect(section.buildPayload().containsKey('option_values'), isFalse);

      section.updateOptionSet(8, [81, 82]);
      expect(section.isDirty, isTrue);
      expect(section.buildPayload()['option_values'], [
        {'option_set_id': 7, 'option_id': 71, 'sort_order': 0},
        {'option_set_id': 8, 'option_id': 81, 'sort_order': 0},
        {'option_set_id': 8, 'option_id': 82, 'sort_order': 1},
      ]);

      section.updateOptionSet(7, [71, 72]);
      expect(section.selectedOptionIds(7), [71]);
      section.updateOptionSet(7, []);
      expect(
        section.validate().any((issue) => issue.fieldKey == 'option_set:7'),
        isTrue,
      );
    },
  );

  test(
    'type-change impact count ignores option-set rows with colliding IDs',
    () async {
      final api = _OptionSetApiClient({
        '/rest/v1/v_product_type_attribute_defs': [
          {
            'kind': 'attribute',
            'item_id': 12,
            'name': 'Fit',
            'code': 'fit',
            'data_type': 'text',
            'is_required': false,
          },
          {
            'kind': 'option_set',
            'item_id': 11,
            'name': 'Fabric choices',
            'code': 'fabric_choices',
            'data_type': 'text',
            'is_required': true,
            'option_set_id': 11,
          },
        ],
        '/rest/v1/v_product_attributes': [
          {'kind': 'attribute', 'item_id': 11, 'display_value': 'Cotton'},
          {
            'kind': 'option_set',
            'item_id': 11,
            'display_value': 'not an attribute',
          },
        ],
      });
      final section = ProductAttributesSection(
        productId: 91,
        repository: ProductAttributesRepositoryImpl(
          ProductAttributesRemoteDataSourceImpl(api),
        ),
      );
      await section.load(4);

      api.responses['/rest/v1/v_product_type_attribute_defs'] = [
        {
          'kind': 'attribute',
          'item_id': 12,
          'name': 'Fit',
          'code': 'fit',
          'data_type': 'text',
          'is_required': false,
        },
        {
          'kind': 'option_set',
          'item_id': 11,
          'name': 'Fabric choices',
          'code': 'fabric_choices',
          'data_type': 'text',
          'is_required': true,
          'option_set_id': 11,
        },
      ];

      expect(await section.countValuesRemovedByTypeChange(5), 0);
      final definitionRequest = api.requests
          .where(
            (request) =>
                request.path == '/rest/v1/v_product_type_attribute_defs',
          )
          .last;
      expect(definitionRequest.query['select'], 'item_id,kind,option_set_id');
      final optionValuesRequest = api.requests
          .where((request) => request.path == '/rest/v1/product_option_values')
          .last;
      expect(optionValuesRequest.query['select'], 'option_set_id,option_id');
    },
  );

  test(
    'separates option-set definitions from attributes even when IDs collide',
    () async {
      final api = _OptionSetApiClient({
        '/rest/v1/v_product_type_attribute_defs': [
          {
            'kind': 'attribute',
            'item_id': 11,
            'name': 'Fabric',
            'code': 'fabric',
            'data_type': 'text',
            'is_required': false,
          },
          {
            'kind': 'option_set',
            'item_id': 11,
            'name': 'Fabric choices',
            'code': 'fabric_choices',
            'data_type': 'text',
            'is_required': true,
            'option_set_id': 11,
          },
          {
            'item_id': 12,
            'name': 'Season note',
            'code': 'season_note',
            'data_type': 'text',
            'is_required': false,
          },
        ],
        '/rest/v1/v_product_attributes': [
          {'kind': 'attribute', 'item_id': 11, 'display_value': 'Cotton'},
          {
            'kind': 'option_set',
            'item_id': 11,
            'display_value': 'not an attribute',
          },
        ],
      });
      final section = ProductAttributesSection(
        productId: 91,
        repository: ProductAttributesRepositoryImpl(
          ProductAttributesRemoteDataSourceImpl(api),
        ),
      );

      await section.load(4);

      expect(section.failed, isFalse);
      expect(section.definitions.map((item) => item.id), [11, 12]);
      expect(section.definitions.map((item) => item.name), [
        'Fabric',
        'Season note',
      ]);
      expect(section.values, {11: 'Cotton'});
      expect(section.buildPayload()['attributes'], [
        {'attribute_id': 11, 'value_text': 'Cotton'},
      ]);
    },
  );

  test(
    'attribute section validates required values and builds typed payload',
    () {
      final section = ProductAttributesSection(
        productId: 91,
        repository: ProductAttributesRepositoryImpl(
          ProductAttributesRemoteDataSourceImpl(FakeCatalogApiClient()),
        ),
      );
      section.definitions = const [
        AttributeDefinition(
          id: 11,
          name: 'Size label',
          code: 'size_label',
          dataType: 'text',
          isRequired: true,
          optionSetId: null,
        ),
        AttributeDefinition(
          id: 12,
          name: 'Fit',
          code: 'fit',
          dataType: 'option',
          isRequired: false,
          optionSetId: 21,
        ),
      ];
      _markReady(section);

      expect(
        section.validate().single.messageKey,
        ProductAttributesKeys.requiredValue,
      );

      section.update(11, 'Regular');
      section.update(12, 31);
      expect(section.validate(), isEmpty);
      expect(section.buildPayload(), {
        'attributes': [
          {'attribute_id': 11, 'value_text': 'Regular'},
          {'attribute_id': 12, 'option_id': 31},
        ],
      });
    },
  );

  test('loads only type-linked and persisted-value attributes', () async {
    final api = _OptionSetApiClient({
      '/rest/v1/attributes': [
        {
          'id': 11,
          'name': 'Fit',
          'code': 'fit',
          'data_type': 'text',
          'is_required': false,
          'is_active': true,
        },
        {
          'id': 12,
          'name': 'Fabric',
          'code': 'fabric',
          'data_type': 'text',
          'is_required': false,
          'is_active': true,
        },
        {
          'id': 13,
          'name': 'Season',
          'code': 'season',
          'data_type': 'text',
          'is_required': false,
          'is_active': true,
        },
      ],
      '/rest/v1/v_product_type_attribute_defs': [
        {'item_id': 11, 'kind': 'attribute', 'is_required': true},
      ],
      '/rest/v1/v_product_attributes': [
        {'kind': 'attribute', 'item_id': 12, 'display_value': 'Cotton'},
      ],
    });
    final section = ProductAttributesSection(
      productId: 91,
      repository: ProductAttributesRepositoryImpl(
        ProductAttributesRemoteDataSourceImpl(api),
      ),
    );

    await section.load(4);

    expect(section.definitions.map((item) => item.id).toSet(), {11, 12});
    expect(
      section.definitions.singleWhere((item) => item.id == 11).isTypeLinked,
      isTrue,
    );
    expect(
      section.definitions.singleWhere((item) => item.id == 12).isTypeLinked,
      isFalse,
    );
    expect(section.availableAttributes.map((item) => item.id), [13]);
    expect(section.values, {12: 'Cotton'});
  });

  test(
    'required linked attributes cannot be removed and optional removals clear values',
    () async {
      final api = _OptionSetApiClient({
        '/rest/v1/attributes': [
          {
            'id': 11,
            'name': 'Fit',
            'code': 'fit',
            'data_type': 'text',
            'is_required': true,
            'is_active': true,
          },
          {
            'id': 12,
            'name': 'Fabric',
            'code': 'fabric',
            'data_type': 'text',
            'is_required': false,
            'is_active': true,
          },
          {
            'id': 13,
            'name': 'Season',
            'code': 'season',
            'data_type': 'text',
            'is_required': false,
            'is_active': true,
          },
        ],
        '/rest/v1/v_product_type_attribute_defs': [
          {'item_id': 11, 'kind': 'attribute', 'is_required': true},
          {'item_id': 12, 'kind': 'attribute', 'is_required': false},
        ],
        '/rest/v1/v_product_attributes': [
          {'kind': 'attribute', 'item_id': 11, 'display_value': 'Regular'},
          {'kind': 'attribute', 'item_id': 12, 'display_value': 'Cotton'},
          {'kind': 'attribute', 'item_id': 13, 'display_value': 'Summer'},
        ],
      });
      final section = ProductAttributesSection(
        productId: 91,
        repository: ProductAttributesRepositoryImpl(
          ProductAttributesRemoteDataSourceImpl(api),
        ),
      );
      await section.load(4);

      section.removeAttribute(11);
      expect(section.values[11], 'Regular');
      expect(section.definitions.any((item) => item.id == 11), isTrue);

      section.removeAttribute(12);
      section.removeAttribute(13);
      expect(section.values, {11: 'Regular'});
      expect(section.buildPayload()['attributes'], [
        {'attribute_id': 11, 'value_text': 'Regular'},
      ]);
      expect(section.isDirty, isTrue);
    },
  );

  test('loads all attribute option sets in one request', () async {
    final api = _OptionSetApiClient({
      '/rest/v1/v_product_type_attribute_defs': [
        {
          'item_id': 11,
          'name': 'Fabric',
          'code': 'fabric',
          'data_type': 'option',
          'is_required': false,
          'option_set_id': 7,
        },
        {
          'item_id': 12,
          'name': 'Care',
          'code': 'care',
          'data_type': 'option',
          'is_required': false,
          'option_set_id': 8,
        },
      ],
      '/rest/v1/v_product_attributes': [],
      '/rest/v1/options': [
        {'id': 71, 'name': 'Cotton', 'option_set_id': 7, 'is_active': true},
        {'id': 72, 'name': 'Silk', 'option_set_id': 8, 'is_active': true},
        {
          'id': 73,
          'name': 'Archived fabric',
          'option_set_id': 7,
          'is_active': false,
        },
      ],
    });
    final section = ProductAttributesSection(
      productId: 91,
      repository: ProductAttributesRepositoryImpl(
        ProductAttributesRemoteDataSourceImpl(api),
      ),
    );

    await section.load(4);

    expect(section.options[7]!.map((option) => option.id), [71]);
    expect(section.options[8]!.map((option) => option.id), [72]);
    final optionRequests = api.requests
        .where((request) => request.path == '/rest/v1/options')
        .toList();
    expect(optionRequests, hasLength(1));
    expect(optionRequests.single.query['option_set_id'], 'in.(7,8)');
    expect(
      optionRequests.single.query['select'],
      'id,name,option_set_id,sort_order,is_active',
    );
    expect(
      optionRequests.every(
        (request) => !request.query.containsKey('is_active'),
      ),
      isTrue,
    );
  });

  test(
    'loads boolean and JSON attributes as their native types and preserves them on save',
    () async {
      final api = _OptionSetApiClient({
        '/rest/v1/v_product_type_attribute_defs': [
          {
            'item_id': 31,
            'name': 'Featured',
            'code': 'featured',
            'data_type': 'boolean',
            'is_required': false,
          },
          {
            'item_id': 32,
            'name': 'Metadata',
            'code': 'metadata',
            'data_type': 'json',
            'is_required': false,
          },
        ],
        '/rest/v1/v_product_attributes': [
          {'kind': 'attribute', 'item_id': 31, 'display_value': 'true'},
          {
            'kind': 'attribute',
            'item_id': 32,
            'display_value': '{"enabled":true,"tags":["new","sale"]}',
          },
        ],
      });
      final section = ProductAttributesSection(
        productId: 91,
        repository: ProductAttributesRepositoryImpl(
          ProductAttributesRemoteDataSourceImpl(api),
        ),
      );

      await section.load(4);

      expect(section.failed, isFalse);
      expect(section.values[31], isTrue);
      expect(section.values[32], {
        'enabled': true,
        'tags': ['new', 'sale'],
      });
      expect(section.isDirty, isFalse);
      section.update(32, {
        'enabled': true,
        'tags': ['new', 'sale'],
      });
      expect(section.isDirty, isFalse);
      section.update(32, {
        'enabled': false,
        'tags': ['new', 'sale'],
      });
      expect(section.isDirty, isTrue);
      section.update(32, {
        'enabled': true,
        'tags': ['new', 'sale'],
      });
      expect(section.isDirty, isFalse);

      final payload = section.buildPayload();
      expect(payload['attributes'], [
        {'attribute_id': 31, 'value_boolean': true},
        {
          'attribute_id': 32,
          'value_json': {
            'enabled': true,
            'tags': ['new', 'sale'],
          },
        },
      ]);
    },
  );

  test(
    'product type changes mark attributes dirty and send replacement payload',
    () async {
      final api = _OptionSetApiClient({
        '/rest/v1/attributes': [
          {
            'id': 11,
            'name': 'Fabric',
            'code': 'fabric',
            'data_type': 'text',
            'is_required': false,
            'is_active': true,
          },
        ],
        '/rest/v1/v_product_type_attribute_defs': [
          {
            'item_id': 11,
            'kind': 'attribute',
            'name': 'Fabric',
            'code': 'fabric',
            'data_type': 'text',
            'is_required': false,
          },
        ],
        '/rest/v1/v_product_attributes': [
          {'kind': 'attribute', 'item_id': 11, 'display_value': 'Cotton'},
        ],
      });
      final section = ProductAttributesSection(
        productId: 91,
        repository: ProductAttributesRepositoryImpl(
          ProductAttributesRemoteDataSourceImpl(api),
        ),
      );
      await section.load(4);
      expect(section.isDirty, isFalse);

      api.responses['/rest/v1/v_product_type_attribute_defs'] = [];
      await section.load(5);

      expect(section.definitions.map((definition) => definition.id), [11]);
      expect(section.values, {11: 'Cotton'});
      expect(section.isDirty, isTrue);
      expect(section.dirtyChanges, 1);
      expect(section.buildPayload()['attributes'], [
        {'attribute_id': 11, 'value_text': 'Cotton'},
      ]);

      section.discard();
      expect(section.isDirty, isFalse);
    },
  );

  test('does not count product attributes as removed on type change', () async {
    final api = _OptionSetApiClient({
      '/rest/v1/attributes': [
        {
          'id': 11,
          'name': 'Fabric',
          'code': 'fabric',
          'data_type': 'text',
          'is_required': false,
          'is_active': true,
        },
        {
          'id': 12,
          'name': 'Fit',
          'code': 'fit',
          'data_type': 'text',
          'is_required': false,
          'is_active': true,
        },
      ],
      '/rest/v1/v_product_type_attribute_defs': [
        {
          'item_id': 11,
          'kind': 'attribute',
          'name': 'Fabric',
          'code': 'fabric',
          'data_type': 'text',
          'is_required': false,
        },
        {
          'item_id': 12,
          'kind': 'attribute',
          'name': 'Fit',
          'code': 'fit',
          'data_type': 'text',
          'is_required': false,
        },
      ],
      '/rest/v1/v_product_attributes': [
        {'kind': 'attribute', 'item_id': 11, 'display_value': 'Cotton'},
        {'kind': 'attribute', 'item_id': 12, 'display_value': 'Regular'},
      ],
    });
    final section = ProductAttributesSection(
      productId: 91,
      repository: ProductAttributesRepositoryImpl(
        ProductAttributesRemoteDataSourceImpl(api),
      ),
    );
    await section.load(4);

    api.responses['/rest/v1/v_product_type_attribute_defs'] = [
      {
        'item_id': 12,
        'kind': 'attribute',
        'name': 'Fit',
        'code': 'fit',
        'data_type': 'text',
        'is_required': false,
      },
    ];

    expect(await section.countValuesRemovedByTypeChange(5), 0);
  });

  test('validates JSON text and sends decoded JSON objects', () {
    final section = ProductAttributesSection(
      productId: 91,
      repository: ProductAttributesRepositoryImpl(
        ProductAttributesRemoteDataSourceImpl(FakeCatalogApiClient()),
      ),
    );
    section.definitions = const [
      AttributeDefinition(
        id: 45,
        name: 'Metadata',
        code: 'metadata',
        dataType: 'json',
        isRequired: false,
        optionSetId: null,
      ),
    ];
    _markReady(section);

    section.update(45, '{"enabled":true,"tags":["new","sale"]}');
    expect(section.validate(), isEmpty);
    expect(section.buildPayload()['attributes'], [
      {
        'attribute_id': 45,
        'value_json': {
          'enabled': true,
          'tags': ['new', 'sale'],
        },
      },
    ]);

    section.update(45, '{"enabled":');
    expect(section.validate(), hasLength(1));
    expect(
      section.validate().single.messageKey,
      ProductAttributesKeys.invalidJson,
    );
  });

  test(
    'blocks saving an invalid numeric attribute instead of sending null',
    () {
      final section = ProductAttributesSection(
        productId: 91,
        repository: ProductAttributesRepositoryImpl(
          ProductAttributesRemoteDataSourceImpl(FakeCatalogApiClient()),
        ),
      );
      section.definitions = const [
        AttributeDefinition(
          id: 41,
          name: 'Weight',
          code: 'weight',
          dataType: 'number',
          isRequired: false,
          optionSetId: null,
        ),
      ];
      _markReady(section);

      section.update(41, 'not-a-number');

      expect(section.validate(), hasLength(1));
      expect(
        section.validate().single.messageKey,
        ProductAttributesKeys.invalidNumber,
      );
    },
  );

  test('accepts comma decimals and sends a numeric value', () {
    final section = ProductAttributesSection(
      productId: 91,
      repository: ProductAttributesRepositoryImpl(
        ProductAttributesRemoteDataSourceImpl(FakeCatalogApiClient()),
      ),
    );
    section.definitions = const [
      AttributeDefinition(
        id: 42,
        name: 'Weight',
        code: 'weight',
        dataType: 'number',
        isRequired: false,
        optionSetId: null,
      ),
    ];
    _markReady(section);

    section.update(42, '12,5');

    expect(section.validate(), isEmpty);
    expect(section.buildPayload()['attributes'], [
      {'attribute_id': 42, 'value_number': 12.5},
    ]);
  });

  test('rejects ambiguous numeric separators and validates calendar dates', () {
    final section = ProductAttributesSection(
      productId: 91,
      repository: ProductAttributesRepositoryImpl(
        ProductAttributesRemoteDataSourceImpl(FakeCatalogApiClient()),
      ),
    );
    section.definitions = const [
      AttributeDefinition(
        id: 43,
        name: 'Weight',
        code: 'weight',
        dataType: 'number',
        isRequired: false,
        optionSetId: null,
      ),
      AttributeDefinition(
        id: 44,
        name: 'Launch date',
        code: 'launch_date',
        dataType: 'date',
        isRequired: false,
        optionSetId: null,
      ),
    ];
    _markReady(section);

    section.update(43, '1.234,5');
    section.update(44, '2026-02-30');

    expect(section.validate(), hasLength(2));
    expect(
      section.validate().map((issue) => issue.messageKey),
      containsAll([
        ProductAttributesKeys.invalidNumber,
        ProductAttributesKeys.invalidDate,
      ]),
    );

    section.update(43, '1234,5');
    section.update(44, '2026-02-28');
    expect(section.validate(), isEmpty);
    expect(section.buildPayload()['attributes'], [
      {'attribute_id': 43, 'value_number': 1234.5},
      {'attribute_id': 44, 'value_date': '2026-02-28'},
    ]);
  });

  test(
    'refuses to edit attributes when a stored boolean cannot be decoded',
    () async {
      final api = _OptionSetApiClient({
        '/rest/v1/v_product_type_attribute_defs': [
          {
            'item_id': 31,
            'name': 'Featured',
            'code': 'featured',
            'data_type': 'boolean',
            'is_required': false,
          },
        ],
        '/rest/v1/v_product_attributes': [
          {'kind': 'attribute', 'item_id': 31, 'display_value': 'unknown'},
        ],
      });
      final section = ProductAttributesSection(
        productId: 91,
        repository: ProductAttributesRepositoryImpl(
          ProductAttributesRemoteDataSourceImpl(api),
        ),
      );

      await section.load(4);

      expect(section.failed, isTrue);
      expect(section.loading, isFalse);
      expect(section.values, isEmpty);
    },
  );

  test(
    'empty product type clears previous attribute definitions and values',
    () async {
      final api = _OptionSetApiClient({
        '/rest/v1/attributes': [
          {
            'id': 11,
            'name': 'Fit',
            'code': 'fit',
            'data_type': 'text',
            'is_required': true,
            'is_active': true,
          },
        ],
        '/rest/v1/v_product_type_attribute_defs': [
          {
            'item_id': 11,
            'name': 'Fit',
            'code': 'fit',
            'data_type': 'text',
            'is_required': true,
            'kind': 'attribute',
          },
        ],
        '/rest/v1/v_product_attributes': [
          {'kind': 'attribute', 'item_id': 11, 'display_value': 'Regular'},
        ],
      });
      final section = ProductAttributesSection(
        productId: 91,
        repository: ProductAttributesRepositoryImpl(
          ProductAttributesRemoteDataSourceImpl(api),
        ),
      );
      await section.load(4);
      expect(section.values, {11: 'Regular'});

      await section.load(0);

      expect(section.productTypeId, 0);
      expect(section.definitions, isEmpty);
      expect(section.values, isEmpty);
      expect(section.options, isEmpty);
      expect(section.loading, isFalse);
      expect(api.requests.length, 4);
    },
  );

  test(
    'changing product type keeps values for attributes not linked to the new type',
    () async {
      final api = _OptionSetApiClient({
        '/rest/v1/attributes': [
          {
            'id': 11,
            'name': 'Fit',
            'code': 'fit',
            'data_type': 'text',
            'is_required': false,
            'is_active': true,
          },
          {
            'id': 22,
            'name': 'Fabric',
            'code': 'fabric',
            'data_type': 'text',
            'is_required': false,
            'is_active': true,
          },
        ],
        '/rest/v1/v_product_type_attribute_defs': [
          {
            'item_id': 11,
            'name': 'Fit',
            'code': 'fit',
            'data_type': 'text',
            'is_required': false,
            'kind': 'attribute',
          },
        ],
        '/rest/v1/v_product_attributes': [
          {'kind': 'attribute', 'item_id': 11, 'display_value': 'Regular'},
        ],
      });
      final section = ProductAttributesSection(
        productId: 91,
        repository: ProductAttributesRepositoryImpl(
          ProductAttributesRemoteDataSourceImpl(api),
        ),
      );
      await section.load(4);
      expect(section.values, {11: 'Regular'});

      api.responses['/rest/v1/v_product_type_attribute_defs'] = [
        {
          'item_id': 22,
          'name': 'Fabric',
          'code': 'fabric',
          'data_type': 'text',
          'is_required': false,
          'kind': 'attribute',
        },
      ];
      api.responses['/rest/v1/v_product_attributes'] = [
        {'kind': 'attribute', 'item_id': 11, 'display_value': 'Regular'},
      ];
      await section.load(5);

      expect(section.productTypeId, 5);
      expect(section.definitions.map((definition) => definition.id).toSet(), {
        11,
        22,
      });
      expect(section.values, {11: 'Regular'});
      expect(section.values.containsKey(11), isTrue);
    },
  );
}

class _OptionSetApiClient extends FakeCatalogApiClient {
  _OptionSetApiClient(this.responses);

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
    var rows = responses[path.toStringPath()] ?? const [];
    if (path.toStringPath() == '/rest/v1/attributes' &&
        !responses.containsKey('/rest/v1/attributes')) {
      rows = [
        for (final row
            in responses['/rest/v1/v_product_type_attribute_defs'] ??
                const <Map<String, dynamic>>[])
          if (row['kind'] == null || row['kind'] == 'attribute')
            {
              'id': row['item_id'],
              'name': row['name'],
              'code': row['code'],
              'data_type': row['data_type'],
              'is_required': row['is_required'],
              'option_set_id': row['option_set_id'],
              'unit_id': row['unit_id'],
              'is_active': true,
            },
      ];
    }
    if (path.toStringPath() == '/rest/v1/options') {
      final filter = query['option_set_id'] as String;
      final ids = filter
          .substring('in.('.length, filter.length - 1)
          .split(',')
          .map(int.parse)
          .toSet();
      rows = rows
          .where(
            (row) =>
                ids.contains(row['option_set_id']) &&
                (query['is_active'] != 'eq.true' || row['is_active'] == true),
          )
          .toList(growable: false);
    }
    if (fromJsonList != null) {
      return ApiSuccess<T>(fromJsonList(rows));
    }
    throw StateError('A list response parser is required.');
  }
}

void _markReady(ProductAttributesSection section) {
  section.loading = false;
  section.failed = false;
}
