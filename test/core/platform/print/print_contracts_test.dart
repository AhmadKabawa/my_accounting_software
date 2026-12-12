import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/platform/print/adapters/unsupported_print_service.dart';

import 'print_service_contract.dart';

class _HtmlDocument implements PrintableDocument {
  @override
  String get title => 'test';

  @override
  PaperSpec get paper => const PaperSpec.a4();

  @override
  List<PrintFormat> get supportedFormats => const [
    PrintFormat.html,
  ];

  @override
  PrintPayload render(PrintFormat format) => const HtmlPrintPayload('<p>ok</p>');
}

void main() {
  definePrintServiceContract(
    name: 'UnsupportedPrintService',
    createService: UnsupportedPrintService.new,
    document: _HtmlDocument(),
  );

  test('negotiateFormat picks the first preferred supported format', () {
    final document = _HtmlDocument();
    expect(
      negotiateFormat(
        document,
        PrintCapabilities(formats: const {PrintFormat.html}),
      ),
      PrintFormat.html,
    );
  });

  test('negotiateFormat returns null when there is no common format', () {
    expect(
      negotiateFormat(
        _HtmlDocument(),
        PrintCapabilities(formats: const {}),
      ),
      isNull,
    );
  });

  test('PaperSpec stores millimetre dimensions and orientation', () {
    const paper = PaperSpec.custom(
      widthMm: 50,
      heightMm: 30,
      marginMm: 2,
      orientation: PaperOrientation.landscape,
    );
    expect(paper.widthMm, 50);
    expect(paper.heightMm, 30);
    expect(paper.marginMm, 2);
    expect(paper.orientation, PaperOrientation.landscape);
  });

  test('PrintJob rejects zero and negative copies', () {
    expect(
      () => PrintJob(document: _HtmlDocument(), copies: 0),
      throwsArgumentError,
    );
    expect(
      () => PrintJob(document: _HtmlDocument(), copies: -1),
      throwsArgumentError,
    );
  });

  test('UnsupportedPrintService has no capabilities and returns Unsupported', () async {
    final service = UnsupportedPrintService();
    expect(service.capabilities.isSupported, isFalse);
    final result = await service.print(PrintJob(document: _HtmlDocument()));
    expect(result, isA<PrintUnsupported>());
  });
}
