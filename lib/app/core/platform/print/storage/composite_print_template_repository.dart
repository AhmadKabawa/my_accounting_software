import 'dart:convert';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';

import '../template/print_template.dart';
import '../template/print_template_codec.dart';
import 'built_in_print_templates.dart';
import 'local_print_template_cache.dart';
import 'print_template_repository.dart';

final class CompositePrintTemplateRepository
    implements PrintTemplateRepository {
  CompositePrintTemplateRepository({
    required this.cache,
    this.remote,
    List<PrintTemplate>? builtIns,
  }) : builtIns = List.unmodifiable(builtIns ?? BuiltInPrintTemplates.all);

  final LocalPrintTemplateCache cache;
  final PrintTemplateRemoteSource? remote;
  final List<PrintTemplate> builtIns;

  @override
  Future<PrintTemplate?> getById(String id) async =>
      (await getStoredById(id))?.template;

  @override
  Future<StoredPrintTemplate?> getStoredById(String id) async {
    final builtIn = _builtIn(id);
    if (builtIn != null) {
      return StoredPrintTemplate(template: builtIn, isBuiltIn: true);
    }
    final source = remote;
    if (source is ManagedPrintTemplateRemoteSource) {
      StoredPrintTemplate? found;
      try {
        found = await source.fetchStored(id);
      } on Object {
        // The stale cache remains the fallback when the remote source is down.
      }
      if (found != null) {
        await _cacheRemote([found]);
        return found.remote?.isActive == false ? null : found;
      }
    } else if (source != null) {
      PrintTemplate? found;
      try {
        found = await source.fetch(id);
      } on Object {
        // The stale cache remains the fallback when the remote source is down.
      }
      if (found != null) {
        final stored = StoredPrintTemplate(template: found);
        await _cacheRemote([stored]);
        return stored;
      }
    }
    for (final item in await cache.readStoredAll()) {
      if (item.template.id == id && item.remote?.isActive != false) {
        return item;
      }
    }
    return null;
  }

  @override
  Future<List<PrintTemplate>> getAll() async {
    final result = await getAllStored();
    return List.unmodifiable([
      for (final item in result.templates) item.template,
    ]);
  }

  @override
  Future<PrintTemplateCollection> getAllStored({
    bool includeInactive = false,
  }) async {
    final result = <String, StoredPrintTemplate>{};
    final remoteIds = <String>{};
    var remoteFailed = false;
    final source = remote;
    if (source is ManagedPrintTemplateRemoteSource) {
      List<StoredPrintTemplate> fetched = const [];
      try {
        fetched = await source.fetchAllStored();
      } on Object {
        remoteFailed = true;
      }
      for (final item in fetched) {
        remoteIds.add(item.template.id);
        if (_builtIn(item.template.id) == null &&
            (includeInactive || item.remote?.isActive != false)) {
          result[item.template.id] = item;
        }
      }
      if (!remoteFailed) await _cacheRemote(fetched);
    } else if (source != null) {
      List<PrintTemplate> fetched = const [];
      try {
        fetched = await source.fetchAll();
      } on Object {
        remoteFailed = true;
      }
      for (final template in fetched) {
        remoteIds.add(template.id);
        if (_builtIn(template.id) == null) {
          result[template.id] = StoredPrintTemplate(template: template);
        }
      }
      if (!remoteFailed) {
        await _cacheRemote([
          for (final template in fetched)
            StoredPrintTemplate(template: template),
        ]);
      }
    }
    for (final item in await cache.readStoredAll()) {
      if (_builtIn(item.template.id) == null &&
          !remoteIds.contains(item.template.id) &&
          (includeInactive || item.remote?.isActive != false)) {
        result.putIfAbsent(item.template.id, () => item);
      }
    }
    for (final template in builtIns) {
      result[template.id] = StoredPrintTemplate(
        template: template,
        isBuiltIn: true,
      );
    }
    return PrintTemplateCollection(
      templates: List.unmodifiable(result.values),
      isStale: remoteFailed,
      remoteFailed: remoteFailed,
    );
  }

  @override
  Future<PrintTemplateSaveResult> save({
    required PrintTemplate template,
    int? dbId,
    DateTime? expectedUpdatedAt,
    required bool isDefault,
    required bool isActive,
  }) async {
    if (_builtIn(template.id) != null ||
        (dbId == null && expectedUpdatedAt != null) ||
        (dbId != null && expectedUpdatedAt == null)) {
      return const PrintTemplateInvalid(
        ValidationFailure(messageKey: ErrorKeys.validation),
      );
    }
    final source = remote;
    if (source is! ManagedPrintTemplateRemoteSource) {
      return const PrintTemplateSaveFailed(
        UnexpectedFailure(messageKey: ErrorKeys.unexpected),
      );
    }
    final result = await source.save(
      template: template,
      dbId: dbId,
      expectedUpdatedAt: expectedUpdatedAt,
      isDefault: isDefault,
      isActive: isActive,
    );
    if (result case PrintTemplateSaved(:final value)) {
      await _cacheRemote([value]);
    }
    return result;
  }

  @override
  Future<PrintTemplateSaveResult> saveBuiltInCopy({
    required String builtInId,
    required String newId,
  }) async {
    final builtIn = _builtIn(builtInId);
    if (builtIn == null || newId.trim().isEmpty || _builtIn(newId) != null) {
      return const PrintTemplateSaveFailed(
        ValidationFailure(messageKey: ErrorKeys.validation),
      );
    }
    final json = Map<String, Object?>.from(
      jsonDecode(PrintTemplateCodec.encode(builtIn)) as Map,
    )..['id'] = newId;
    final decoded = PrintTemplateCodec.decode(jsonEncode(json));
    if (decoded is! PrintTemplateDecoded) {
      return const PrintTemplateSaveFailed(
        ValidationFailure(messageKey: ErrorKeys.validation),
      );
    }
    return save(
      template: decoded.template,
      dbId: null,
      isDefault: false,
      isActive: true,
    );
  }

  PrintTemplate? _builtIn(String id) {
    for (final template in builtIns) {
      if (template.id == id) return template;
    }
    return null;
  }

  Future<void> _cacheRemote(Iterable<StoredPrintTemplate> incoming) async {
    final current = await cache.readStoredAll();
    final updated = <String, StoredPrintTemplate>{
      for (final item in current) item.template.id: item,
    };
    for (final item in incoming) {
      if (_builtIn(item.template.id) == null) {
        updated[item.template.id] = item;
      }
    }
    await cache.writeStoredAll(updated.values);
  }
}
