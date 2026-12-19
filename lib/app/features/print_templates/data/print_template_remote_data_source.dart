import 'dart:convert';

import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';

import 'print_templates_endpoints.dart';

final class PrintTemplateRemoteDataSource
    implements ManagedPrintTemplateRemoteSource {
  const PrintTemplateRemoteDataSource(this._api);

  final IApiClient _api;

  static const _databaseSchemaVersion = 1;

  static const _select =
      'id,uuid,name,kind,printer_role,width_mm,height_mm,'
      'schema_version,definition,is_default,is_active,updated_at';

  @override
  Future<PrintTemplate?> fetch(String id) async =>
      (await fetchStored(id))?.template;

  @override
  Future<List<PrintTemplate>> fetchAll() async => [
    for (final item in await fetchAllStored()) item.template,
  ];

  @override
  Future<StoredPrintTemplate?> fetchStored(String id) async {
    final result = await _api.get<List<Map<String, Object?>>>(
      PrintTemplatesEndpoints.templates,
      queryParameters: {'select': _select, 'uuid': 'eq.$id', 'limit': '1'},
      fromJsonList: (rows) => rows
          .whereType<Map<String, Object?>>()
          .map((row) => Map<String, Object?>.from(row))
          .toList(growable: false),
      requiresAuth: true,
    );
    return switch (result) {
      ApiSuccess(:final data) => _firstValid(data),
      ApiFailure(:final exception) => throw exception,
    };
  }

  @override
  Future<List<StoredPrintTemplate>> fetchAllStored() async {
    final result = await _api.get<List<Map<String, Object?>>>(
      PrintTemplatesEndpoints.templates,
      queryParameters: {
        'select': _select,
        'order': 'kind.asc,name.asc',
        'limit': '500',
      },
      fromJsonList: (rows) => rows
          .whereType<Map<String, Object?>>()
          .map((row) => Map<String, Object?>.from(row))
          .toList(growable: false),
      requiresAuth: true,
    );
    return switch (result) {
      ApiSuccess(:final data) => _decodeRows(data),
      ApiFailure(:final exception) => throw exception,
    };
  }

  @override
  Future<PrintTemplateSaveResult> save({
    required PrintTemplate template,
    required int? dbId,
    required DateTime? expectedUpdatedAt,
    required bool isDefault,
    required bool isActive,
  }) async {
    final result = await _api.post<Map<String, Object?>>(
      PrintTemplatesEndpoints.saveTemplate,
      data: {
        'p_template_id': dbId,
        'p_expected_updated_at': expectedUpdatedAt?.toIso8601String(),
        'p_payload': {
          'name': template.name,
          'kind': _kindToDb(template.kind),
          'printer_role': template.printerRole.name,
          'width_mm': template.widthMm,
          'height_mm': template.heightMm,
          'schema_version': _databaseSchemaVersion,
          'definition': jsonDecode(PrintTemplateCodec.encode(template)),
          'is_default': isDefault,
          'is_active': isActive,
        },
      },
      fromJson: (json) => Map<String, Object?>.from(json),
      requiresAuth: true,
    );
    return switch (result) {
      ApiSuccess(:final data) => _saved(data),
      ApiFailure(:final exception) => _saveFailure(exception),
    };
  }

  StoredPrintTemplate? _firstValid(List<Map<String, Object?>> rows) {
    for (final row in rows) {
      final stored = _decodeRow(row);
      if (stored != null) return stored;
    }
    return null;
  }

  List<StoredPrintTemplate> _decodeRows(List<Map<String, Object?>> rows) => [
    for (final row in rows) ?_decodeRow(row),
  ];

  StoredPrintTemplate? _decodeRow(Map<String, Object?> row) {
    try {
      final definition = row['definition'];
      if (definition is! Map<String, Object?>) return null;
      final root = Map<String, Object?>.from(definition);
      final uuid = row['uuid']?.toString();
      final name = row['name']?.toString();
      final kind = _kindFromDb(row['kind']?.toString());
      final role = row['printer_role']?.toString();
      final width = _asDouble(row['width_mm']);
      final height = _asDouble(row['height_mm']);
      final schemaVersion = _asInt(row['schema_version']);
      final dbId = _asInt(row['id']);
      final updatedAt = DateTime.tryParse(row['updated_at']?.toString() ?? '');
      if (uuid == null ||
          uuid.isEmpty ||
          name == null ||
          kind == null ||
          role == null ||
          width == null ||
          (height == null && kind != PrintTemplateKind.sheet) ||
          schemaVersion == null ||
          dbId == null ||
          updatedAt == null) {
        return null;
      }
      root['id'] = uuid;
      root['name'] = name;
      root['kind'] = kind.name;
      root['printerRole'] = role;
      root['widthMm'] = width;
      // The nullable DB column is authoritative. Sheet templates may derive
      // their physical height from the sheet grid and margins.
      root['heightMm'] = height;
      // The DB column is independent from the codec version in definition.
      root.putIfAbsent('schemaVersion', () => schemaVersion);
      final decoded = PrintTemplateCodec.decode(jsonEncode(root));
      if (decoded is! PrintTemplateDecoded) return null;
      return StoredPrintTemplate(
        template: decoded.template,
        remote: PrintTemplateRemoteMeta(
          dbId: dbId,
          updatedAt: updatedAt,
          isDefault: row['is_default'] == true,
          isActive: row['is_active'] != false,
        ),
      );
    } on Object {
      // A malformed row is isolated; other rows still load.
      return null;
    }
  }

  PrintTemplateSaveResult _saved(Map<String, Object?> row) {
    final stored = _decodeRow(row);
    if (stored == null) {
      return const PrintTemplateSaveFailed(UnexpectedFailure());
    }
    return PrintTemplateSaved(stored);
  }

  PrintTemplateSaveResult _saveFailure(Object exception) {
    if (exception is ApiException) {
      if (exception.errorCode == 'ERP31') {
        return const PrintTemplateConflict();
      }
      if (exception.errorCode == 'ERP32') {
        return PrintTemplateInvalid(ExceptionMapper.map(exception));
      }
      if (exception.errorCode == 'ERP16') {
        return PrintTemplateForbidden(ExceptionMapper.map(exception));
      }
      if (exception.errorCode == '23505') {
        return PrintTemplateInvalid(ExceptionMapper.map(exception));
      }
      return PrintTemplateSaveFailed(ExceptionMapper.map(exception));
    }
    if (exception is Exception) {
      return PrintTemplateSaveFailed(
        ExceptionMapper.map(
          ApiException.unknown(serverMessage: exception.toString()),
        ),
      );
    }
    return const PrintTemplateSaveFailed(UnexpectedFailure());
  }

  PrintTemplateKind? _kindFromDb(String? value) => switch (value) {
    'label' => PrintTemplateKind.label,
    'price_tag' => PrintTemplateKind.priceTag,
    'sheet' => PrintTemplateKind.sheet,
    _ => null,
  };

  String _kindToDb(PrintTemplateKind kind) => switch (kind) {
    PrintTemplateKind.label => 'label',
    PrintTemplateKind.priceTag => 'price_tag',
    PrintTemplateKind.sheet => 'sheet',
  };

  int? _asInt(Object? value) =>
      value is int ? value : int.tryParse(value?.toString() ?? '');

  double? _asDouble(Object? value) => value is num
      ? value.toDouble()
      : double.tryParse(value?.toString() ?? '');
}
