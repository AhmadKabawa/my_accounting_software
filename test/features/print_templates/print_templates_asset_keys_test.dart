import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/print_templates/domain/print_template_query.dart';
import 'package:accounting_software/app/features/print_templates/presentation/cubit/print_templates_list_cubit.dart';

class _Access extends Mock implements AccessCubit {}

class _Repository implements PrintTemplateRepository {
  _Repository(this.collection);
  final PrintTemplateCollection collection;

  @override
  Future<PrintTemplateCollection> getAllStored({bool includeInactive = false}) async => collection;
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
  }) async => throw UnimplementedError();
  @override
  Future<PrintTemplateSaveResult> saveBuiltInCopy({
    required String builtInId,
    required String newId,
  }) async => throw UnimplementedError();
}

PrintTemplate _template(String id, String name, {List<PrintTemplateElement> elements = const [], String? background}) => PrintTemplate(
  id: id,
  name: name,
  kind: PrintTemplateKind.label,
  printerRole: PrinterRole.label,
  widthMm: 50,
  heightMm: 30,
  schemaVersion: 1,
  backgroundAssetPath: background,
  elements: elements,
);

void main() {
  test('exposes only safe image keys referenced by the loaded templates', () async {
    final access = _Access();
    when(() => access.can(Permissions.printTemplates.manage)).thenReturn(true);
    final repository = _Repository(PrintTemplateCollection(
      templates: [
        StoredPrintTemplate(template: _template('a', 'Alpha',
          background: 'logos/background.png',
          elements: const [
            PrintImageElement(assetPath: 'logos/brand.webp', heightMm: 8),
            PrintTwoColumnRowElement(
              left: PrintImageElement(assetPath: 'logos/mark.jpg', heightMm: 8),
              right: PrintStaticTextElement('Text'),
            ),
          ],
        )),
        StoredPrintTemplate(template: _template('b', 'Beta',
          elements: const [
            PrintImageElement(assetPath: '../private.png', heightMm: 8),
          ],
        )),
      ],
      isStale: false,
      remoteFailed: false,
    ));
    final cubit = PrintTemplatesListCubit(
      repository: repository,
      access: access,
      messages: FlashMessages(),
    );

    await cubit.loadForEditor(templateId: 'a');
    expect(cubit.existingAssetKeys, {
      'logos/background.png',
      'logos/brand.webp',
      'logos/mark.jpg',
    });
    await cubit.close();
  });
}
