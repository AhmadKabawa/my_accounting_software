import 'dart:convert';

import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/features/print_templates/data/print_template_remote_data_source.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

final class _Api implements IApiClient {
  _Api({this.getResult, this.postResult});

  final Object? getResult;
  final Object? postResult;
  Map<String, Object?>? lastPostData;

  @override
  Future<ApiResult<T>> get<T>(
    AppEndpoint path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    JsonFactory<T>? fromJson,
    JsonListFactory<T>? fromJsonList,
    CancelToken? cancelToken,
    bool requiresAuth = true,
  }) async => getResult as ApiResult<T>;

  @override
  Future<ApiResult<T>> post<T>(
    AppEndpoint path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    JsonFactory<T>? fromJson,
    JsonListFactory<T>? fromJsonList,
    CancelToken? cancelToken,
    bool requiresAuth = true,
  }) async {
    if (data is Map<String, Object?>) {
      lastPostData = Map<String, Object?>.from(data);
    }
    return postResult as ApiResult<T>;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

PrintTemplate _template(String id) => PrintTemplate(
  id: id,
  name: 'Definition name',
  kind: PrintTemplateKind.label,
  printerRole: PrinterRole.label,
  widthMm: 50,
  heightMm: 30,
  schemaVersion: 1,
  elements: const [PrintStaticTextElement('Sample')],
);

Map<String, Object?> _row({
  String uuid = 'remote-uuid',
  String name = 'Column name',
  String kind = 'price_tag',
  String role = 'document',
  bool active = true,
}) => {
  'id': 42,
  'uuid': uuid,
  'name': name,
  'kind': kind,
  'printer_role': role,
  'width_mm': 62,
  'height_mm': 38,
  'schema_version': 1,
  'definition': jsonDecode(
    PrintTemplateCodec.encode(_template('definition-id')),
  ),
  'is_default': true,
  'is_active': active,
  'updated_at': '2026-12-17T12:30:45.123456Z',
};

void main() {
  test(
    'row mapping uses UUID, kind conversion and authoritative columns',
    () async {
      final api = _Api(
        getResult: ApiSuccess<List<Map<String, Object?>>>([_row()]),
      );
      final source = PrintTemplateRemoteDataSource(api);
      final stored = await source.fetchStored('remote-uuid');

      expect(stored?.template.id, 'remote-uuid');
      expect(stored?.template.name, 'Column name');
      expect(stored?.template.kind, PrintTemplateKind.priceTag);
      expect(stored?.template.printerRole, PrinterRole.document);
      expect(stored?.template.widthMm, 62);
      expect(stored?.template.heightMm, 38);
      expect(stored?.remote?.dbId, 42);
      expect(stored?.remote?.updatedAt.microsecond, 456);
      expect(stored?.remote?.isDefault, isTrue);
    },
  );

  test('save keeps DB schema version separate from codec v2', () async {
    final api = _Api(
      postResult: ApiSuccess<Map<String, Object?>>(_row()),
    );
    final template = _template('new-template').copyWith(
      schemaVersion: 2,
      elements: const [
        PrintImageElement(
          assetPath: 'templates/logo.png',
          widthMm: 18,
          heightMm: 12,
        ),
      ],
    );
    await PrintTemplateRemoteDataSource(api).save(
      template: template,
      dbId: null,
      expectedUpdatedAt: null,
      isDefault: false,
      isActive: true,
    );
    final payload = api.lastPostData!['p_payload'] as Map<String, Object?>;
    expect(payload['schema_version'], 1);
    expect(
      (payload['definition'] as Map<String, Object?>)['schemaVersion'],
      2,
    );
  });

  test('codec v2 definition is independent from DB schema_version', () async {
    final row = _row();
    final definition = Map<String, Object?>.from(row['definition']! as Map);
    definition['schemaVersion'] = 2;
    definition['elements'] = [
      {
        'type': 'image',
        'assetPath': 'templates/logo.png',
        'widthMm': 18,
        'heightMm': 12,
        'fit': 'contain',
        'priority': 0,
        'visible': true,
      },
    ];
    row['definition'] = definition;
    row['schema_version'] = 1;
    final stored = await PrintTemplateRemoteDataSource(
      _Api(getResult: ApiSuccess<List<Map<String, Object?>>>([row])),
    ).fetchStored('remote-uuid');
    expect(stored?.template.schemaVersion, 2);
    expect(stored?.template.elements.single, isA<PrintImageElement>());
  });

  test('sheet row with null height derives dimensions from its grid', () async {
    final row = _row(kind: 'sheet', role: 'document');
    row['height_mm'] = null;
    row['width_mm'] = 100;
    final definition = Map<String, Object?>.from(row['definition']! as Map);
    definition['kind'] = 'sheet';
    definition['heightMm'] = null;
    definition['sheet'] = {
      'columns': 2,
      'rows': 2,
      'cellWidthMm': 45,
      'cellHeightMm': 35,
      'gapXMm': 5,
      'gapYMm': 5,
    };
    row['definition'] = definition;
    final api = _Api(getResult: ApiSuccess<List<Map<String, Object?>>>([row]));

    final stored = await PrintTemplateRemoteDataSource(
      api,
    ).fetchStored('remote-uuid');

    expect(stored, isNotNull);
    expect(stored!.template.kind, PrintTemplateKind.sheet);
    expect(stored.template.heightMm, isNull);
    expect(stored.template.resolvedHeightMm, 75);
  });

  test('a malformed row is skipped without dropping valid rows', () async {
    final api = _Api(
      getResult: ApiSuccess<List<Map<String, Object?>>>([
        {'id': 'bad', 'definition': '<script>bad</script>'},
        _row(uuid: 'valid-row'),
      ]),
    );
    final rows = await PrintTemplateRemoteDataSource(api).fetchAllStored();
    expect(rows, hasLength(1));
    expect(rows.single.template.id, 'valid-row');
  });

  test('save sends RPC arguments and returns stored metadata', () async {
    final api = _Api(
      postResult: ApiSuccess<Map<String, Object?>>(
        _row(uuid: 'saved-uuid', active: false),
      ),
    );
    final source = PrintTemplateRemoteDataSource(api);
    final expected = DateTime.utc(2026, 12, 17, 12, 0, 0, 123, 456);
    final result = await source.save(
      template: _template('saved-uuid'),
      dbId: 42,
      expectedUpdatedAt: expected,
      isDefault: true,
      isActive: false,
    );

    expect(result, isA<PrintTemplateSaved>());
    expect((result as PrintTemplateSaved).value.remote?.isActive, isFalse);
    expect(api.lastPostData?['p_template_id'], 42);
    expect(
      api.lastPostData?['p_expected_updated_at'],
      expected.toIso8601String(),
    );
    final payload = api.lastPostData?['p_payload'] as Map<String, Object?>;
    expect(payload['kind'], 'label');
    expect(payload['printer_role'], 'label');
    expect(payload['is_default'], isTrue);
    expect(payload['is_active'], isFalse);
    expect(payload['definition'], isA<Map>());
  });

  test('ERP31, ERP32, ERP16 and duplicate names have typed outcomes', () async {
    Future<PrintTemplateSaveResult> saveFailure(ApiException exception) {
      final source = PrintTemplateRemoteDataSource(
        _Api(postResult: ApiFailure<Map<String, Object?>>(exception)),
      );
      return source.save(
        template: _template('failure'),
        dbId: null,
        expectedUpdatedAt: null,
        isDefault: false,
        isActive: true,
      );
    }

    expect(
      await saveFailure(ApiException.erp(errorCode: 'ERP31')),
      isA<PrintTemplateConflict>(),
    );
    expect(
      await saveFailure(ApiException.erp(errorCode: 'ERP32')),
      isA<PrintTemplateInvalid>(),
    );
    expect(
      await saveFailure(ApiException.erp(errorCode: 'ERP16')),
      isA<PrintTemplateForbidden>(),
    );
    expect(
      await saveFailure(ApiException.conflict(errorCode: '23505')),
      isA<PrintTemplateInvalid>(),
    );
  });
}
