import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/features/print_templates/presentation/editor/print_template_editor_asset_validator.dart';

PrintTemplate _template({
  String? backgroundAssetPath,
  List<PrintTemplateElement> elements = const [],
}) => PrintTemplate(
  id: 'asset.validation',
  name: 'Asset validation',
  kind: PrintTemplateKind.label,
  printerRole: PrinterRole.label,
  widthMm: 50,
  heightMm: 30,
  schemaVersion: 1,
  backgroundAssetPath: backgroundAssetPath,
  elements: elements,
);

void main() {
  test('templates without images do not require a Storage resolver', () async {
    expect(
      await PrintTemplateEditorAssetValidator.validate(
        _template(),
        resolver: null,
      ),
      isTrue,
    );
  });

  test('background and nested image elements fail closed without resolver', () async {
    final background = await PrintTemplateEditorAssetValidator.validate(
      _template(backgroundAssetPath: 'logos/vaude.png'),
      resolver: null,
    );
    final nested = await PrintTemplateEditorAssetValidator.validate(
      _template(elements: const [
        PrintTwoColumnRowElement(
          left: PrintImageElement(assetPath: 'logos/vaude.png', heightMm: 8),
          right: PrintStaticTextElement('VAUDE'),
        ),
      ]),
      resolver: null,
    );
    expect(background, isFalse);
    expect(nested, isFalse);
  });
}
