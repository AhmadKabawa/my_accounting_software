import 'dart:convert';

import 'package:accounting_software/app/core/storage/storage_key.dart';
import 'package:accounting_software/app/core/storage/storage_service.dart';

import 'pos_collection_models.dart';

/// Local recovery is scoped to the actor, not the current shift: a posted
/// receipt must remain recoverable after closing or changing shifts.
final class PosCollectionFlow {
  PosCollectionFlow({
    required this.gateway,
    required this.storage,
    required this.actor,
    required this.branch,
    required this.canUse,
  });
  final PosCollectionGateway gateway;
  final StorageService storage;
  final String actor;
  final int branch;
  final bool Function() canUse;
  StorageKey get _key => StorageKey('pos.collection.v80.$actor');

  CollectionRequest? pending;
  CollectionReply? reply;
  bool _running = false;

  Future<T> _run<T>(Future<T> Function() task) async {
    if (_running || !canUse()) throw StateError('Collection unavailable');
    _running = true;
    try {
      return await task();
    } finally {
      _running = false;
    }
  }

  Future<void> _read() async {
    final raw = await storage.read<String>(_key);
    if (!canUse()) throw StateError('Collection scope changed');
    if (raw == null) {
      pending = null;
      reply = null;
      return;
    }
    final json = Map<String, dynamic>.from(jsonDecode(raw) as Map);
    if (json['branch'] != branch) {
      throw StateError('Pending collection belongs to another branch');
    }
    final request = CollectionRequest.fromJson(
      Map<String, dynamic>.from(json['request'] as Map),
    );
    if (pending?.id != request.id) reply = null;
    pending = request;
  }

  Future<void> restore() => _run(() async {
    await _read();
    if (pending != null) {
      await _receive(gateway.collectionStatus(pending!.id));
    }
  });

  Future<void> start(CollectionRequest request) => _run(() async {
    await _read();
    if (pending != null || !request.amount.isPositive) {
      throw StateError('Resolve the pending collection first');
    }
    // Never call the network until the exact immutable request is durable.
    await storage.write(_key, jsonEncode({
      'branch': branch,
      'request': request.toJson(),
    }));
    pending = request;
    reply = null;
    if (!canUse()) throw StateError('Collection scope changed');
    await _receive(gateway.collectionPost(request));
  });

  Future<void> check() => _run(() async {
    await _read();
    final request = pending;
    if (request == null) throw StateError('No pending collection');
    await _receive(gateway.collectionStatus(request.id));
  });

  Future<void> retry(int currentSession) => _run(() async {
    await _read();
    final request = pending;
    if (request == null || request.session != currentSession || reply?.terminal == true) {
      throw StateError('Only retry the original open shift');
    }
    if (!canUse()) throw StateError('Collection scope changed');
    await _receive(gateway.collectionPost(request));
  });

  /// NOT_FOUND alone never allows a local discard. The server records an
  /// immutable cancellation tombstone or returns the actual posted receipt.
  Future<void> cancel() => _run(() async {
    await _read();
    final request = pending;
    if (request == null) throw StateError('No pending collection');
    await _receive(gateway.collectionCancel(request));
  });

  Future<void> acknowledge() => _run(() async {
    final confirmed = reply;
    await _read();
    if (pending == null || confirmed == null ||
        !confirmed.terminal || confirmed.id != pending!.id) {
      throw StateError('Collection outcome not confirmed');
    }
    await storage.delete(_key);
    pending = null;
    reply = null;
  });

  Future<void> _receive(Future<CollectionReply> response) async {
    reply = null;
    final result = await response;
    final request = pending!;
    if (!canUse() || result.id != request.id ||
        (result.terminal && (result.branch != branch || result.session != request.session))) {
      throw StateError('Unexpected collection outcome');
    }
    final receipt = result.receipt;
    if (receipt != null && (receipt.customer != request.customer ||
        receipt.account != request.account || receipt.amount != request.amount)) {
      throw StateError('Receipt does not match the stored request');
    }
    reply = result;
  }
}
