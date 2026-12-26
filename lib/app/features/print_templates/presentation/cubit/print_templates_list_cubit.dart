import 'dart:math' as math;

import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/foundation/types/bulk_result.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/keys/print_template_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';

import '../../domain/print_template_query.dart';

typedef PrintTemplatePage = PaginatedResult<StoredPrintTemplate>;

class PrintTemplatesListCubit
    extends
        PagedListCubit<
          StoredPrintTemplate,
          PrintTemplateQuery,
          PagedMutationKind
        > {
  PrintTemplatesListCubit({
    required PrintTemplateRepository repository,
    required AccessCubit access,
    required FlashMessages messages,
    Future<int?> Function(
      PrintTemplateQuery,
      bool,
      Iterable<PrintTemplateKind>,
    )?
    countCustom,
  }) : _repository = repository,
       _access = access,
       _countCustom = countCustom,
       super(initialQuery: const PrintTemplateQuery(), flashMessages: messages);

  final PrintTemplateRepository _repository;
  final AccessCubit _access;
  final Future<int?> Function(
    PrintTemplateQuery,
    bool,
    Iterable<PrintTemplateKind>,
  )?
  _countCustom;

  Future<List<int?>> customCounts(PrintTemplateQuery query) async {
    final count = _countCustom;
    final snapshot = _access.state.snapshot;
    if (count == null ||
        snapshot == null ||
        !_access.can(Permissions.printTemplates.manage) ||
        query.source == PrintTemplateSource.builtIn)
      return [null, null];
    final term = query.search.trim().toLowerCase();
    final kinds = PrintTemplateKind.values.where(
      (kind) =>
          term.isNotEmpty &&
          (kind.name.toLowerCase().contains(term) ||
              _kindKey(kind).ar.toLowerCase().contains(term) ||
              _kindKey(kind).en.toLowerCase().contains(term)),
    );
    final result = await Future.wait([
      count(query, true, kinds),
      count(query, false, kinds),
    ]);
    return !isClosed && _access.state.snapshot == snapshot
        ? result
        : [null, null];
  }

  PrintTemplateCollection? _collection;

  bool get canManage =>
      _access.can(Permissions.printTemplates.manage) &&
      _collection?.remoteFailed != true;

  bool get isStale => _collection?.remoteFailed ?? false;

  /// Existing asset keys referenced by the successfully loaded template set.
  /// This intentionally does not enumerate Storage or permit arbitrary paths.
  Set<String> get existingAssetKeys => Set.unmodifiable({
    for (final stored
        in _collection?.templates ?? const <StoredPrintTemplate>[])
      ...stored.template.assetPaths.where(
        PrintImageAssetLoader.isSafeAssetPath,
      ),
  });

  @override
  AppKey get deletedMessageKey => CommonKeys.unknownError;

  @override
  PagedMutationKind buildMutationEffect(PagedMutationKind kind) => kind;

  @override
  Future<Either<Failure, PrintTemplatePage>> fetch(
    PrintTemplateQuery query,
  ) async {
    if (!_access.can(Permissions.printTemplates.manage)) {
      return const Left(PermissionFailure());
    }
    try {
      final collection = _collection ??= await _repository.getAllStored(
        includeInactive: true,
      );
      final needle = query.search.trim().toLowerCase();
      final rows = collection.templates.where((stored) {
        final active = stored.remote?.isActive ?? true;
        if (query.kind != null && stored.template.kind != query.kind ||
            query.status == PrintTemplateStatus.active && !active ||
            query.status == PrintTemplateStatus.archived && active ||
            query.source == PrintTemplateSource.builtIn && !stored.isBuiltIn ||
            query.source == PrintTemplateSource.custom && stored.isBuiltIn) {
          return false;
        }
        if (needle.isEmpty) return true;
        final nameKey = BuiltInPrintTemplates.nameKey(stored.template);
        final kindLabel = _kindKey(stored.template.kind);
        return (nameKey?.ar.toLowerCase().contains(needle) ?? false) ||
            (nameKey?.en.toLowerCase().contains(needle) ?? false) ||
            stored.template.name.toLowerCase().contains(needle) ||
            stored.template.kind.name.toLowerCase().contains(needle) ||
            kindLabel.ar.toLowerCase().contains(needle) ||
            kindLabel.en.toLowerCase().contains(needle);
      }).toList();
      rows.sort((left, right) {
        final comparison = switch (query.sortBy) {
          PrintTemplateSort.name => left.template.name.toLowerCase().compareTo(
            right.template.name.toLowerCase(),
          ),
          PrintTemplateSort.kind => left.template.kind.name.compareTo(
            right.template.kind.name,
          ),
        };
        final stable = comparison == 0
            ? left.template.id.compareTo(right.template.id)
            : comparison;
        return query.ascending ? stable : -stable;
      });
      final total = rows.length;
      final totalPages = total == 0
          ? 1
          : (total + query.pageSize - 1) ~/ query.pageSize;
      final start = (query.page - 1) * query.pageSize;
      final end = math.min(start + query.pageSize, total).toInt();
      final pageItems = start >= total
          ? const <StoredPrintTemplate>[]
          : rows.sublist(start, end);
      return Right(
        PrintTemplatePage(
          items: List.unmodifiable(pageItems),
          totalCount: total,
          currentPage: query.page,
          totalPages: totalPages,
        ),
      );
    } on Object {
      return const Left(
        UnexpectedFailure(messageKey: PrintTemplateKeys.loadFailed),
      );
    }
  }

  Future<Either<Failure, StoredPrintTemplate?>> loadForEditor({
    String? templateId,
  }) async {
    if (!_access.can(Permissions.printTemplates.manage)) {
      return const Left(PermissionFailure());
    }
    try {
      final collection = await _repository.getAllStored(includeInactive: true);
      _collection = collection;
      if (collection.remoteFailed) {
        return const Left(
          NetworkFailure(messageKey: PrintTemplateKeys.remoteUnavailable),
        );
      }
      if (templateId == null || templateId == 'new') {
        return const Right(null);
      }
      for (final item in collection.templates) {
        if (item.template.id == templateId) return Right(item);
      }
      return const Left(
        UnexpectedFailure(messageKey: PrintTemplateKeys.loadFailed),
      );
    } on Object {
      _collection = null;
      return const Left(
        UnexpectedFailure(messageKey: PrintTemplateKeys.loadFailed),
      );
    }
  }

  Future<void> setQuery(PrintTemplateQuery query) => applyQueryAndLoad(query);

  Future<void> refreshAfterMutation(PagedMutationKind kind) async {
    _collection = null;
    applyQuery(state.query.withPage(1));
    await reloadAfterMutation(kind);
  }

  @override
  Future<void> refresh() {
    _collection = null;
    return super.refresh();
  }

  Future<Set<String>?> existingTemplateNames() async {
    if (!_access.can(Permissions.printTemplates.manage)) return null;
    try {
      final collection = _collection ??= await _repository.getAllStored(
        includeInactive: true,
      );
      if (collection.remoteFailed) return null;
      return Set.unmodifiable(
        collection.templates.map((item) => item.template.name),
      );
    } on Object {
      return null;
    }
  }

  Future<Either<Failure, StoredPrintTemplate>> saveTemplate({
    required PrintTemplate template,
    StoredPrintTemplate? original,
    bool duplicate = false,
  }) async {
    if (!_access.can(Permissions.printTemplates.manage)) {
      return const Left(PermissionFailure());
    }
    if (!canManage) {
      return const Left(
        NetworkFailure(messageKey: PrintTemplateKeys.remoteUnavailable),
      );
    }
    final isNew = original == null || duplicate;
    if (original != null &&
        !duplicate &&
        (original.isBuiltIn || original.remote == null)) {
      return const Left(PermissionFailure());
    }
    final remote = original?.remote;
    final payload = template.copyWith(
      id: isNew ? _newTemplateId() : template.id,
    );
    try {
      final result = await _repository.save(
        template: payload,
        dbId: isNew ? null : remote?.dbId,
        expectedUpdatedAt: isNew ? null : remote?.updatedAt,
        isDefault: isNew ? false : remote?.isDefault ?? false,
        isActive: isNew ? true : remote?.isActive ?? true,
      );
      return _mapSaveResult(result);
    } on Object {
      return const Left(
        UnexpectedFailure(messageKey: PrintTemplateKeys.saveFailed),
      );
    }
  }

  Future<Either<Failure, Unit>> setActive(
    StoredPrintTemplate stored,
    bool active,
  ) async {
    if (!canManage || stored.isBuiltIn || stored.remote == null) {
      return const Left(PermissionFailure());
    }
    return _runStatusMutation(stored, active: active);
  }

  Future<Either<Failure, Unit>> setDefault(StoredPrintTemplate stored) async {
    if (!canManage || stored.isBuiltIn || stored.remote?.isActive != true) {
      return const Left(PermissionFailure());
    }
    return _runStatusMutation(stored, active: true, isDefault: true);
  }

  Future<Either<Failure, Unit>> _runStatusMutation(
    StoredPrintTemplate stored, {
    required bool active,
    bool? isDefault,
  }) {
    applyQuery(state.query.withPage(1));
    return runMutation(
      () => _saveStatus(stored, active: active, isDefault: isDefault),
      kind: PagedMutationKind.statusChanged,
      successMessage: PrintTemplateKeys.saved,
      flashFailure: true,
      rowId: stored.template.id,
    );
  }

  Future<BulkResult<StoredPrintTemplate>> setActiveBulk(
    List<StoredPrintTemplate> selected,
    bool active,
  ) => runBulk(
    items: selected,
    action: (stored) {
      if (stored.isBuiltIn) {
        return Future.value(
          const Left(
            PermissionFailure(messageKey: PrintTemplateKeys.builtInExcluded),
          ),
        );
      }
      if (!canManage || stored.remote == null) {
        return Future.value(const Left(PermissionFailure()));
      }
      return _saveStatus(stored, active: active);
    },
    kind: PagedMutationKind.statusChanged,
    successMessage: PrintTemplateKeys.saved,
  );

  Future<Either<Failure, Unit>> _saveStatus(
    StoredPrintTemplate stored, {
    required bool active,
    bool? isDefault,
  }) async {
    try {
      final result = await _repository.save(
        template: stored.template,
        dbId: stored.remote!.dbId,
        expectedUpdatedAt: stored.remote!.updatedAt,
        isDefault: isDefault ?? (active && stored.remote!.isDefault),
        isActive: active,
      );
      final mapped = _mapSaveResult(result);
      return mapped.fold<Either<Failure, Unit>>((failure) => Left(failure), (
        _,
      ) {
        _collection = null;
        return const Right(unit);
      });
    } on Object {
      return const Left(
        UnexpectedFailure(messageKey: PrintTemplateKeys.saveFailed),
      );
    }
  }

  Either<Failure, StoredPrintTemplate> _mapSaveResult(
    PrintTemplateSaveResult result,
  ) => switch (result) {
    PrintTemplateSaved(:final value) => Right(value),
    PrintTemplateConflict() => const Left(
      ValidationFailure(messageKey: PrintTemplateKeys.conflict),
    ),
    PrintTemplateInvalid(:final failure) => Left(failure),
    PrintTemplateForbidden(:final failure) => Left(failure),
    PrintTemplateSaveFailed(:final failure) => Left(failure),
  };

  String _newTemplateId() =>
      'draft_${DateTime.now().microsecondsSinceEpoch.toRadixString(16)}';

  @override
  Future<Either<Failure, Unit>> deleteItem(StoredPrintTemplate item) async =>
      const Left(PermissionFailure());
}

AppKey _kindKey(PrintTemplateKind kind) => switch (kind) {
  PrintTemplateKind.label => PrintTemplateKeys.label,
  PrintTemplateKind.priceTag => PrintTemplateKeys.priceTag,
  PrintTemplateKind.sheet => PrintTemplateKeys.sheet,
};
