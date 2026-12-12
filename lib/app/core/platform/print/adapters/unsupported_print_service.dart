import '../print.dart';

PrintService createPrintService() => UnsupportedPrintService();

final class UnsupportedPrintService implements PrintService {
  @override
  PrintCapabilities get capabilities => PrintCapabilities(formats: const {});

  @override
  Future<PrintResult> print(PrintJob job) async =>
      const PrintUnsupported('No print adapter is available on this platform.');
}
