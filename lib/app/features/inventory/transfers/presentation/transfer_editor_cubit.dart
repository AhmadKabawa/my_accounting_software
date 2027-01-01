import 'package:accounting_software/app/features/inventory/transfers/domain/transfer_failures.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../adjustments/domain/count_catalog.dart';
import '../data/transfer_repository.dart';
import '../domain/stock_transfer.dart';
import '../domain/transfer_draft.dart';
import 'transfer_keys.dart';

sealed class TransferEditorState extends Equatable {
  const TransferEditorState(this.revision);
  final int revision;
  @override
  List<Object?> get props => [revision];
}

final class TransferEditing extends TransferEditorState {
  const TransferEditing(super.revision);
}

final class TransferWorking extends TransferEditorState {
  const TransferWorking(super.revision);
}

class TransferEditorCubit extends Cubit<TransferEditorState> {
  TransferEditorCubit(
    this.repository,
    this.access,
    this.catalog,
    this.draft, {
    this.sellableDestinationOnly = false,
  }) : super(const TransferEditing(0));
  final TransferRepository repository;
  final AccessCubit access;
  final CountCatalog catalog;
  final TransferDraft draft;
  final bool sellableDestinationOnly;
  Iterable<AccessWarehouse> get destinations => scope.warehouses.where(
    (w) => w.id != draft.from && (!sellableDestinationOnly || w.isSellable),
  );

  TransferScope get scope =>
      TransferScope(access.state.isReady ? access.state.snapshot : null);
  bool get busy => state is TransferWorking;
  bool dirty = false, uncertain = false, loadingBalances = false;
  AppKey? failure, balanceFailure;
  Map<int, Decimal> balances = {};
  final invalid = <int>{};
  Future<void> _scanTail = Future.value();
  int _pending = 0;
  int _balanceRequest = 0;
  bool get scanning => _pending > 0;
  bool get canEdit =>
      scope.can(TransferScope.write) &&
      draft.from != null &&
      scope.operates(draft.from!);
  bool get canSave =>
      !busy &&
      !scanning &&
      !uncertain &&
      canEdit &&
      draft.valid &&
      invalid.isEmpty &&
      destinations.any((w) => w.id == draft.to);

  void _notify({bool? working, bool markDirty = false}) {
    if (isClosed) return;
    if (markDirty) dirty = true;
    final next = state.revision + 1;
    emit((working ?? busy) ? TransferWorking(next) : TransferEditing(next));
  }

  void clearDirty() {
    dirty = false;
    _notify();
  }

  void notes(String value) {
    draft.notes = value;
    _notify(markDirty: true);
  }

  void destination(int? id) {
    if (busy ||
        scanning ||
        (id != null && !destinations.any((w) => w.id == id)))
      return;
    draft.to = id;
    _notify(markDirty: true);
  }

  Future<void> source(int? id) async {
    if (sellableDestinationOnly ||
        busy ||
        scanning ||
        id == draft.from ||
        (id != null && !scope.operates(id)))
      return;
    draft.from = id;
    if (draft.to == id) draft.to = null;
    balances = {};
    balanceFailure = null;
    loadingBalances = false;
    _notify(markDirty: true);
    await loadBalances();
  }

  Future<void> loadBalances() async {
    final request = ++_balanceRequest;
    final id = draft.from;
    if (id == null || !canEdit) return;
    final before = scope.snapshot;
    loadingBalances = true;
    balanceFailure = null;
    _notify();
    final result = await repository.balances(id, scope);
    if (isClosed ||
        request != _balanceRequest ||
        draft.from != id ||
        before != scope.snapshot)
      return;
    loadingBalances = false;
    result.fold((f) {
      balanceFailure = f.messageKey;
      balances = {};
    }, (values) => balances = values);
    _notify();
  }

  void quantity(int id, String text) {
    if (busy || !canEdit) return;
    final value = Decimal.tryParse(text);
    if (value == null || !validQuantity(value) || value == Decimal.zero) {
      invalid.add(id);
    } else {
      invalid.remove(id);
      draft.setQuantity(id, value);
    }
    _notify(markDirty: true);
  }

  void matrix(Map<int, Decimal> values) {
    if (busy ||
        scanning ||
        !canEdit ||
        values.values.any((q) => !validQuantity(q)))
      return;
    for (final entry in values.entries) {
      draft.setQuantity(entry.key, entry.value);
      invalid.remove(entry.key);
    }
    _notify(markDirty: true);
  }

  void remove(int id) {
    if (busy || scanning || !canEdit) return;
    draft.quantities.remove(id);
    invalid.remove(id);
    _notify(markDirty: true);
  }

  void scan(String code) {
    if (busy || !canEdit) return;
    ++_pending;
    _notify();
    _scanTail = _scanTail
        .then((_) async {
          final before = scope.snapshot;
          final sender = draft.from;
          final result = await repository.catalogSource.barcode(code);
          if (isClosed || before != scope.snapshot || sender != draft.from)
            return;
          final scanned = result.fold<int?>((_) => null, (id) => id);
          if (scanned != null && sender != null) {
            final error = await catalog.hydrate(sender, [scanned]);
            if (isClosed || before != scope.snapshot || sender != draft.from) return;
            if (error != null) {
              failure = error.messageKey;
              return;
            }
          }
          result.fold((f) => failure = f.messageKey, (id) {
            if (id == null || catalog.variants[id]?.active != true) {
              failure = TransferKeys.unknownBarcode;
            } else {
              draft.scan(id);
              invalid.remove(id);
              failure = null;
              dirty = true;
            }
          });
        })
        .whenComplete(() {
          --_pending;
          _notify();
        });
  }

  Future<int?> save() async {
    if (!canSave) return null;
    final before = scope.snapshot;
    failure = null;
    _notify(working: true);
    try {
      final result = await repository.save(draft, scope);
      if (isClosed || before != scope.snapshot) return null;
      return result.fold(
        (f) {
          failure = f.messageKey;
          uncertain =
              f is TransferUncertain ||
              f.messageKey == TransferFailureKeys.versionConflict;
          return null;
        },
        (row) {
          dirty = false;
          return row['id'] as int;
        },
      );
    } finally {
      _notify(working: false);
    }
  }
}
