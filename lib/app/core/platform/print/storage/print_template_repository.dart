import 'package:accounting_software/app/core/error/failures/failure.dart';

import '../template/print_template.dart';

final class PrintTemplateRemoteMeta {
  const PrintTemplateRemoteMeta({
    required this.dbId,
    required this.updatedAt,
    required this.isDefault,
    required this.isActive,
  });

  final int dbId;
  final DateTime updatedAt;
  final bool isDefault;
  final bool isActive;
}

final class StoredPrintTemplate {
  const StoredPrintTemplate({
    required this.template,
    this.isBuiltIn = false,
    this.remote,
  });

  final PrintTemplate template;
  final bool isBuiltIn;
  final PrintTemplateRemoteMeta? remote;
}

sealed class PrintTemplateSaveResult {
  const PrintTemplateSaveResult();
}

final class PrintTemplateSaved extends PrintTemplateSaveResult {
  const PrintTemplateSaved(this.value);
  final StoredPrintTemplate value;
}

final class PrintTemplateConflict extends PrintTemplateSaveResult {
  const PrintTemplateConflict();
}

final class PrintTemplateInvalid extends PrintTemplateSaveResult {
  const PrintTemplateInvalid(this.failure);
  final Failure failure;
}

final class PrintTemplateForbidden extends PrintTemplateSaveResult {
  const PrintTemplateForbidden(this.failure);
  final Failure failure;
}

final class PrintTemplateSaveFailed extends PrintTemplateSaveResult {
  const PrintTemplateSaveFailed(this.failure);
  final Failure failure;
}

final class PrintTemplateCollection {
  const PrintTemplateCollection({
    required this.templates,
    required this.isStale,
    required this.remoteFailed,
  });

  final List<StoredPrintTemplate> templates;

  StoredPrintTemplate? defaultFor(PrintTemplateKind kind) {
    StoredPrintTemplate? builtIn;
    for (final item in templates) {
      if (item.template.kind != kind) continue;
      if (item.remote?.isActive == true && item.remote?.isDefault == true) {
        return item;
      }
      if (item.isBuiltIn) builtIn ??= item;
    }
    return builtIn;
  }

  final bool isStale;
  final bool remoteFailed;
}

/// P1 compatibility contract. Managed sources also implement
/// [ManagedPrintTemplateRemoteSource] to expose row metadata and writes.
abstract interface class PrintTemplateRemoteSource {
  Future<PrintTemplate?> fetch(String id);
  Future<List<PrintTemplate>> fetchAll();

  Future<PrintTemplateSaveResult> save({
    required PrintTemplate template,
    required int? dbId,
    required DateTime? expectedUpdatedAt,
    required bool isDefault,
    required bool isActive,
  });
}

abstract interface class ManagedPrintTemplateRemoteSource
    implements PrintTemplateRemoteSource {
  Future<StoredPrintTemplate?> fetchStored(String id);
  Future<List<StoredPrintTemplate>> fetchAllStored();
}

abstract interface class PrintTemplateRepository {
  Future<PrintTemplate?> getById(String id);
  Future<List<PrintTemplate>> getAll();

  Future<StoredPrintTemplate?> getStoredById(String id);
  Future<PrintTemplateCollection> getAllStored({bool includeInactive = false});

  Future<PrintTemplateSaveResult> save({
    required PrintTemplate template,
    int? dbId,
    DateTime? expectedUpdatedAt,
    required bool isDefault,
    required bool isActive,
  });

  Future<PrintTemplateSaveResult> saveBuiltInCopy({
    required String builtInId,
    required String newId,
  });
}
