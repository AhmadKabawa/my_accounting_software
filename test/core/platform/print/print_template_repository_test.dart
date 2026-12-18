import 'dart:convert';
import 'package:get_it/get_it.dart';
import 'package:accounting_software/app/core/platform/print/print_di.dart';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/storage/storage_key.dart';
import 'package:accounting_software/app/core/storage/storage_service.dart';
import 'package:flutter_test/flutter_test.dart';

final class _Storage implements StorageService {
  final Map<String, Object?> values = {};

  @override
  Future<void> write<T>(StorageKey key, T value) async {
    values[key.toStringKey()] = value;
  }

  @override
  Future<T?> read<T>(StorageKey key) async => values[key.toStringKey()] as T?;

  @override
  Future<void> delete(StorageKey key) async {
    values.remove(key.toStringKey());
  }

  @override
  Future<void> clearAll() async {
    values.clear();
  }

  @override
  Future<bool> containsKey(StorageKey key) async =>
      values.containsKey(key.toStringKey());
}

final class _Remote implements PrintTemplateRemoteSource {
  _Remote({this.template, this.fail = false});

  final PrintTemplate? template;
  final bool fail;

  @override
  Future<PrintTemplate?> fetch(String id) async {
    if (fail) throw StateError('offline');
    return template?.id == id ? template : null;
  }

  @override
  Future<List<PrintTemplate>> fetchAll() async {
    if (fail) throw StateError('offline');
    final value = template;
    return value == null ? const [] : [value];
  }

  @override
  Future<PrintTemplateSaveResult> save({
    required PrintTemplate template,
    required int? dbId,
    required DateTime? expectedUpdatedAt,
    required bool isDefault,
    required bool isActive,
  }) async => const PrintTemplateSaveFailed(UnexpectedFailure());
}

PrintTemplate _template(String id, String name) => PrintTemplate(
  id: id,
  name: name,
  kind: PrintTemplateKind.label,
  printerRole: PrinterRole.label,
  widthMm: 50,
  heightMm: 30,
  schemaVersion: 1,
  elements: const [PrintStaticTextElement('sample')],
);

final class _ManagedRemote implements ManagedPrintTemplateRemoteSource {
  _ManagedRemote({
    this.templates = const [],
    this.fail = false,
    this.nextSaveResult,
  });

  final List<StoredPrintTemplate> templates;
  final bool fail;
  final PrintTemplateSaveResult? nextSaveResult;
  int? savedDbId;
  DateTime? savedExpectedUpdatedAt;

  @override
  Future<PrintTemplate?> fetch(String id) async =>
      (await fetchStored(id))?.template;

  @override
  Future<List<PrintTemplate>> fetchAll() async => [
    for (final item in await fetchAllStored()) item.template,
  ];

  @override
  Future<StoredPrintTemplate?> fetchStored(String id) async {
    if (fail) throw StateError('offline');
    for (final item in templates) {
      if (item.template.id == id) return item;
    }
    return null;
  }

  @override
  Future<List<StoredPrintTemplate>> fetchAllStored() async {
    if (fail) throw StateError('offline');
    return templates;
  }

  @override
  Future<PrintTemplateSaveResult> save({
    required PrintTemplate template,
    required int? dbId,
    required DateTime? expectedUpdatedAt,
    required bool isDefault,
    required bool isActive,
  }) async {
    savedDbId = dbId;
    savedExpectedUpdatedAt = expectedUpdatedAt;
    return nextSaveResult ??
        PrintTemplateSaved(
          StoredPrintTemplate(
            template: template,
            remote: PrintTemplateRemoteMeta(
              dbId: 55,
              updatedAt: DateTime.utc(2026, 12, 17, 12, 0, 0, 123, 456),
              isDefault: isDefault,
              isActive: isActive,
            ),
          ),
        );
  }
}

void main() {
  for (final enabled in [false, true]) {
    test(
      "lazy repository resolves optional remote (enabled=$enabled)",
      () async {
        final locator = GetIt.asNewInstance();
        addTearDown(() => locator.reset());
        locator.registerSingleton(LocalPrintTemplateCache(_Storage()));
        registerPrintCore(locator);
        final source = _Remote();
        if (enabled)
          locator.registerSingleton<PrintTemplateRemoteSource>(source);
        final repository =
            locator<PrintTemplateRepository>()
                as CompositePrintTemplateRepository;
        expect(repository.remote, same(enabled ? source : null));
      },
    );
  }
  test(
    'cache round-trips remote metadata with microsecond timestamp',
    () async {
      final cache = LocalPrintTemplateCache(_Storage());
      final updatedAt = DateTime.utc(2026, 12, 17, 12, 0, 0, 123, 456);
      await cache.writeStoredAll([
        StoredPrintTemplate(
          template: _template('meta', 'Meta'),
          remote: PrintTemplateRemoteMeta(
            dbId: 7,
            updatedAt: updatedAt,
            isDefault: true,
            isActive: true,
          ),
        ),
      ]);
      final stored = (await cache.readStoredAll()).single;
      expect(stored.remote?.dbId, 7);
      expect(stored.remote?.updatedAt, updatedAt);
      expect(stored.remote?.isDefault, isTrue);
      expect(stored.remote?.isActive, isTrue);
    },
  );

  test('P1 string cache entries still decode without remote metadata', () async {
    final storage = _Storage()
      ..values['print.template_cache.v1'] =
          '[${jsonEncode(PrintTemplateCodec.encode(_template('legacy', 'Legacy')))}]';
    final stored = await LocalPrintTemplateCache(storage).readStoredAll();
    expect(stored.single.template.id, 'legacy');
    expect(stored.single.remote, isNull);
  });

  test(
    'inactive remote templates are hidden unless includeInactive is true',
    () async {
      final active = StoredPrintTemplate(
        template: _template('active', 'Active'),
        remote: PrintTemplateRemoteMeta(
          dbId: 1,
          updatedAt: DateTime.utc(2026),
          isDefault: false,
          isActive: true,
        ),
      );
      final inactive = StoredPrintTemplate(
        template: _template('inactive', 'Inactive'),
        remote: PrintTemplateRemoteMeta(
          dbId: 2,
          updatedAt: DateTime.utc(2026),
          isDefault: false,
          isActive: false,
        ),
      );
      final repository = CompositePrintTemplateRepository(
        cache: LocalPrintTemplateCache(_Storage()),
        remote: _ManagedRemote(templates: [active, inactive]),
      );
      final visible = await repository.getAllStored();
      final all = await repository.getAllStored(includeInactive: true);
      expect(
        visible.templates.map((item) => item.template.id),
        contains('active'),
      );
      expect(
        visible.templates.map((item) => item.template.id),
        isNot(contains('inactive')),
      );
      expect(
        all.templates.map((item) => item.template.id),
        contains('inactive'),
      );
    },
  );

  test(
    'remote failure reports stale cache and keeps cached templates',
    () async {
      final cache = LocalPrintTemplateCache(_Storage());
      await cache.writeStoredAll([
        StoredPrintTemplate(
          template: _template('cached', 'Cached'),
          remote: PrintTemplateRemoteMeta(
            dbId: 8,
            updatedAt: DateTime.utc(2026),
            isDefault: false,
            isActive: true,
          ),
        ),
      ]);
      final repository = CompositePrintTemplateRepository(
        cache: cache,
        remote: _ManagedRemote(fail: true),
      );
      final result = await repository.getAllStored();
      expect(
        result.defaultFor(PrintTemplateKind.sheet)?.template.id,
        'builtin.sheet.a4.twoColumns',
      );
      expect(result.isStale, isTrue);
      expect(result.remoteFailed, isTrue);
      expect(
        result.templates.map((item) => item.template.id),
        contains('cached'),
      );
    },
  );

  test('successful save updates cache with the returned metadata', () async {
    final cache = LocalPrintTemplateCache(_Storage());
    final remote = _ManagedRemote();
    final repository = CompositePrintTemplateRepository(
      cache: cache,
      remote: remote,
    );
    final result = await repository.save(
      template: _template('saved', 'Saved'),
      dbId: 9,
      expectedUpdatedAt: DateTime.utc(2026, 12, 17, 12, 0, 0, 123, 456),
      isDefault: true,
      isActive: true,
    );
    expect(result, isA<PrintTemplateSaved>());
    final cached = (await cache.readStoredAll()).single;
    expect(cached.remote?.dbId, 55);
    expect(cached.remote?.isDefault, isTrue);
    expect(remote.savedDbId, 9);
    expect(remote.savedExpectedUpdatedAt?.microsecond, 456);
  });

  test(
    'built-in templates cannot be overwritten but can be saved as new',
    () async {
      final builtIn = BuiltInPrintTemplates.all.first;
      final remote = _ManagedRemote();
      final repository = CompositePrintTemplateRepository(
        cache: LocalPrintTemplateCache(_Storage()),
        remote: remote,
      );
      final blocked = await repository.save(
        template: builtIn,
        isDefault: false,
        isActive: true,
      );
      expect(blocked, isA<PrintTemplateInvalid>());
      final copied = await repository.saveBuiltInCopy(
        builtInId: builtIn.id,
        newId: 'custom-copy',
      );
      expect(copied, isA<PrintTemplateSaved>());
      expect(remote.savedDbId, isNull);
    },
  );

  test('updates require the exact loaded version timestamp', () async {
    final repository = CompositePrintTemplateRepository(
      cache: LocalPrintTemplateCache(_Storage()),
      remote: _ManagedRemote(),
    );
    final result = await repository.save(
      template: _template('missing-version', 'Missing version'),
      dbId: 7,
      isDefault: false,
      isActive: true,
    );
    expect(result, isA<PrintTemplateInvalid>());
  });

  test('save conflict and validation results remain typed', () async {
    final conflictRepository = CompositePrintTemplateRepository(
      cache: LocalPrintTemplateCache(_Storage()),
      remote: _ManagedRemote(nextSaveResult: const PrintTemplateConflict()),
    );
    final conflict = await conflictRepository.save(
      template: _template('conflict', 'Conflict'),
      isDefault: false,
      isActive: true,
    );
    expect(conflict, isA<PrintTemplateConflict>());
    final invalidRepository = CompositePrintTemplateRepository(
      cache: LocalPrintTemplateCache(_Storage()),
      remote: _ManagedRemote(
        nextSaveResult: PrintTemplateInvalid(ValidationFailure()),
      ),
    );
    final invalid = await invalidRepository.save(
      template: _template('invalid', 'Invalid'),
      isDefault: false,
      isActive: true,
    );
    expect(invalid, isA<PrintTemplateInvalid>());
  });

  test('remote template has precedence over cached template', () async {
    final cache = LocalPrintTemplateCache(_Storage());
    await cache.writeAll([_template('custom', 'cached')]);
    final repository = CompositePrintTemplateRepository(
      cache: cache,
      remote: _Remote(template: _template('custom', 'remote')),
    );
    expect((await repository.getById('custom'))?.name, 'remote');
  });

  test('remote failure falls back to local cache', () async {
    final cache = LocalPrintTemplateCache(_Storage());
    await cache.writeAll([_template('custom', 'cached')]);
    final repository = CompositePrintTemplateRepository(
      cache: cache,
      remote: _Remote(fail: true),
    );
    expect((await repository.getById('custom'))?.name, 'cached');
  });

  test('successful remote refresh removes deleted cached templates', () async {
    final cache = LocalPrintTemplateCache(_Storage());
    await cache.writeAll([_template('deleted', 'Deleted')]);
    final repository = CompositePrintTemplateRepository(
      cache: cache,
      remote: _ManagedRemote(),
    );

    final result = await repository.getAllStored();

    expect(
      result.templates.map((item) => item.template.id),
      isNot(contains('deleted')),
    );
    expect(
      (await cache.readStoredAll()).map((item) => item.template.id),
      isNot(contains('deleted')),
    );
  });

  test(
    'successful remote not-found does not resurrect a cached template',
    () async {
      final cache = LocalPrintTemplateCache(_Storage());
      await cache.writeAll([_template('deleted', 'Deleted')]);
      final repository = CompositePrintTemplateRepository(
        cache: cache,
        remote: _ManagedRemote(),
      );

      expect(await repository.getById('deleted'), isNull);
    },
  );

  test('corrupt cache is ignored and built-ins remain available', () async {
    final storage = _Storage()..values['print.template_cache.v1'] = '{bad';
    final repository = CompositePrintTemplateRepository(
      cache: LocalPrintTemplateCache(storage),
    );
    expect(await repository.getById('builtin.label.50x30'), isNotNull);
    expect(await repository.getById('unknown'), isNull);
  });

  test('remote cannot replace a reserved built-in template id', () async {
    final builtIn = BuiltInPrintTemplates.all.first;
    final repository = CompositePrintTemplateRepository(
      cache: LocalPrintTemplateCache(_Storage()),
      remote: _Remote(template: _template(builtIn.id, 'remote replacement')),
    );
    expect((await repository.getById(builtIn.id))?.name, builtIn.name);
  });

  test('built-in A4 template is a 3 by 8 sheet', () {
    final template = BuiltInPrintTemplates.all.singleWhere(
      (item) => item.id == 'builtin.sheet.a4',
    );

    expect(template.kind, PrintTemplateKind.sheet);
    expect(template.widthMm, 210);
    expect(template.heightMm, 297);
    expect(
      template.sheet,
      const PrintSheetLayout(
        columns: 3,
        rows: 8,
        cellWidthMm: 70,
        cellHeightMm: 37,
      ),
    );
  });
}
