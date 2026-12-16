import '../device/printer_profile.dart';
import '../label/label_batch.dart';
import '../print_payload.dart';

/// Converts platform-neutral label content into a printer-language payload.
abstract interface class LabelEncoder {
  PrinterLanguage get language;

  bool supports(PrinterProfile profile);

  Future<PrintPayload> encode(LabelBatch batch, PrinterProfile profile);
}
