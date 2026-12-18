import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';

class _Encoder implements LabelEncoder {
  _Encoder(this.language, {this.supported = true});
  @override
  final PrinterLanguage language;
  final bool supported;
  PrintPayload? encoded;

  @override
  bool supports(PrinterProfile profile) => supported;

  @override
  Future<PrintPayload> encode(LabelBatch batch, PrinterProfile profile) async {
    encoded = const HtmlPrintPayload('encoded');
    return encoded!;
  }
}

class _Transport implements PrintTransport {
  _Transport(this.kind, {this.available = true, this.result});
  @override
  final PrinterTransportKind kind;
  final bool available;
  final PrintResult? result;
  PrintPayload? sent;

  @override
  bool get isAvailable => available;

  @override
  Future<PrintResult> send(PrintPayload payload) async {
    sent = payload;
    return result ?? const PrintDispatched();
  }
}

LabelBatch _batch() => LabelBatch(
  labels: [
    LabelSpec(elements: const [LabelText(text: 'item')]),
  ],
);

void main() {
  test('selects encoder and transport matching the profile', () async {
    final encoder = _Encoder(PrinterLanguage.html);
    final transport = _Transport(PrinterTransportKind.browser);
    final useCase = PrintLabelsUseCase(
      encoders: [encoder],
      transports: [transport],
    );

    final outcome = await useCase(
      batch: _batch(),
      profile: PrinterProfiles.browser(MediaPresets.rollCard50x30),
    );

    expect(outcome, isA<PrintLabelsDispatched>());
    expect(encoder.encoded, isA<HtmlPrintPayload>());
    expect(transport.sent, isA<HtmlPrintPayload>());
  });

  test('returns the explicit gap-media unsupported reason', () async {
    final useCase = PrintLabelsUseCase(
      encoders: [_Encoder(PrinterLanguage.escPos, supported: false)],
      transports: [_Transport(PrinterTransportKind.browser, available: false)],
    );
    final outcome = await useCase(
      batch: _batch(),
      profile: PrinterProfiles.escPos480(MediaPresets.label50x30),
    );

    expect(outcome, isA<PrintLabelsUnsupported>());
    expect(
      (outcome as PrintLabelsUnsupported).reason,
      PrintUnsupportedReason.gapMediaNotImplemented,
    );
  });

  test('returns noTransport when no matching transport is available', () async {
    final useCase = PrintLabelsUseCase(
      encoders: [_Encoder(PrinterLanguage.html)],
      transports: [_Transport(PrinterTransportKind.serial)],
    );
    final outcome = await useCase(
      batch: _batch(),
      profile: PrinterProfiles.browser(MediaPresets.rollCard50x30),
    );

    expect(
      (outcome as PrintLabelsUnsupported).reason,
      PrintUnsupportedReason.noTransport,
    );
  });

  test('preserves normalized transport failure kinds', () async {
    final useCase = PrintLabelsUseCase(
      encoders: [_Encoder(PrinterLanguage.html)],
      transports: [
        _Transport(
          PrinterTransportKind.browser,
          result: const PrintFailed(
            PrintTransportException(PrintFailureKind.portBusy),
          ),
        ),
      ],
    );
    final outcome = await useCase(
      batch: _batch(),
      profile: PrinterProfiles.browser(MediaPresets.rollCard50x30),
    );

    expect(outcome, isA<PrintLabelsFailed>());
    expect((outcome as PrintLabelsFailed).kind, PrintFailureKind.portBusy);
  });

  test('rejects invalid batches before encoding', () async {
    final encoder = _Encoder(PrinterLanguage.html);
    final outcome =
        await PrintLabelsUseCase(encoders: [encoder], transports: [])(
          batch: LabelBatch(labels: []),
          profile: PrinterProfiles.browser(MediaPresets.rollCard50x30),
        );

    expect(outcome, isA<PrintLabelsInvalid>());
    expect(encoder.encoded, isNull);
  });
}
