import 'dart:convert';

import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/features/print_templates/presentation/cubit/printer_settings_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/storage/storage_key.dart';
import 'package:accounting_software/app/core/storage/storage_service.dart';

import '../../core/platform/print/print_test_fakes.dart';

final class _FailingStorage implements StorageService {
  _FailingStorage({this.rawValue});

  final String? rawValue;
  @override
  Future<void> write<T>(StorageKey key, T value) async {
    throw StateError('storage write failed');
  }

  @override
  Future<T?> read<T>(StorageKey key) async => rawValue as T?;

  @override
  Future<void> delete(StorageKey key) async {
    throw StateError('storage delete failed');
  }

  @override
  Future<void> clearAll() async {}

  @override
  Future<bool> containsKey(StorageKey key) async => false;
}

PrinterDeviceSnapshot _devices() => const PrinterDeviceSnapshot(
  supportsSystemDialog: true,
  supportsDirectPrint: false,
  printers: [],
  ports: ['COM4'],
  webSerialAvailable: false,
);

void main() {
  late PrintTestStorage storage;
  late FakeSystemPrintTransport system;
  late FakeSerialGateway serial;
  late PrintDocumentService service;

  setUp(() {
    storage = PrintTestStorage();
    system = FakeSystemPrintTransport();
    serial = FakeSerialGateway();
    service = testPrintService(
      settingsStore: PrinterSettingsStore(storage),
      system: system,
      serial: serial,
    );
  });

  test('loads device snapshot and unset role defaults', () async {
    final cubit = PrinterSettingsCubit(
      loadDevices: () async => _devices(),
      service: service,
    );
    addTearDown(cubit.close);

    await cubit.load();

    expect(cubit.state.status, PrinterSettingsLoadStatus.ready);
    expect(cubit.state.devices?.ports, ['COM4']);
    expect(cubit.state.settings?.method, PrinterSendMethod.systemDialog);
    expect(cubit.state.failure, isNull);
  });

  test('device discovery failure is classified and not shown as empty list',
      () async {
    final cubit = PrinterSettingsCubit(
      loadDevices: () async => throw StateError('device API failed'),
      service: service,
    );
    addTearDown(cubit.close);

    await cubit.load();

    expect(cubit.state.status, PrinterSettingsLoadStatus.failed);
    expect(cubit.state.failure, PrinterSettingsFailure.deviceDiscovery);
    expect(cubit.state.devices, isNull);
    expect(cubit.state.settings, isNull);
  });

  test('corrupt persisted settings produce a read failure, not defaults',
      () async {
    storage.values['print.role_settings.v1'] = '{"label":{"baudRate":"bad"}}';
    final cubit = PrinterSettingsCubit(
      loadDevices: () async => _devices(),
      service: service,
    );
    addTearDown(cubit.close);

    await cubit.load();

    expect(cubit.state.status, PrinterSettingsLoadStatus.failed);
    expect(cubit.state.failure, PrinterSettingsFailure.settingsRead);
    expect(cubit.state.devices, isNotNull);
    expect(cubit.state.settings, isNull);
  });

  test('role change loads that role settings independently', () async {
    await service.settingsStore.write(
      PrinterRole.receipt,
      const PrinterRoleSettings(
        method: PrinterSendMethod.serial,
        portName: 'COM4',
        baudRate: 19200,
      ),
    );
    final cubit = PrinterSettingsCubit(
      loadDevices: () async => _devices(),
      service: service,
    );
    addTearDown(cubit.close);
    await cubit.load();

    await cubit.selectRole(PrinterRole.receipt);

    expect(cubit.state.role, PrinterRole.receipt);
    expect(cubit.state.status, PrinterSettingsLoadStatus.ready);
    expect(cubit.state.settings?.portName, 'COM4');
    expect(cubit.state.settings?.baudRate, 19200);
  });

  test('save rejects unavailable serial port without writing', () async {
    final cubit = PrinterSettingsCubit(
      loadDevices: () async => _devices(),
      service: service,
    );
    addTearDown(cubit.close);
    await cubit.load();

    final saved = await cubit.save(
      const PrinterRoleSettings(
        method: PrinterSendMethod.serial,
        portName: 'COM99',
      ),
    );

    expect(saved, isFalse);
    expect(
      cubit.state.actionFailure,
      PrinterSettingsFailure.invalidSettings,
    );
    expect(await service.settingsStore.read(PrinterRole.label), isNull);
  });

  test('save persists settings and reset restores role defaults', () async {
    final cubit = PrinterSettingsCubit(
      loadDevices: () async => _devices(),
      service: service,
    );
    addTearDown(cubit.close);
    await cubit.load();
    const settings = PrinterRoleSettings(
      method: PrinterSendMethod.serial,
      portName: 'COM4',
      baudRate: 19200,
      printableWidthDots: 576,
    );

    expect(await cubit.save(settings), isTrue);
    expect(cubit.state.action, PrinterSettingsAction.saved);
    expect((await service.settingsStore.read(PrinterRole.label))?.baudRate, 19200);

    expect(await cubit.reset(), isTrue);
    expect(cubit.state.action, PrinterSettingsAction.reset);
    expect(cubit.state.settings?.method, PrinterSendMethod.systemDialog);
    expect(await service.settingsStore.read(PrinterRole.label), isNull);
  });
  test('changed device discovery invalidates a previously saved port', () async {
    var availablePorts = const ['COM4'];
    final cubit = PrinterSettingsCubit(
      loadDevices: () async => PrinterDeviceSnapshot(
        supportsSystemDialog: true,
        supportsDirectPrint: false,
        printers: const [],
        ports: availablePorts,
        webSerialAvailable: false,
      ),
      service: service,
    );
    addTearDown(cubit.close);
    await cubit.load();
    const settings = PrinterRoleSettings(
      method: PrinterSendMethod.serial,
      portName: 'COM4',
      printableWidthDots: 480,
    );
    expect(await cubit.save(settings), isTrue);

    availablePorts = const ['COM5'];
    await cubit.load();

    expect(cubit.state.settings?.portName, 'COM4');
    expect(
      cubit.validate(cubit.state.settings!),
      PrinterSettingsValidationError.unavailablePort,
    );
  });

  test('Web Serial can save without a native port name', () async {
    final cubit = PrinterSettingsCubit(
      loadDevices: () async => const PrinterDeviceSnapshot(
        supportsSystemDialog: true,
        supportsDirectPrint: false,
        printers: [],
        ports: [],
        webSerialAvailable: true,
      ),
      service: service,
    );
    addTearDown(cubit.close);
    await cubit.load();

    expect(
      await cubit.save(
        const PrinterRoleSettings(
          method: PrinterSendMethod.serial,
          printableWidthDots: 480,
        ),
      ),
      isTrue,
    );
    expect(cubit.state.action, PrinterSettingsAction.saved);
  });

  test('storage write and reset failures remain visible in cubit state',
      () async {
    final writeCubit = PrinterSettingsCubit(
      loadDevices: () async => _devices(),
      service: testPrintService(
        settingsStore: PrinterSettingsStore(_FailingStorage()),
        system: system,
        serial: serial,
      ),
    );
    addTearDown(writeCubit.close);
    await writeCubit.load();

    expect(
      await writeCubit.save(
        const PrinterRoleSettings(printableWidthDots: 480),
      ),
      isFalse,
    );
    expect(
      writeCubit.state.actionFailure,
      PrinterSettingsFailure.settingsWrite,
    );

    final storedSettings = jsonEncode({
      'label': const PrinterRoleSettings().toJson(),
    });
    final resetCubit = PrinterSettingsCubit(
      loadDevices: () async => _devices(),
      service: testPrintService(
        settingsStore: PrinterSettingsStore(
          _FailingStorage(rawValue: storedSettings),
        ),
        system: system,
        serial: serial,
      ),
    );
    addTearDown(resetCubit.close);
    await resetCubit.load();

    expect(await resetCubit.reset(), isFalse);
    expect(
      resetCubit.state.actionFailure,
      PrinterSettingsFailure.settingsReset,
    );
  });


}
