import 'dart:convert';

import 'package:accounting_software/app/core/storage/storage_keys.dart';
import 'package:accounting_software/app/core/storage/storage_service.dart';

import '../template/print_template.dart';
import '../template/print_template_codec.dart';
import 'print_template_repository.dart';

final class LocalPrintTemplateCache {
  LocalPrintTemplateCache(this._storage);

  final StorageService _storage;

  Future<List<StoredPrintTemplate>> readStoredAll() async {
    final raw = await _storage.read<String>(StorageKeys.printTemplateCache);
    if (raw == null) return const [];
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException {
      return const [];
    }
    if (decoded is! List) return const [];
    final templates = <StoredPrintTemplate>[];
    for (final item in decoded) {
      final stored = _decodeItem(item);
      if (stored != null) templates.add(stored);
    }
    return List.unmodifiable(templates);
  }

  Future<void> writeStoredAll(Iterable<StoredPrintTemplate> templates) async {
    final encoded = templates
        .where((item) => !item.isBuiltIn)
        .map(_encodeItem)
        .toList(growable: false);
    await _storage.write<String>(
      StorageKeys.printTemplateCache,
      jsonEncode(encoded),
    );
  }

  /// Legacy P1 API retained for callers that only need templates.
  Future<List<PrintTemplate>> readAll() async => [
    for (final item in await readStoredAll()) item.template,
  ];

  /// Legacy P1 API writes entries in the new envelope without metadata.
  Future<void> writeAll(Iterable<PrintTemplate> templates) async {
    await writeStoredAll([
      for (final template in templates)
        StoredPrintTemplate(template: template),
    ]);
  }

  Map<String, Object?> _encodeItem(StoredPrintTemplate stored) {
    final remote = stored.remote;
    return {
      'template': PrintTemplateCodec.encode(stored.template),
      if (remote != null)
        'remote': {
          'dbId': remote.dbId,
          'updatedAt': remote.updatedAt.toIso8601String(),
          'isDefault': remote.isDefault,
          'isActive': remote.isActive,
        },
    };
  }

  StoredPrintTemplate? _decodeItem(Object? item) {
    // P1 cache stored a JSON list of codec strings. Keep those entries valid.
    if (item is String) {
      final decoded = PrintTemplateCodec.decode(item);
      if (decoded is PrintTemplateDecoded) {
        return StoredPrintTemplate(template: decoded.template);
      }
      return null;
    }
    if (item is! Map<String, Object?>) return null;
    final map = Map<String, Object?>.from(item);
    final source = map['template'];
    if (source is! String) return null;
    final decoded = PrintTemplateCodec.decode(source);
    if (decoded is! PrintTemplateDecoded) return null;
    final remoteRaw = map['remote'];
    PrintTemplateRemoteMeta? remote;
    if (remoteRaw is Map<String, Object?>) {
      final values = Map<String, Object?>.from(remoteRaw);
      final dbId = _asInt(values['dbId']);
      final updatedAt = DateTime.tryParse('${values['updatedAt'] ?? ''}');
      if (dbId != null && updatedAt != null) {
        remote = PrintTemplateRemoteMeta(
          dbId: dbId,
          updatedAt: updatedAt,
          isDefault: values['isDefault'] == true,
          isActive: values['isActive'] != false,
        );
      }
    }
    return StoredPrintTemplate(
      template: decoded.template,
      remote: remote,
    );
  }

  int? _asInt(Object? value) =>
      value is int ? value : int.tryParse('$value');
}
