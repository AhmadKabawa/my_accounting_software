import 'dart:convert';

import 'package:accounting_software/app/core/storage/storage_keys.dart';
import 'package:accounting_software/app/core/storage/storage_service.dart';

import 'printer_role.dart';

enum PrinterSendMethod { systemDialog, serial }

final class PrinterRoleSettings {
  static const int defaultBaudRate = 9600;
  static const int defaultDpi = 203;
  static const int defaultPrintableWidthDots = 480;
  const PrinterRoleSettings({
    required this.method,
    this.portName,
    this.baudRate = defaultBaudRate,
    this.printableWidthDots,
    this.dpi = defaultDpi,
    this.cutAfterPrint = false,
    this.calibrationOffsetXMm = 0,
    this.calibrationOffsetYMm = 0,
  });

  final PrinterSendMethod method;
  final String? portName;
  final int baudRate;
  final int? printableWidthDots;
  final int dpi;
  final bool cutAfterPrint;
  final double calibrationOffsetXMm;
  final double calibrationOffsetYMm;

  Map<String, Object?> toJson() => {
    'method': method.name,
    'portName': portName,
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
      const keys = {'method','portName','baudRate','printableWidthDots','dpi','cutAfterPrint','calibrationOffsetXMm','calibrationOffsetYMm'};
      if (map.keys.any((key) => !keys.contains(key)) || keys.any((key) => !map.containsKey(key))) return null;
      final port = map['portName'];
      final width = map['printableWidthDots'];
      final x = map['calibrationOffsetXMm'];
      final y = map['calibrationOffsetYMm'];
      if ((port != null && port is! String) || (width != null && width is! int) ||
          map['baudRate'] is! int || map['dpi'] is! int || map['cutAfterPrint'] is! bool ||
          x is! num || y is! num || !x.isFinite || !y.isFinite) {
        return null;
      }
      final method = PrinterSendMethod.values.byName(map['method'] as String);
      final settings = PrinterRoleSettings(
        method: method, portName: port as String?, baudRate: map['baudRate'] as int,
        printableWidthDots: width as int?, dpi: map['dpi'] as int,
        cutAfterPrint: map['cutAfterPrint'] as bool,
        calibrationOffsetXMm: x.toDouble(), calibrationOffsetYMm: y.toDouble(),
      );
      if (settings.baudRate <= 0 || settings.dpi <= 0 ||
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

  Future<PrinterRoleSettings?> read(PrinterRole role) async {
    try {
      final raw = await _storage.read<String>(StorageKeys.printRoleSettings);
      if (raw == null) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return PrinterRoleSettings.fromJson(decoded[role.name]);
    } on Object {
      return null;
    }
  }

  Future<void> write(PrinterRole role, PrinterRoleSettings settings) async {
    final raw = await _storage.read<String>(StorageKeys.printRoleSettings);
    final decoded = raw == null ? <String, Object?>{} : _decodeMap(raw);
    decoded[role.name] = settings.toJson();
    await _storage.write<String>(StorageKeys.printRoleSettings, jsonEncode(decoded));
  }

  Future<void> delete(PrinterRole role) async {
    final raw = await _storage.read<String>(StorageKeys.printRoleSettings);
    if (raw == null) return;
    final decoded = _decodeMap(raw)..remove(role.name);
    await _storage.write<String>(StorageKeys.printRoleSettings, jsonEncode(decoded));
  }

  Map<String, Object?> _decodeMap(String raw) {
    final value = jsonDecode(raw);
    if (value is! Map) return {};
    return Map<String, Object?>.from(value);
  }
}