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
  Future<bool> containsKey(StorageKey key) async =>
      values.containsKey(key.toStringKey());
}

void main() {
  test('printer role settings persist independently by role', () async {
    final store = PrinterSettingsStore(_MemoryStorage());
    const label = PrinterRoleSettings(
      method: PrinterSendMethod.serial,
      portName: 'COM4',
      baudRate: 19200,
    );
    const receipt = PrinterRoleSettings(method: PrinterSendMethod.systemDialog);
    await store.write(PrinterRole.label, label);
    await store.write(PrinterRole.receipt, receipt);

    expect((await store.read(PrinterRole.label))?.portName, 'COM4');
    expect(
      (await store.read(PrinterRole.receipt))?.method,
      PrinterSendMethod.systemDialog,
    );
    expect(await store.read(PrinterRole.document), isNull);
  });

  test('corrupt persisted role settings are reported, not defaulted', () async {
    final storage = _MemoryStorage();
    storage.values['print.role_settings.v1'] = '{bad';
    await expectLater(
      PrinterSettingsStore(storage).read(PrinterRole.receipt),
      throwsFormatException,
    );
  });

  test(
    'invalid role payload is reported instead of treated as unset',
    () async {
      final storage = _MemoryStorage();
      storage.values['print.role_settings.v1'] =
          '{"receipt":{"method":"serial","baudRate":"9600"}}';
      await expectLater(
        PrinterSettingsStore(storage).read(PrinterRole.receipt),
        throwsFormatException,
      );
    },
  );

  test(
    'write does not replace a malformed settings root with an empty map',
    () async {
      final storage = _MemoryStorage();
      storage.values['print.role_settings.v1'] = '[]';
      final store = PrinterSettingsStore(storage);

      await expectLater(
        store.write(PrinterRole.label, const PrinterRoleSettings()),
        throwsFormatException,
      );
      expect(storage.values['print.role_settings.v1'], '[]');
    },
  );

  test('reset removes the key when its root is malformed', () async {
    final storage = _MemoryStorage();
    storage.values['print.role_settings.v1'] = '"corrupt"';
    final store = PrinterSettingsStore(storage);

    await store.delete(PrinterRole.label);
    expect(storage.values, isEmpty);
    expect(await store.read(PrinterRole.label), isNull);
  });

  test(
    'resolver uses system dialog for unset and systemDialog roles',
    () async {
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
        expect(profile.transport, PrinterTransportKind.system);
      }

      final withoutSettings = PrinterProfileResolver(
        serialTransport: const SerialPrintTransport(),
      );
      for (final role in PrinterRole.values) {
        final profile = await withoutSettings.resolveForRole(
          role: role,
          media: MediaPresets.label50x30,
        );
        expect(profile.transport, PrinterTransportKind.system);
      }
    },
  );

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

  test('fromJson accepts missing and unknown fields with defaults', () {
    final settings = PrinterRoleSettings.fromJson({
      'method': 'serial',
      'portName': 'COM9',
      'unknownFutureField': true,
    });
    expect(settings, isNotNull);
    expect(settings!.method, PrinterSendMethod.serial);
    expect(settings.portName, 'COM9');
    expect(settings.baudRate, PrinterRoleSettings.defaultBaudRate);
    expect(settings.dpi, PrinterRoleSettings.defaultDpi);
    expect(settings.cutAfterPrint, isFalse);
    expect(settings.mediaType, PrinterMediaType.continuous);
    expect(settings.feedMm, 2);
  });

  test('serial media and USB identity round trip', () {
    const settings = PrinterRoleSettings(
      method: PrinterSendMethod.serial,
      mediaType: PrinterMediaType.dieCut,
      feedMm: 3.5,
      usbVendorId: 123,
      usbProductId: 456,
    );
    expect(
      PrinterRoleSettings.fromJson(settings.toJson())?.toJson(),
      settings.toJson(),
    );
  });

  test('fromJson rejects present fields with invalid types', () {
    expect(
      PrinterRoleSettings.fromJson({'method': 'serial', 'baudRate': '9600'}),
      isNull,
    );
  });

  test('saved serial port is not compared with build-time port', () async {
    final store = PrinterSettingsStore(_MemoryStorage());
    await store.write(
      PrinterRole.label,
      const PrinterRoleSettings(
        method: PrinterSendMethod.serial,
        portName: 'COM9',
        baudRate: 19200,
        dpi: 300,
        calibrationOffsetXMm: 1.5,
        calibrationOffsetYMm: -0.5,
      ),
    );
    final profile = await PrinterProfileResolver(
      serialTransport: const SerialPrintTransport(),
      settingsStore: store,
    ).resolveForRole(role: PrinterRole.label, media: MediaPresets.label50x30);

    if (const SerialPrintTransport().isPlatformSupported) {
      expect(profile.transport, PrinterTransportKind.serial);
      expect(profile.serialPortName, 'COM9');
      expect(profile.serialBaudRate, 19200);
      expect(profile.dpi, 300);
      expect(profile.calibrationOffsetXMm, 1.5);
      expect(profile.calibrationOffsetYMm, -0.5);
    }
  });

  test('explicit null does not bypass a present field type check', () {
    expect(
      PrinterRoleSettings.fromJson({'method': 'serial', 'baudRate': null}),
      isNull,
    );
    final defaults = PrinterRoleSettings.fromJson({});
    expect(defaults?.method, PrinterSendMethod.systemDialog);
    expect(defaults?.dpi, PrinterRoleSettings.defaultDpi);
  });

  test('saved system printer profile keeps name and calibration', () async {
    final store = PrinterSettingsStore(_MemoryStorage());
    await store.write(
      PrinterRole.document,
      const PrinterRoleSettings(
        method: PrinterSendMethod.systemPrinter,
        systemPrinterName: 'Office',
        dpi: 300,
        calibrationOffsetXMm: 0.5,
        calibrationOffsetYMm: -1,
      ),
    );
    final profile =
        await PrinterProfileResolver(
          serialTransport: const SerialPrintTransport(),
          settingsStore: store,
        ).resolveForRole(
          role: PrinterRole.document,
          media: MediaPresets.label50x30,
        );

    expect(profile.transport, PrinterTransportKind.system);
    expect(profile.systemPrinterName, 'Office');
    expect(profile.dpi, 300);
    expect(profile.calibrationOffsetXMm, 0.5);
    expect(profile.calibrationOffsetYMm, -1);
  });
  test(
    'printer settings validator rejects invalid transport configuration',
    () {
      const serial = PrinterRoleSettings(
        method: PrinterSendMethod.serial,
        portName: 'COM8',
        printableWidthDots: 576,
      );
      expect(
        PrinterSettingsValidator.validate(
          serial,
          supportsSystemDialog: true,
          availablePorts: const ['COM7'],
          availablePrinters: const [],
          webSerialAvailable: false,
        ),
        PrinterSettingsValidationError.unavailablePort,
      );
      expect(
        PrinterSettingsValidator.validate(
          serial,
          supportsSystemDialog: true,
          availablePorts: const [],
          availablePrinters: const [],
          webSerialAvailable: true,
        ),
        isNull,
      );
    },
  );

  test(
    'Web Serial validation leaves browser port selection to the browser',
    () {
      const browserSerial = PrinterRoleSettings(
        method: PrinterSendMethod.serial,
        printableWidthDots: 480,
      );
      expect(
        PrinterSettingsValidator.validate(
          browserSerial,
          supportsSystemDialog: true,
          availablePorts: const [],
          availablePrinters: const [],
          webSerialAvailable: true,
        ),
        isNull,
      );
      expect(
        PrinterSettingsValidator.validate(
          browserSerial,
          supportsSystemDialog: true,
          availablePorts: const [],
          availablePrinters: const [],
          webSerialAvailable: false,
        ),
        PrinterSettingsValidationError.missingPort,
      );
    },
  );

  test('printer settings validator enforces physical bounds', () {
    const invalid = PrinterRoleSettings(
      method: PrinterSendMethod.systemDialog,
      printableWidthDots: 5000,
    );
    expect(
      PrinterSettingsValidator.validate(
        invalid,
        supportsSystemDialog: true,
        availablePorts: const [],
        availablePrinters: const [],
        webSerialAvailable: false,
      ),
      PrinterSettingsValidationError.invalidPrintableWidth,
    );
  });

  test('printer settings validator rejects non-finite calibration offsets', () {
    const invalid = PrinterRoleSettings(
      method: PrinterSendMethod.systemDialog,
      printableWidthDots: 480,
      calibrationOffsetXMm: double.nan,
    );
    expect(
      PrinterSettingsValidator.validate(
        invalid,
        supportsSystemDialog: true,
        availablePorts: const [],
        availablePrinters: const [],
        webSerialAvailable: false,
      ),
      PrinterSettingsValidationError.invalidCalibrationOffset,
    );
  });
}
