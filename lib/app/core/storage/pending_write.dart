import 'dart:convert';

import '../error/exceptions/api_exception.dart';
import '../error/exceptions/app_exception.dart';
import '../foundation/request_id.dart';
import 'storage_key.dart';
import 'storage_service.dart';

/// One unresolved operation per actor, scope and document slot. A failed
/// secure write must prevent dispatch. No timers or background submissions.
final class PendingWrites {
  PendingWrites(this.storage, this.scope);
  final StorageService storage;
  final String? Function() scope;
  final _busy = <String>{};

  String _key(String slot) {
    final current = scope();
    if (current == null) throw PermissionException();
    return 'pending.v1.$current.$slot';
  }

  Future<Map<String, dynamic>?> read(String slot) async {
    final key = _key(slot);
    final row = await storage.read<Map<String, dynamic>>(StorageKey(key));
    if (key != _key(slot)) throw PermissionException();
    return row;
  }

  Future<T> run<T>(
    String slot,
    Map<String, dynamic> body,
    Future<T> Function(PendingWrite) dispatch, {
    String? requestId,
    bool retainUntilRead = false,
  }) async {
    final key = _key(slot);
    if (!_busy.add(key)) throw ValidationException();
    try {
      final old = await read(slot);
      final row = old ?? {
        'id': requestId ?? newRequestId(),
        'body': jsonDecode(jsonEncode(body)),
      };
      final pending = PendingWrite(
        row['id'] as String,
        row['body'] as Map<String, dynamic>,
        old != null,
        () => key == _key(slot),
      );
      if (old == null) {
        await storage.write(StorageKey(key), row);
      }
      pending.ensureCurrent();
      try {
        final result = await dispatch(pending);
        pending.ensureCurrent();
        if (!retainUntilRead) await _clear(key, pending.id);
        return result;
      } on ApiException catch (error) {
        // Only a definitive rejection of the first attempt releases the slot.
        final code = error.errorCode;
        if (old == null && code != null &&
            (code.startsWith('ERP') || code.startsWith('23') ||
             code == 'PGRST202') &&
            !(error.details ?? '').contains('REQUEST_')) {
          await _clear(key, pending.id);
        }
        rethrow;
      }
    } finally {
      _busy.remove(key);
    }
  }

  Future<void> _clear(String key, String id) async {
    final stored = await storage.read<Map<String, dynamic>>(StorageKey(key));
    if (stored?['id'] == id) await storage.delete(StorageKey(key));
  }
}

final class PendingWrite {
  PendingWrite(this.id, this.body, this.resuming, this._current);
  final String id;
  final Map<String, dynamic> body;
  final bool resuming;
  final bool Function() _current;

  bool matches(Map<String, dynamic> candidate) =>
      jsonEncode(body) == jsonEncode(candidate);

  void ensureCurrent() {
    if (!_current()) throw PermissionException();
  }
}
