import 'dart:typed_data';

import '../../device/media_spec.dart';
import '../../device/printer_profile.dart';
import '../../label/label_batch.dart';
import '../../print_payload.dart';
import '../label_encoder.dart';
import 'escpos_raster_packer.dart';
import 'raster_label_renderer.dart';

/// Encodes label batches as ESC/POS raster commands.
///
/// Gap alignment is intentionally not implemented here. A future TSPL encoder
/// can add gap sensing through [LabelEncoder] without changing feature code.
final class EscPosLabelEncoder implements LabelEncoder {
  EscPosLabelEncoder({RasterLabelRenderer? renderer})
    : renderer = renderer ?? RasterLabelRenderer();

  final RasterLabelRenderer renderer;

  @override
  PrinterLanguage get language => PrinterLanguage.escPos;

  @override
  bool supports(PrinterProfile profile) =>
      profile.language == language &&
      profile.transport == PrinterTransportKind.serial &&
      profile.media.kind != MediaKind.gap &&
      profile.media.kind != MediaKind.blackMark;

  @override
  Future<PrintPayload> encode(LabelBatch batch, PrinterProfile profile) async {
    final output = BytesBuilder(copy: false)..add([0x1B, 0x40]);
    for (final label in batch.expanded) {
      final raster = await renderer.render(label, profile);
      output.add(EscPosRasterPacker.pack(
        rgba: raster.rgba, width: raster.width, height: raster.height,
      ));
      output.add([0x0A, 0x0A]);
      // GS V 66 0: feed to the cutting position, then cut. Matches the command
      // verified on the SENOR GTP-290B3 (a bare GS V 0 would cut mid-label).
      if (profile.cutAfterEachLabel) output.add([0x1D, 0x56, 0x42, 0x00]);
    }
    return BytesPrintPayload(output.takeBytes());
  }
}
