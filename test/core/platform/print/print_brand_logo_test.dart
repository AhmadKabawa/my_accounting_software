import 'dart:convert';

import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const project = 'https://erp.supabase.co';
  const path = '/storage/v1/object/public/product-images/brands/logo.png';

  test(
    'brand reference normalizes a double slash and enforces the exact origin and prefix',
    () {
      final ref = PrintImageReference.fromBrandLogo(
        '$project/$path',
        projectUrl: project,
      );
      expect(ref?.bucket, 'product-images');
      expect(ref?.key, 'brands/logo.png');
      for (final invalid in [
        'https://elsewhere.supabase.co$path',
        'https://erp.supabase.co.evil.test$path',
        'https://erp.supabase.co:444$path',
        'http://erp.supabase.co$path',
        '$project$path?redirect=evil',
        '$project/storage/v1/object/public/print-assets/brands/logo.png',
        '$project/storage/v1/object/public/product-images/products/logo.png',
        '$project/storage/v1/object/public/product-images/brands/%2E%2E/private.png',
      ]) {
        expect(
          PrintImageReference.fromBrandLogo(invalid, projectUrl: project),
          isNull,
          reason: invalid,
        );
      }
    },
  );

  testWidgets(
    'brand image failure is a warning while successful images render inside sections',
    (tester) async {
      final ref = PrintImageReference.fromBrandLogo(
        '$project$path',
        projectUrl: project,
      )!;
      final template = PrintTemplate(
        id: 'template',
        name: 'Label',
        kind: PrintTemplateKind.label,
        printerRole: PrinterRole.label,
        widthMm: 50,
        heightMm: 30,
        schemaVersion: 1,
        elements: [
          PrintSectionElement(
            title: 'Materials',
            children: const [
              PrintImageElement.brandLogo(heightMm: 5, widthMm: 5),
              PrintDividerElement(),
              PrintStaticTextElement('Wool'),
            ],
          ),
        ],
      );
      final document = PrintComposer.compose(
        template: template,
        records: [
          PrintRecord({printBrandLogoFieldId: PrintImageValue(ref)}),
        ],
        registry: PrintFieldRegistry(const []),
      );
      final missing = await tester.runAsync(
        () => PrintTemplateRenderer().render(document, dpi: 96),
      );
      expect(missing!.hasBlockingIssues, isFalse);
      expect(
        missing.issues.single.reason,
        PrintLayoutIssueReason.brandLogoUnavailable,
      );
      final renderer = PrintTemplateRenderer(
        referenceResolver: (reference) async {
          expect(reference.bucket, 'product-images');
          expect(reference.key, 'brands/logo.png');
          return base64Decode(
            'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGP4z8AAAAMBAQDJ/pLvAAAAAElFTkSuQmCC',
          );
        },
      );
      final result = await tester.runAsync(
        () => renderer.render(document, dpi: 96),
      );
      expect(result!.issues, isEmpty);
      expect(result.pages, hasLength(1));
      final page = result.pages.single;
      final preview = await page.toPng();
      expect(PrintImageAssetLoader.dimensionsOf(preview), (
        width: page.widthPx,
        height: page.heightPx,
      ));
      final pdf = await PdfPrintDocumentEncoder().encode(result);
      expect(ascii.decode(pdf.take(5).toList()), '%PDF-');
    },
  );
}
