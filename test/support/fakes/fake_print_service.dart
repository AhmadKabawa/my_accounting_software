import 'package:accounting_software/app/core/platform/print/print.dart';

final class FakePrintService implements PrintService {
  FakePrintService({
    this.result = const PrintDispatched(),
    this.formats = const {PrintFormat.html},
  });

  final PrintResult result;
  final Set<PrintFormat> formats;
  final List<PrintJob> jobs = [];

  @override
  PrintCapabilities get capabilities => PrintCapabilities(formats: formats);

  @override
  Future<PrintResult> print(PrintJob job) async {
    jobs.add(job);
    return result;
  }
}
