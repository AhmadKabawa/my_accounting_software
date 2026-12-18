import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/features/catalog/products/details/print/domain/product_print_fields.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('barcode and price card entry templates use composer validation', () {
    for (final kind in [PrintTemplateKind.label, PrintTemplateKind.priceTag]) {
      final template = BuiltInPrintTemplates.all.firstWhere(
        (item) => item.kind == kind,
      );
      final document = PrintComposer.compose(
        template: template,
        records: [PrintRecord(const {})],
        registry: ProductPrintFields.registry,
      );
      final reasons = document.issues.map((issue) => issue.reason);
      expect(reasons, contains(PrintCompositionIssueReason.missingBarcode));
      expect(
        reasons.contains(PrintCompositionIssueReason.missingPrice),
        kind == PrintTemplateKind.priceTag,
      );
    }
  });
}
