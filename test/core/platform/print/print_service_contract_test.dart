import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/test/support/fakes/fake_print_service.dart';

import 'print_service_contract.dart';

class _Document implements PrintableDocument {
  @override
  String get title => 'contract';

  @override
  PaperSpec get paper => const PaperSpec.a4();

  @override
  List<PrintFormat> get supportedFormats => const [PrintFormat.html];

  @override
  PrintPayload render(PrintFormat format) => const HtmlPrintPayload('<p>ok</p>');
}

void main() {
  definePrintServiceContract(
    name: 'FakePrintService',
    createService: FakePrintService.new,
    document: _Document(),
  );
}
