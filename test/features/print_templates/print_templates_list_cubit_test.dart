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
  }) async => PrintTemplateSaved(
    StoredPrintTemplate(
      template: template,
      remote: PrintTemplateRemoteMeta(
        dbId: dbId ?? 1,
        updatedAt: DateTime.utc(2026),
        isDefault: isDefault,
        isActive: isActive,
      ),
    ),
  );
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
  schemaVersion: 2,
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
      when(() => access.can(Permissions.printTemplates.manage))
          .thenReturn(true);
      final cubit = PrintTemplatesListCubit(
        repository: repository,
        access: access,
        messages: FlashMessages(),
      );
      await cubit.load();
      expect(cubit.state.result!.items.map((e) => e.template.name),
          ['Alpha', 'Beta']);
      expect(repository.reads, 1);
      await cubit.setQuery(
        cubit.state.query.copyWith(
          sortBy: PrintTemplateSort.name,
          ascending: false,
        ),
      );
      expect(cubit.state.result!.items.map((e) => e.template.name),
          ['Beta', 'Alpha']);
      expect(repository.reads, 1);
      await cubit.close();
    });

    test('denies loading and saving until get_my_access grants permission',
        () async {
      when(() => access.can(Permissions.printTemplates.manage))
          .thenReturn(false);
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
      expect(repository.reads, 0);
      await cubit.close();
    });

    test('keeps stale data read-only after remote fetch failure', () async {
      when(() => access.can(Permissions.printTemplates.manage))
          .thenReturn(true);
      repository.collection = PrintTemplateCollection(
        templates: [
          StoredPrintTemplate(template: _template('a', 'Cached')),
        ],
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
