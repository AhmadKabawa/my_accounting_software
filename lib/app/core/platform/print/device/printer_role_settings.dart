import 'dart:convert';

import 'package:accounting_software/app/core/storage/storage_keys.dart';
import 'package:accounting_software/app/core/storage/storage_service.dart';

import 'printer_role.dart';

enum PrinterSendMethod { systemDialog, systemPrinter, serial }

final class PrinterRoleSettings {
  static const int defaultBaudRate = 9600;
  static const int defaultDpi = 203;
  static const int defaultPrintableWidthDots = 480;

  const PrinterRoleSettings({
    this.method = PrinterSendMethod.systemDialog,
    this.portName,
    this.systemPrinterName,
    this.baudRate = defaultBaudRate,
    this.printableWidthDots,
    this.dpi = defaultDpi,
    this.cutAfterPrint = false,
    this.calibrationOffsetXMm = 0,
    this.calibrationOffsetYMm = 0,
  });

  final PrinterSendMethod method;
  final String? portName;
  final String? systemPrinterName;
  final int baudRate;
  final int? printableWidthDots;
  final int dpi;
  final bool cutAfterPrint;
  final double calibrationOffsetXMm;
  final double calibrationOffsetYMm;

  Map<String, Object?> toJson() => {
    'method': method.name,
    'portName': portName,
    'systemPrinterName': systemPrinterName,
    'baudRate': baudRate,
    'printableWidthDots': printableWidthDots,
    'dpi': dpi,
    'cutAfterPrint': cutAfterPrint,
    'calibrationOffsetXMm': calibrationOffsetXMm,
    'calibrationOffsetYMm': calibrationOffsetYMm,
  };

  static PrinterRoleSettings? fromJson(Object? value) {
    if (value is! Map) return null;
    try {
      final map = Map<String, Object?>.from(value);
      final methodValue = map['method'];
      final port = map['portName'];
      final printer = map['systemPrinterName'];
      final width = map['printableWidthDots'];
      final baud = map.containsKey('baudRate')
          ? map['baudRate']
          : defaultBaudRate;
      final dpi = map.containsKey('dpi') ? map['dpi'] : defaultDpi;
      final cut = map.containsKey('cutAfterPrint')
          ? map['cutAfterPrint']
          : false;
      final x = map.containsKey('calibrationOffsetXMm')
          ? map['calibrationOffsetXMm']
          : 0;
      final y = map.containsKey('calibrationOffsetYMm')
          ? map['calibrationOffsetYMm']
          : 0;

      if ((map.containsKey('method') && methodValue is! String) ||
          (port != null && port is! String) ||
          (printer != null && printer is! String) ||
          (width != null && width is! int) ||
          baud is! int ||
          dpi is! int ||
          cut is! bool ||
          x is! num ||
          y is! num ||
          !x.isFinite ||
          !y.isFinite) {
        return null;
      }

      final method = !map.containsKey('method')
          ? PrinterSendMethod.systemDialog
          : PrinterSendMethod.values.byName(methodValue as String);
      final settings = PrinterRoleSettings(
        method: method,
        portName: port as String?,
        systemPrinterName: printer as String?,
        baudRate: baud,
        printableWidthDots: width as int?,
        dpi: dpi,
        cutAfterPrint: cut,
        calibrationOffsetXMm: x.toDouble(),
        calibrationOffsetYMm: y.toDouble(),
      );
      if (settings.baudRate <= 0 ||
          settings.dpi <= 0 ||
          (width is int && width <= 0)) {
        return null;
      }
      return settings;
    } on Object {
      return null;
    }
  }
}

final class PrinterSettingsStore {
  PrinterSettingsStore(this._storage);

  final StorageService _storage;

  /// Returns null only when no settings have been saved for this role.
  /// Corrupt persisted data and storage failures are deliberately propagated
  /// so callers can distinguish an unavailable store from default settings.
  Future<PrinterRoleSettings?> read(PrinterRole role) async {
    final raw = await _storage.read<String>(StorageKeys.printRoleSettings);
    if (raw == null) return null;
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      throw const FormatException('Printer settings root must be an object.');
    }
    final roleValue = decoded[role.name];
    if (roleValue == null) return null;
    final settings = PrinterRoleSettings.fromJson(roleValue);
    if (settings == null) {
      throw FormatException(
        'Invalid persisted printer settings for role ${role.name}.',
      );
    }
    return settings;
  }

  Future<void> write(PrinterRole role, PrinterRoleSettings settings) async {
    final raw = await _storage.read<String>(StorageKeys.printRoleSettings);
    final decoded = raw == null ? <String, Object?>{} : _decodeMap(raw);
    decoded[role.name] = settings.toJson();
    await _storage.write<String>(
      StorageKeys.printRoleSettings,
      jsonEncode(decoded),
    );
  }

  Future<void> delete(PrinterRole role) async {
    final raw = await _storage.read<String>(StorageKeys.printRoleSettings);
    if (raw == null) return;
    final decoded = _decodeMap(raw)..remove(role.name);
    await _storage.write<String>(
      StorageKeys.printRoleSettings,
      jsonEncode(decoded),
    );
  }

  Map<String, Object?> _decodeMap(String raw) {
    final value = jsonDecode(raw);
    if (value is! Map) {
      throw const FormatException('Printer settings root must be an object.');
    }
    return Map<String, Object?>.from(value);
  }
}
