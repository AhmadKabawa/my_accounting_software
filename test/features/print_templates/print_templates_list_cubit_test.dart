import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/print_templates/domain/print_template_query.dart';
import 'package:accounting_software/app/features/print_templates/presentation/cubit/print_templates_list_cubit.dart';

class _MockAccessCubit extends Mock implements AccessCubit {}

class _FakePrintTemplateRepository implements PrintTemplateRepository {
  _FakePrintTemplateRepository(this.collection);
  PrintTemplateCollection collection;
  int reads = 0;
  PrintTemplate? lastTemplate;
  int? lastDbId;
  DateTime? lastExpectedUpdatedAt;
  bool? lastIsDefault;
  bool? lastIsActive;

  @override
  Future<PrintTemplateCollection> getAllStored({
    bool includeInactive = false,
  }) async {
    reads++;
    return collection;
  }

  @override
  Future<PrintTemplate?> getById(String id) async => null;
  @override
  Future<List<PrintTemplate>> getAll() async => const [];
  @override
  Future<StoredPrintTemplate?> getStoredById(String id) async => null;
  @override
  Future<PrintTemplateSaveResult> save({
    required PrintTemplate template,
    int? dbId,
    DateTime? expectedUpdatedAt,
    required bool isDefault,
    required bool isActive,
  }) async {
    lastTemplate = template;
    lastDbId = dbId;
    lastExpectedUpdatedAt = expectedUpdatedAt;
    lastIsDefault = isDefault;
    lastIsActive = isActive;
    return PrintTemplateSaved(
      StoredPrintTemplate(
        template: template,
        remote: PrintTemplateRemoteMeta(
          dbId: dbId ?? 1,
          updatedAt: DateTime.utc(2026, 1, 1),
          isDefault: isDefault,
          isActive: isActive,
        ),
      ),
    );
  }

  @override
  Future<PrintTemplateSaveResult> saveBuiltInCopy({
    required String builtInId,
    required String newId,
  }) async => throw UnimplementedError();
}

PrintTemplate _template(String id, String name) => PrintTemplate(
  id: id,
  name: name,
  kind: PrintTemplateKind.label,
  printerRole: PrinterRole.label,
  widthMm: 50,
  heightMm: 30,
  schemaVersion: 1,
  elements: const [],
);

void main() {
  group('PrintTemplateQuery', () {
    test('search and page changes reset or preserve the expected fields', () {
      const query = PrintTemplateQuery(
        page: 3,
        pageSize: 50,
        sortBy: PrintTemplateSort.kind,
        ascending: false,
      );
      final searched = query.withSearch('label');
      expect(searched.search, 'label');
      expect(searched.page, 1);
      expect(searched.pageSize, 50);
      expect(searched.sortBy, PrintTemplateSort.kind);
      expect(searched.ascending, isFalse);
      expect(searched.withPage(2).page, 2);
      expect(searched.cleared().search, isEmpty);
      expect(searched.cleared().sortBy, PrintTemplateSort.kind);
    });
  });

  group('PrintTemplatesListCubit', () {
    late _MockAccessCubit access;
    late _FakePrintTemplateRepository repository;

    setUp(() {
      access = _MockAccessCubit();
      repository = _FakePrintTemplateRepository(
        PrintTemplateCollection(
          templates: [
            StoredPrintTemplate(template: _template('b', 'Beta')),
            StoredPrintTemplate(template: _template('a', 'Alpha')),
          ],
          isStale: false,
          remoteFailed: false,
        ),
      );
    });

    test('loads and sorts the cached remote collection locally', () async {
      when(
        () => access.can(Permissions.printTemplates.manage),
      ).thenReturn(true);
      final cubit = PrintTemplatesListCubit(
        repository: repository,
        access: access,
        messages: FlashMessages(),
      );
      await cubit.load();
      expect(cubit.state.result!.items.map((e) => e.template.name), [
        'Alpha',
        'Beta',
      ]);
      expect(repository.reads, 1);
      await cubit.setQuery(
        cubit.state.query.copyWith(
          sortBy: PrintTemplateSort.name,
          ascending: false,
        ),
      );
      expect(cubit.state.result!.items.map((e) => e.template.name), [
        'Beta',
        'Alpha',
      ]);
      expect(repository.reads, 1);
      await cubit.close();
    });

    test('combines kind, status and source filters and clears them', () async {
      when(
        () => access.can(Permissions.printTemplates.manage),
      ).thenReturn(true);
      final builtIn = StoredPrintTemplate(
        template: BuiltInPrintTemplates.all.first,
        isBuiltIn: true,
      );
      final remote = StoredPrintTemplate(
        template: _template(
          'custom',
          'Archived price',
        ).copyWith(kind: PrintTemplateKind.priceTag),
        remote: PrintTemplateRemoteMeta(
          dbId: 7,
          updatedAt: DateTime.utc(2026),
          isDefault: false,
          isActive: false,
        ),
      );
      repository.collection = PrintTemplateCollection(
        templates: [builtIn, remote],
        isStale: false,
        remoteFailed: false,
      );
      final cubit = PrintTemplatesListCubit(
        repository: repository,
        access: access,
        messages: FlashMessages(),
      );
      addTearDown(cubit.close);
      await cubit.setQuery(
        const PrintTemplateQuery(
          kind: PrintTemplateKind.priceTag,
          status: PrintTemplateStatus.archived,
          source: PrintTemplateSource.custom,
        ),
      );
      expect(cubit.state.result!.items, [remote]);
      expect(cubit.state.query.hasActiveFilters, isTrue);
      await cubit.setQuery(cubit.state.query.cleared());
      expect(cubit.state.result!.items.toSet(), {builtIn, remote});
      expect(cubit.state.query.hasActiveFilters, isFalse);
    });

    test('sets the default and excludes built-ins from bulk archive', () async {
      when(
        () => access.can(Permissions.printTemplates.manage),
      ).thenReturn(true);
      final builtIn = StoredPrintTemplate(
        template: BuiltInPrintTemplates.all.first,
        isBuiltIn: true,
      );
      final updated = DateTime.utc(2026);
      final custom = StoredPrintTemplate(
        template: _template('custom', 'Custom'),
        remote: PrintTemplateRemoteMeta(
          dbId: 7,
          updatedAt: updated,
          isDefault: false,
          isActive: true,
        ),
      );
      final cubit = PrintTemplatesListCubit(
        repository: repository,
        access: access,
        messages: FlashMessages(),
      );
      addTearDown(cubit.close);
      await cubit.load();
      expect((await cubit.setDefault(custom)).isRight(), isTrue);
      expect(repository.lastDbId, 7);
      expect(repository.lastExpectedUpdatedAt, updated);
      expect(repository.lastIsDefault, isTrue);
      final result = await cubit.setActiveBulk([builtIn, custom], false);
      expect(result.successCount, 1);
      expect(result.failures.single.item, builtIn);
      expect(repository.lastIsActive, isFalse);
    });

    test('search and page slicing reuse the fetched collection', () async {
      when(
        () => access.can(Permissions.printTemplates.manage),
      ).thenReturn(true);
      final cubit = PrintTemplatesListCubit(
        repository: repository,
        access: access,
        messages: FlashMessages(),
      );
      await cubit.load();
      await cubit.setQuery(cubit.state.query.copyWith(pageSize: 1, page: 2));
      expect(cubit.state.result!.items.single.template.name, 'Beta');
      await cubit.setQuery(cubit.state.query.withSearch('beta'));
      expect(cubit.state.result!.items.single.template.name, 'Beta');
      expect(repository.reads, 1);
      await cubit.close();
    });

    test(
      'creates a new template with a draft id and database schema v1',
      () async {
        when(
          () => access.can(Permissions.printTemplates.manage),
        ).thenReturn(true);
        final cubit = PrintTemplatesListCubit(
          repository: repository,
          access: access,
          messages: FlashMessages(),
        );
        final result = await cubit.saveTemplate(
          template: _template('draft', 'New label'),
        );
        expect(result.isRight(), isTrue);
        expect(repository.lastTemplate!.id, startsWith('draft_'));
        expect(repository.lastTemplate!.schemaVersion, 1);
        expect(repository.lastDbId, isNull);
        expect(repository.lastIsDefault, isFalse);
        expect(repository.lastIsActive, isTrue);
        await cubit.close();
      },
    );

    test('duplicates a built-in template as a new active custom row', () async {
      when(
        () => access.can(Permissions.printTemplates.manage),
      ).thenReturn(true);
      final cubit = PrintTemplatesListCubit(
        repository: repository,
        access: access,
        messages: FlashMessages(),
      );
      await cubit.load();
      final builtIn = StoredPrintTemplate(
        template: _template('builtin.label', 'Built-in'),
        isBuiltIn: true,
      );
      final result = await cubit.saveTemplate(
        template: builtIn.template.copyWith(name: 'My copy'),
        original: builtIn,
        duplicate: true,
      );
      expect(result.isRight(), isTrue);
      expect(repository.lastTemplate!.id, isNot('builtin.label'));
      expect(repository.lastDbId, isNull);
      expect(repository.lastIsDefault, isFalse);
      expect(repository.lastIsActive, isTrue);
      await cubit.close();
    });

    test(
      'renames a custom template with its optimistic concurrency token',
      () async {
        when(
          () => access.can(Permissions.printTemplates.manage),
        ).thenReturn(true);
        final cubit = PrintTemplatesListCubit(
          repository: repository,
          access: access,
          messages: FlashMessages(),
        );
        await cubit.load();
        final updatedAt = DateTime.utc(2026, 1, 2);
        final original = StoredPrintTemplate(
          template: _template('server-id', 'Old name'),
          remote: PrintTemplateRemoteMeta(
            dbId: 42,
            updatedAt: updatedAt,
            isDefault: true,
            isActive: true,
          ),
        );
        final result = await cubit.saveTemplate(
          template: original.template.copyWith(name: 'Renamed'),
          original: original,
        );
        expect(result.isRight(), isTrue);
        expect(repository.lastTemplate!.id, 'server-id');
        expect(repository.lastTemplate!.name, 'Renamed');
        expect(repository.lastDbId, 42);
        expect(repository.lastExpectedUpdatedAt, updatedAt);
        expect(repository.lastIsDefault, isTrue);
        expect(repository.lastIsActive, isTrue);
        await cubit.close();
      },
    );

    test(
      'archives via the managed save operation without hard delete',
      () async {
        when(
          () => access.can(Permissions.printTemplates.manage),
        ).thenReturn(true);
        final updatedAt = DateTime.utc(2026, 1, 2);
        final active = StoredPrintTemplate(
          template: _template('server-id', 'Active'),
          remote: PrintTemplateRemoteMeta(
            dbId: 42,
            updatedAt: updatedAt,
            isDefault: true,
            isActive: true,
          ),
        );
        repository.collection = PrintTemplateCollection(
          templates: [active],
          isStale: false,
          remoteFailed: false,
        );
        final cubit = PrintTemplatesListCubit(
          repository: repository,
          access: access,
          messages: FlashMessages(),
        );
        await cubit.load();
        final result = await cubit.setActive(active, false);
        expect(result.isRight(), isTrue);
        expect(repository.lastDbId, 42);
        expect(repository.lastExpectedUpdatedAt, updatedAt);
        expect(repository.lastIsActive, isFalse);
        expect(repository.lastIsDefault, isFalse);
        await cubit.close();
      },
    );
    test(
      'denies loading and saving until get_my_access grants permission',
      () async {
        when(
          () => access.can(Permissions.printTemplates.manage),
        ).thenReturn(false);
        final cubit = PrintTemplatesListCubit(
          repository: repository,
          access: access,
          messages: FlashMessages(),
        );
        await cubit.load();
        expect(cubit.state.failure, isA<PermissionFailure>());
        final result = await cubit.saveTemplate(
          template: _template('draft', 'Blocked'),
        );
        expect(result.isLeft(), isTrue);
        expect(await cubit.existingTemplateNames(), isNull);
        expect(repository.reads, 0);
        await cubit.close();
      },
    );

    test(
      'loads an editor draft only after a successful remote snapshot',
      () async {
        when(
          () => access.can(Permissions.printTemplates.manage),
        ).thenReturn(true);
        final cubit = PrintTemplatesListCubit(
          repository: repository,
          access: access,
          messages: FlashMessages(),
        );
        final created = await cubit.loadForEditor(templateId: 'new');
        expect(created.isRight(), isTrue);
        expect(created.getOrElse(() => null), isNull);
        final loaded = await cubit.loadForEditor(templateId: 'a');
        expect(loaded.isRight(), isTrue);
        expect(loaded.getOrElse(() => null)?.template.id, 'a');
        expect(cubit.canManage, isTrue);
        await cubit.close();
      },
    );

    test(
      'fails closed for editor load when only stale cached data exists',
      () async {
        when(
          () => access.can(Permissions.printTemplates.manage),
        ).thenReturn(true);
        repository.collection = PrintTemplateCollection(
          templates: [
            StoredPrintTemplate(template: _template('cached', 'Cached')),
          ],
          isStale: true,
          remoteFailed: true,
        );
        final cubit = PrintTemplatesListCubit(
          repository: repository,
          access: access,
          messages: FlashMessages(),
        );
        final result = await cubit.loadForEditor(templateId: 'cached');
        expect(result.isLeft(), isTrue);
        expect(cubit.canManage, isFalse);
        await cubit.close();
      },
    );

    test('keeps stale data read-only after remote fetch failure', () async {
      when(
        () => access.can(Permissions.printTemplates.manage),
      ).thenReturn(true);
      repository.collection = PrintTemplateCollection(
        templates: [StoredPrintTemplate(template: _template('a', 'Cached'))],
        isStale: true,
        remoteFailed: true,
      );
      final cubit = PrintTemplatesListCubit(
        repository: repository,
        access: access,
        messages: FlashMessages(),
      );
      await cubit.load();
      expect(cubit.isStale, isTrue);
      expect(cubit.canManage, isFalse);
      final result = await cubit.saveTemplate(
        template: _template('draft', 'Blocked'),
      );
      expect(result.isLeft(), isTrue);
      await cubit.close();
    });
  });
}
