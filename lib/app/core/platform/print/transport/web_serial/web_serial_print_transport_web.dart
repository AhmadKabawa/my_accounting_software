import 'dart:js_interop';
import 'dart:math' as math;
import 'dart:typed_data';

import '../../device/printer_role.dart';
import '../../print_payload.dart';
import '../../print_result.dart';
import '../print_transport_failure.dart';

const _enabled = bool.fromEnvironment('PRINT_WEB_SERIAL');
const _baudRate = int.fromEnvironment('PRINT_SERIAL_BAUD', defaultValue: 9600);
const _chunkSize = 1024;

bool _busy = false;
final _selectedPorts = <PrinterRole, _SerialPort>{};

@JS('navigator.serial')
external _Serial? get _serial;

extension type _Serial._(JSObject _) implements JSObject {
  external JSPromise<JSArray<_SerialPort>> getPorts();
  external JSPromise<_SerialPort> requestPort();
}

extension type _SerialPort._(JSObject _) implements JSObject {
  external JSPromise<JSAny?> open(_OpenOptions options);
  external JSPromise<JSAny?> close();
  external _WritableStream? get writable;
  external _PortInfo getInfo();
}

extension type _PortInfo._(JSObject _) implements JSObject {
  external int? get usbVendorId;
  external int? get usbProductId;
}

extension type _WritableStream._(JSObject _) implements JSObject {
  external _Writer getWriter();
}

extension type _Writer._(JSObject _) implements JSObject {
  external JSPromise<JSAny?> get ready;
  external JSPromise<JSAny?> write(JSUint8Array chunk);
  external void releaseLock();
}

extension type _OpenOptions._(JSObject _) implements JSObject {
  external factory _OpenOptions({
    required int baudRate,
    required int dataBits,
    required int stopBits,
    required String parity,
    required String flowControl,
  });
}

/// True only when the build opted in and the browser implements Web Serial.
bool get isAvailable => _enabled && _serial != null;

Future<({int? vendorId, int? productId})?> requestPort(PrinterRole role) async {
  final serial = _serial;
  if (!_enabled || serial == null) return null;
  try {
    final port = await serial.requestPort().toDart;
    _selectedPorts[role] = port;
    final info = port.getInfo();
    return (vendorId: info.usbVendorId, productId: info.usbProductId);
  } catch (error) {
    if (error.toString().contains('NotFoundError')) return null;
    rethrow;
  }
}

/// Dispatches only to a selected or unambiguously matched granted port.
Future<PrintResult> send(
  PrintPayload payload, {
  int? baudRate,
  PrinterRole? role,
  int? usbVendorId,
  int? usbProductId,
}) async {
  if (payload is! BytesPrintPayload) {
    return PrintFailed(ArgumentError('Web Serial sends binary payloads only.'));
  }
  final serial = _serial;
  if (!_enabled || serial == null) {
    return PrintFailed(
      const PrintTransportException(PrintFailureKind.disconnected),
    );
  }
  if (_busy) {
    return PrintFailed(
      const PrintTransportException(PrintFailureKind.portBusy),
    );
  }

  _busy = true;
  _SerialPort? port;
  var openedHere = false;
  try {
    port = await _selectPort(serial, role, usbVendorId, usbProductId);
    if (port == null) return const PrintUnsupported('webSerialPortSelection');
    if (port.writable == null) {
      await port
          .open(
            _OpenOptions(
              baudRate: baudRate ?? _baudRate,
              dataBits: 8,
              stopBits: 1,
              parity: 'none',
              flowControl: 'none',
            ),
          )
          .toDart;
      openedHere = true;
    }
    await _writeAll(port, payload.bytes);
    return const PrintDispatched();
  } catch (error) {
    return PrintFailed(PrintTransportException(_classify(error), error));
  } finally {
    final opened = port;
    if (openedHere && opened != null) {
      try {
        await opened.close().toDart;
      } catch (_) {
        // The job result is already decided; a close failure must not hide it.
      }
    }
    _busy = false;
  }
}

Future<_SerialPort?> _selectPort(
  _Serial serial,
  PrinterRole? role,
  int? vendorId,
  int? productId,
) async {
  final granted = (await serial.getPorts().toDart).toDart;
  final selected = _selectedPorts[role];
  final hasIdentity = vendorId != null || productId != null;
  final matches = granted.where((port) {
    final info = port.getInfo();
    return !hasIdentity ||
        (info.usbVendorId == vendorId && info.usbProductId == productId);
  }).toList();
  for (final port in matches) {
    if (port == selected) return port;
  }
  return matches.length == 1 ? matches.single : null;
}

Future<void> _writeAll(_SerialPort port, Uint8List bytes) async {
  final writable = port.writable;
  if (writable == null) {
    throw const PrintTransportException(PrintFailureKind.disconnected);
  }
  final writer = writable.getWriter();
  try {
    for (var offset = 0; offset < bytes.length; offset += _chunkSize) {
      final end = math.min(offset + _chunkSize, bytes.length);
      await writer.ready.toDart;
      await writer.write(Uint8List.sublistView(bytes, offset, end).toJS).toDart;
    }
  } finally {
    writer.releaseLock();
  }
}

PrintFailureKind _classify(Object error) {
  if (error is PrintTransportException) return error.kind;
  final text = error.toString();
  if (text.contains('NotFoundError')) return PrintFailureKind.disconnected;
  if (text.contains('InvalidStateError') ||
      text.contains('NetworkError') ||
      text.contains('Failed to open')) {
    return PrintFailureKind.portBusy;
  }
  return PrintFailureKind.unknown;
}
