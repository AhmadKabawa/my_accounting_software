import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/presentation/localization/attributes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/presentation/sections/product_attribute_values_section.dart';
import '../../../support/fake_catalog_api_client.dart';

void main() {
  test(
    'attribute section validates required values and builds typed payload',
    () {
      final section = ProductAttributesSection(
        productId: 91,
        api: FakeCatalogApiClient(),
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
        'option_values': [
          {'option_set_id': 21, 'option_id': 31, 'sort_order': 0},
        ],
      });
    },
  );

  test(
    'loads each attribute option list from its own option_set_id',
    () async {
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
          {
            'id': 71,
            'name': 'Cotton',
            'option_set_id': 7,
            'is_active': true,
          },
          {
            'id': 72,
            'name': 'Silk',
            'option_set_id': 8,
            'is_active': true,
          },
          {
            'id': 73,
            'name': 'Archived fabric',
            'option_set_id': 7,
            'is_active': false,
          },
        ],
      });
      final section = ProductAttributesSection(productId: 91, api: api);

      await section.load(4);

      expect(section.options[7]!.map((option) => option.id), [71]);
      expect(section.options[8]!.map((option) => option.id), [72]);
      final optionRequests = api.requests
          .where((request) => request.path == '/rest/v1/options')
          .toList();
      expect(
        optionRequests.map((request) => request.query['option_set_id']),
        ['eq.7', 'eq.8'],
      );
      expect(
        optionRequests.every(
          (request) => request.query['is_active'] == 'eq.true',
        ),
        isTrue,
      );
    },
  );

  test(
    'empty product type clears previous attribute definitions and values',
    () async {
      final api = FakeCatalogApiClient()
        ..rows = [
          {
            'item_id': 11,
            'name': 'Fit',
            'code': 'fit',
            'data_type': 'text',
            'is_required': true,
            'kind': 'attribute',
            'display_value': 'Regular',
          },
        ];
      final section = ProductAttributesSection(productId: 91, api: api);
      await section.load(4);
      expect(section.values, {11: 'Regular'});

      await section.load(0);

      expect(section.productTypeId, 0);
      expect(section.definitions, isEmpty);
      expect(section.values, isEmpty);
      expect(section.options, isEmpty);
      expect(section.loading, isFalse);
      expect(api.requests.length, 2);
    },
  );

  test(
    'changing product type discards values outside its definitions',
    () async {
      final api = FakeCatalogApiClient()
        ..rows = [
          {
            'item_id': 11,
            'name': 'Fit',
            'code': 'fit',
            'data_type': 'text',
            'is_required': false,
            'kind': 'attribute',
            'display_value': 'Regular',
          },
        ];
      final section = ProductAttributesSection(productId: 91, api: api);
      await section.load(4);
      expect(section.values, {11: 'Regular'});

      api.rows = [
        {
          'item_id': 22,
          'name': 'Fabric',
          'code': 'fabric',
          'data_type': 'text',
          'is_required': false,
          'kind': 'attribute',
          'display_value': 'Cotton',
        },
      ];
      await section.load(5);

      expect(section.productTypeId, 5);
      expect(section.values, {22: 'Cotton'});
      expect(section.values.containsKey(11), isFalse);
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
    if (path.toStringPath() == '/rest/v1/options') {
      final filter = query['option_set_id'] as String;
      final optionSetId = int.parse(filter.substring('eq.'.length));
      rows = rows
          .where(
            (row) =>
                row['option_set_id'] == optionSetId &&
                row['is_active'] == true,
          )
          .toList(growable: false);
    }
    if (fromJsonList != null) {
      return ApiSuccess<T>(fromJsonList(rows));
    }
    throw StateError('A list response parser is required.');
  }
}
