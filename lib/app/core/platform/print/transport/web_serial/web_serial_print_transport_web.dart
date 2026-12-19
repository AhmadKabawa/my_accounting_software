import 'dart:js_interop';
import 'dart:math' as math;
import 'dart:typed_data';

import '../../print_payload.dart';
import '../../print_result.dart';
import '../print_transport_failure.dart';

const _enabled = bool.fromEnvironment('PRINT_WEB_SERIAL');
const _baudRate = int.fromEnvironment('PRINT_SERIAL_BAUD', defaultValue: 9600);
const _chunkSize = 1024;

bool _busy = false;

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

/// Writes one binary job to the first granted serial port.
///
/// When no port was granted yet, the browser's port chooser opens. Chrome only
/// allows that during a short window after a click, so the first print after
/// pressing the dialog's print button is the one that can pair the printer.
Future<PrintResult> send(PrintPayload payload, {int? baudRate}) async {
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
    port = await _selectPort(serial);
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

Future<_SerialPort> _selectPort(_Serial serial) async {
  final granted = (await serial.getPorts().toDart).toDart;
  if (granted.isNotEmpty) return granted.first;
  return serial.requestPort().toDart;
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
