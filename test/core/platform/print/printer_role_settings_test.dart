import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/storage/storage_key.dart';
import 'package:accounting_software/app/core/storage/storage_service.dart';
import 'package:flutter_test/flutter_test.dart';

final class _MemoryStorage implements StorageService {
  final Map<String, Object?> values = {};
  @override
  Future<void> write<T>(StorageKey key, T value) async {
    values[key.toStringKey()] = value;
  }
  @override
  Future<T?> read<T>(StorageKey key) async => values[key.toStringKey()] as T?;
  @override
  Future<void> delete(StorageKey key) async {
    values.remove(key.toStringKey());
  }
  @override
  Future<void> clearAll() async {
    values.clear();
  }
  @override
  Future<bool> containsKey(StorageKey key) async => values.containsKey(key.toStringKey());
}

void main() {
  test('printer role settings persist independently by role', () async {
    final store = PrinterSettingsStore(_MemoryStorage());
    const label = PrinterRoleSettings(method: PrinterSendMethod.serial, portName: 'COM4', baudRate: 19200);
    const receipt = PrinterRoleSettings(method: PrinterSendMethod.systemDialog);
    await store.write(PrinterRole.label, label);
    await store.write(PrinterRole.receipt, receipt);
    expect((await store.read(PrinterRole.label))?.portName, 'COM4');
    expect((await store.read(PrinterRole.receipt))?.method, PrinterSendMethod.systemDialog);
    expect(await store.read(PrinterRole.document), isNull);
  });

  test('corrupt persisted role settings fail closed', () async {
    final storage = _MemoryStorage();
    storage.values['print.role_settings.v1'] = '{bad';
    expect(await PrinterSettingsStore(storage).read(PrinterRole.receipt), isNull);
  });


  test('resolver applies each saved role and preserves receipt fallback', () async {
    final storage = _MemoryStorage();
    final store = PrinterSettingsStore(storage);
    final resolver = PrinterProfileResolver(
      serialTransport: const SerialPrintTransport(),
      settingsStore: store,
    );
    for (final role in PrinterRole.values) {
      await store.write(
        role,
        const PrinterRoleSettings(method: PrinterSendMethod.systemDialog),
      );
      final profile = await resolver.resolveForRole(
        role: role,
        media: MediaPresets.label50x30,
      );
      expect(profile.transport, PrinterTransportKind.browser);
    }

    final withoutSettings = PrinterProfileResolver(
      serialTransport: const SerialPrintTransport(),
    );
    expect(
      await withoutSettings.resolveForRole(
        role: PrinterRole.receipt,
        media: MediaPresets.rollCard50x30,
      ),
      withoutSettings.resolve(MediaPresets.rollCard50x30),
    );
    expect(
      (await withoutSettings.resolveForRole(
        role: PrinterRole.label,
        media: MediaPresets.label50x30,
      )).transport,
      PrinterTransportKind.browser,
    );
    expect(
      (await withoutSettings.resolveForRole(
        role: PrinterRole.document,
        media: MediaPresets.a4Sheet,
      )).transport,
      PrinterTransportKind.browser,
    );
  });

  test('invalid settings payload is rejected', () {
    expect(
      PrinterRoleSettings.fromJson({
        'method': 'serial',
        'portName': null,
        'baudRate': 0,
        'printableWidthDots': null,
        'dpi': 203,
        'cutAfterPrint': false,
        'calibrationOffsetXMm': 0,
        'calibrationOffsetYMm': 0,
      }),
      isNull,
    );
  });
}