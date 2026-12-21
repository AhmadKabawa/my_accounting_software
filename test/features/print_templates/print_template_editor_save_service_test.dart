import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/features/print_templates/presentation/cubit/print_templates_list_cubit.dart';
import 'package:accounting_software/app/features/print_templates/presentation/editor/print_template_editor_save_service.dart';
import 'package:accounting_software/app/features/print_templates/presentation/localization/print_template_editor_keys.dart';

class _Cubit extends Mock implements PrintTemplatesListCubit {}

void main() {
  test('does not call template save when a referenced image cannot be verified', () async {
    final cubit = _Cubit();
    final template = PrintTemplate(
      id: 'new-template',
      name: 'New template',
      kind: PrintTemplateKind.label,
      printerRole: PrinterRole.label,
      widthMm: 50,
      heightMm: 30,
      schemaVersion: 1,
      elements: const [
        PrintImageElement(assetPath: 'logos/vaude.png', heightMm: 8),
      ],
    );

    final result = await PrintTemplateEditorSaveService.save(
      draft: template,
      cubit: cubit,
      original: null,
      duplicate: false,
      assetResolver: null,
    );

    expect(result.errorKey, PrintTemplateEditorKeys.assetKeyUnavailable);
    expect(result.saved, isNull);
  });
}
