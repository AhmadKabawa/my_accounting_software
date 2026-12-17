import 'dart:convert';

import 'package:accounting_software/app/core/storage/storage_keys.dart';
import 'package:accounting_software/app/core/storage/storage_service.dart';

import '../template/print_template.dart';
import '../template/print_template_codec.dart';

final class LocalPrintTemplateCache {
  LocalPrintTemplateCache(this._storage);
  final StorageService _storage;

  Future<List<PrintTemplate>> readAll() async {
    try {
      final raw = await _storage.read<String>(StorageKeys.printTemplateCache);
      if (raw == null) return const [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final templates = <PrintTemplate>[];
      for (final item in decoded) {
        if (item is! String) continue;
        final result = PrintTemplateCodec.decode(item);
        if (result is PrintTemplateDecoded) templates.add(result.template);
      }
      return List.unmodifiable(templates);
    } on Object {
      return const [];
    }
  }

  Future<void> writeAll(Iterable<PrintTemplate> templates) async {
    final encoded = templates.map(PrintTemplateCodec.encode).toList(growable: false);
    await _storage.write<String>(StorageKeys.printTemplateCache, jsonEncode(encoded));
  }
}