import 'dart:io' as io;
import 'dart:typed_data';

import 'package:flutter_libserialport/flutter_libserialport.dart';

import '../../print_payload.dart';
import '../../print_result.dart';
import '../print_transport_failure.dart';

const _portName = String.fromEnvironment('PRINT_SERIAL_PORT');
const _baudRate = int.fromEnvironment('PRINT_SERIAL_BAUD', defaultValue: 9600);

String? get configuredPortName => _portName.trim().isEmpty ? null : _portName;
int? get configuredBaudRate => configuredPortName == null ? null : _baudRate;

bool get isAvailable =>
    io.Platform.isWindows ||
    io.Platform.isLinux ||
    io.Platform.isMacOS ||
    io.Platform.isAndroid;

List<String> get availablePorts => isAvailable
    ? List<String>.unmodifiable(SerialPort.availablePorts)
    : const [];

/// Writes one binary job using 8N1 with flow control disabled.
Future<PrintResult> send(
  PrintPayload payload, {
  String? portName,
  int? baudRate,
}) async {
  if (payload is! BytesPrintPayload) return PrintFailed(ArgumentError());
  final selectedPort = portName ?? configuredPortName;
  final selectedBaudRate = baudRate ?? configuredBaudRate ?? _baudRate;
  if (!isAvailable || selectedPort == null || selectedPort.trim().isEmpty) {
    return PrintFailed(
      const PrintTransportException(PrintFailureKind.disconnected),
    );
  }
  final port = SerialPort(selectedPort);
  var opened = false;
  try {
    opened = port.openReadWrite();
    if (!opened) {
      return PrintFailed(
        PrintTransportException(
          _classify(SerialPort.lastError?.toString() ?? ''),
          SerialPort.lastError,
        ),
      );
    }
    final config = SerialPortConfig();
    try {
      config
        ..baudRate = selectedBaudRate
        ..bits = 8
        ..parity = 0
        ..stopBits = 1
        ..setFlowControl(SerialPortFlowControl.none);
      port.config = config;
    } finally {
      config.dispose();
    }
    final written = port.write(
      Uint8List.fromList(payload.bytes),
      timeout: 10000,
    );
    if (written != payload.bytes.length) {
      throw PrintTransportException(
        PrintFailureKind.disconnected,
        StateError('Serial write was incomplete.'),
      );
    }
    port.drain();
    return const PrintDispatched();
  } catch (error) {
    final kind = error is PrintTransportException
        ? error.kind
        : _classify(error.toString());
    return PrintFailed(PrintTransportException(kind, error));
  } finally {
    try {
      if (opened || port.isOpen) port.close();
    } finally {
      port.dispose();
    }
  }
}

PrintFailureKind _classify(String message) {
  final normalized = message.toLowerCase();
  if (normalized.contains('busy') ||
      normalized.contains('access denied') ||
      normalized.contains('in use')) {
    return PrintFailureKind.portBusy;
  }
  if (normalized.contains('paper')) return PrintFailureKind.paperOut;
  if (normalized.contains('not found') ||
      normalized.contains('disconnected') ||
      normalized.contains('no such')) {
    return PrintFailureKind.disconnected;
  }
  if (normalized.contains('timeout')) return PrintFailureKind.timeout;
  return PrintFailureKind.unknown;
}
