import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';

void main() {
  testWidgets(
    'renders text and barcode to a non-empty image at printer width',
    (tester) async {
      final result = await tester.runAsync(() async {
        return RasterLabelRenderer().render(
          LabelSpec(
            elements: const [
              LabelText(text: 'منتج تجريبي', role: LabelTextRole.title),
              LabelText(text: 'SKU-123', role: LabelTextRole.code),
              LabelBarcode(
                value: '5901234123457',
                symbology: BarcodeSymbology.ean13,
              ),
            ],
          ),
          PrinterProfiles.escPos480(MediaPresets.rollCard70x50),
        );
      });

      expect(result, isNotNull);
      expect(result!.width, 480);
      expect(result.height, greaterThan(0));
      expect(result.rgba, isNotEmpty);
    },
  );
}
