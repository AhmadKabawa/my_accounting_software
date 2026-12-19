import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:flutter_test/flutter_test.dart';

final class _System implements SystemPrintTransport {
  @override
  Future<bool> get supportsSystemDialog async => true;
  @override
  Future<bool> get supportsDirectPrint async => true;
  @override
  Future<List<String>> listPrinters() async => ['Office', 'Label'];
  @override
  Future<bool> openDialog(List<int> bytes, {required String name}) async => true;
  @override
  Future<bool> directPrint(
    List<int> bytes, {
    required String printerName,
    required String name,
  }) async => true;
}

final class _Serial implements SerialPrintGateway {
  _Serial({required this.isPlatformSupported});
  @override
  final bool isPlatformSupported;
  @override
  bool get isAvailable => isPlatformSupported;
  @override
  String? get configuredPortName => null;
  @override
  int? get configuredBaudRate => null;
  @override
  Future<List<String>> listPorts() async => ['COM8', 'COM9'];
  @override
  Future<PrintResult> sendConfigured(
    PrintPayload payload, {
    required String portName,
    required int baudRate,
  }) async => const PrintDispatched();
}

final class _Web implements PrintTransport {
  const _Web(this.isAvailable);
  @override
  final bool isAvailable;
  @override
  PrinterTransportKind get kind => PrinterTransportKind.serial;
  @override
  Future<PrintResult> send(PrintPayload payload) async =>
      const PrintDispatched();
}

void main() {
  test('catalog discovers system printers and native serial ports', () async {
    final snapshot = await PrinterDeviceCatalog(
      systemTransport: _System(),
      serialTransport: _Serial(isPlatformSupported: true),
      webSerialTransport: const _Web(false),
    ).load();

    expect(snapshot.supportsSystemDialog, isTrue);
    expect(snapshot.supportsDirectPrint, isTrue);
    expect(snapshot.printers, ['Office', 'Label']);
    expect(snapshot.ports, ['COM8', 'COM9']);
    expect(snapshot.webSerialAvailable, isFalse);
  });

  test('catalog exposes Web Serial only when native serial is unavailable',
      () async {
    final snapshot = await PrinterDeviceCatalog(
      systemTransport: _System(),
      serialTransport: _Serial(isPlatformSupported: false),
      webSerialTransport: const _Web(true),
    ).load();

    expect(snapshot.ports, isEmpty);
    expect(snapshot.webSerialAvailable, isTrue);
  });
}
