import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';

class _FakeTransport implements PrintTransport {
  const _FakeTransport({required this.available});
  final bool available;

  @override
  PrinterTransportKind get kind => PrinterTransportKind.serial;

  @override
  bool get isAvailable => available;

  @override
  Future<PrintResult> send(PrintPayload payload) async =>
      const PrintDispatched();
}

void main() {
  PrinterProfileResolver resolver(PrintTransport? webSerial) =>
      PrinterProfileResolver(
        serialTransport: const SerialPrintTransport(),
        webSerialTransport: webSerial,
      );

  test('uses the browser profile when no serial transport is available', () {
    expect(resolver(null).resolve(MediaPresets.rollCard50x30).id, 'browser');
    expect(
      resolver(
        const _FakeTransport(available: false),
      ).resolve(MediaPresets.rollCard50x30).id,
      'browser',
    );
  });

  test('routes continuous rolls to ESC/POS 576 when Web Serial is on', () {
    final profile = resolver(
      const _FakeTransport(available: true),
    ).resolve(MediaPresets.rollCard50x30);

    expect(profile.id, 'escpos-576');
    expect(profile.printableWidthDots, 576);
    expect(profile.cutAfterEachLabel, isTrue);
  });

  test('keeps labels and A4 sheets on the browser even with Web Serial', () {
    final web = resolver(const _FakeTransport(available: true));

    expect(web.resolve(MediaPresets.label50x30).id, 'browser');
    expect(web.resolve(MediaPresets.a4Sheet).id, 'browser');
  });

  test(
    'Web Serial transport is unavailable outside an opted-in browser',
    () async {
      const transport = WebSerialPrintTransport();

      expect(transport.isAvailable, isFalse);
      final result = await transport.send(
        BytesPrintPayload(Uint8List.fromList([0x1B, 0x40])),
      );
      expect(result, isA<PrintFailed>());
    },
  );
}
