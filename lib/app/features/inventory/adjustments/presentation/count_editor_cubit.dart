import 'package:accounting_software/app/features/inventory/adjustments/domain/count_failures.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/count_repository.dart';
import '../domain/count_catalog.dart';
import '../domain/stock_adjustment.dart';
import 'count_keys.dart';

class CountEditorCubit extends Cubit<int> {
  CountEditorCubit(this.repository, this.access, this.catalog, this.draft)
    : super(0);
  final CountRepository repository;
  final AccessCubit access;
  final CountCatalog catalog;
  final CountDraft draft;
  CountScope get scope =>
      CountScope(access.state.isReady ? access.state.snapshot : null);
  bool busy = false,
      dirty = false,
      balancesReady = false,
      attemptedCost = false;
  int? highlighted;
  AppKey? failure;
  Map<int, Decimal> balances = {};
  String? baseCurrency;
  Future<void> _scanTail = Future.value();
  int _pendingScans = 0;
  bool get scanning => _pendingScans > 0;
  bool get canEdit =>
      draft.warehouse != null && scope.operates(draft.warehouse!);
  bool get canSave =>
      !busy && !scanning && canEdit && draft.valid && balancesReady;
  void changed({bool markDirty = true}) {
    if (isClosed) return;
    if (markDirty) dirty = true;
    emit(state + 1);
  }

  void setBusy(bool value) {
    busy = value;
    changed(markDirty: false);
  }

  void setFailure(AppKey? key) {
    failure = key;
    changed(markDirty: false);
  }

  void clearDirty() {
    dirty = false;
    changed(markDirty: false);
  }

  Future<bool> loadBalances({bool refresh = false, int? openingVariant}) async {
    final wh = draft.warehouse;
    if (wh == null || !scope.operates(wh)) return false;
    final snapshot = scope.snapshot;
    final r = await repository.balances(wh, scope);
    if (isClosed || draft.warehouse != wh || snapshot != scope.snapshot)
      return false;
    return r.fold(
      (f) {
        failure = f.messageKey;
        balancesReady = false;
        changed(markDirty: false);
        return false;
      },
      (data) {
        balances = data;
        balancesReady = true;
        if (openingVariant != null) {
          if (catalog.variants[openingVariant]?.active == true) {
            addVariant(openingVariant);
            highlighted = openingVariant;
          } else {
            failure = CountKeys.unknownBarcode;
          }
        }
        if (refresh)
          for (final line in draft.lines.values) {
            line.refresh(data[line.variantId] ?? Decimal.zero);
          }
        changed(markDirty: refresh);
        return true;
      },
    );
  }

  Future<void> setWarehouse(int? id) async {
    if (busy || scanning || draft.warehouse == id) return;
    if (id != null && !scope.operates(id)) return;
    draft.warehouse = id;
    draft.lines.clear();
    balancesReady = false;
    balances = {};
    highlighted = null;
    changed();
    if (id != null) {
      setBusy(true);
      await loadBalances();
      if (!isClosed) setBusy(false);
    }
  }

  CountLine addVariant(int id) => draft.lines.putIfAbsent(
    id,
    () => CountLine(variantId: id, expected: balances[id] ?? Decimal.zero),
  );
  Future<void> category(int id) async {
    if (!canEdit || !balancesReady || busy || scanning) return;
    final wh = draft.warehouse!;
    final snapshot = scope.snapshot;
    setBusy(true);
    final error = await catalog.hydrate(wh, balances.keys);
    if (isClosed) return;
    setBusy(false);
    if (snapshot != scope.snapshot || wh != draft.warehouse || !canEdit) return;
    if (error != null) {
      setFailure(error.messageKey);
      return;
    }
    final products = catalog.categoryProducts[id] ?? {};
    for (final variant in catalog.variants.values) {
      if (variant.active &&
          products.contains(variant.product) &&
          balances.containsKey(variant.id))
        addVariant(variant.id);
    }
    changed();
  }

  void scan(String value) {
    if (busy || !canEdit || !balancesReady) return;
    ++_pendingScans;
    changed(markDirty: false);
    _scanTail = _scanTail
        .then((_) async {
          if (isClosed) return;
          final wh = draft.warehouse;
          final snapshot = scope.snapshot;
          final result = await repository.barcode(value);
          if (isClosed || snapshot != scope.snapshot || wh != draft.warehouse)
            return;
          final scanned = result.fold<int?>((_) => null, (id) => id);
          if (scanned != null && wh != null) {
            final error = await catalog.hydrate(wh, [scanned]);
            if (isClosed || snapshot != scope.snapshot || wh != draft.warehouse) return;
            if (error != null) {
              failure = error.messageKey;
              return;
            }
          }
          result.fold((f) => failure = f.messageKey, (id) {
            final variant = catalog.variants[id];
            if (id == null || variant == null || !variant.active) {
              failure = CountKeys.unknownBarcode;
              return;
            }
            addVariant(id).scan();
            highlighted = id;
            failure = null;
            dirty = true;
          });
        })
        .whenComplete(() {
          _pendingScans--;
          changed(markDirty: false);
        });
  }

  /// Save once, adopt the server identity before any posting attempt, and
  /// report changed snapshots rather than silently posting against new stock.
  Future<bool> save({required bool postAfter}) async {
    if (!canEdit || !draft.valid || scanning || !balancesReady) return false;
    final snapshot = scope.snapshot;
    failure = null;
    final result = await repository.save(draft, scope);
    if (isClosed || snapshot != scope.snapshot) return false;
    final error = result.fold<Failure?>((f) => f, (_) => null);
    if (error != null) {
      failure = error.messageKey;
      // A lost successful post reply may leave a locked draft on retry.
      if (draft.id != null) {
        final saved = await repository.detail(draft.id!, scope);
        if (isClosed || snapshot != scope.snapshot) return false;
        final row = saved.fold<StockAdjustment?>((_) => null, (a) => a);
        if (row?.status == 'POSTED') {
          dirty = false;
          return true;
        }
      }
      return false;
    }
    final row = result.getOrElse(() => <String, dynamic>{});
    draft.id = row['id'] as int;
    draft.number = row['adjustment_number'] as String;
    draft.version = row['updated_at'] as String;
    var changedStock = false;
    final returned = (row['items'] as List)
        .map((j) => CountLine.fromJson(Map<String, dynamic>.from(j as Map)))
        .toList();
    // A replay of an earlier request can return a different saved snapshot.
    final counted = draft.lines.values.where((l) => l.counted != null).toList();
    final matches =
        returned.length == counted.length &&
        returned.every((l) {
          final local = draft.lines[l.variantId];
          return local?.counted == l.counted &&
              local?.notes.trim() == l.notes.trim();
        });
    if (!matches) {
      failure = CountFailureKeys.versionConflict;
      dirty = true;
      return false;
    }
    draft.lines.removeWhere((_, l) => l.counted == null);
    for (final l in returned) {
      final local = draft.lines[l.variantId]!;
      if (local.expected != l.expected) {
        changedStock = true;
        local.refresh(l.expected);
      }
    }
    dirty = false;
    if (changedStock) {
      failure = CountFailureKeys.stockChanged;
      return false;
    }
    if (!postAfter) return true;
    if (!draft.canPost) {
      failure = CountKeys.noDifference;
      return false;
    }
    final posted = await repository.post(draft.id!, draft.warehouse!, scope);
    if (isClosed || snapshot != scope.snapshot) return false;
    final postError = posted.fold<Failure?>((f) => f, (_) => null);
    if (postError == null) return true;
    failure = postError.messageKey;
    if (postError is CountStockChanged) {
      await loadBalances(refresh: true);
      if (!isClosed) failure = CountFailureKeys.stockChanged;
    } else if (postError is CountMissingCost) {
      attemptedCost = true;
      draft.lines[postError.variant]?.missingCost = true;
      if (scope.canCosts) {
        final currencies = await repository.all('currencies', {
          'select': 'code',
          'is_base': 'eq.true',
          'order': 'id.asc',
        });
        if (isClosed || snapshot != scope.snapshot) return false;
        baseCurrency = currencies.fold(
          (_) => null,
          (rows) => rows.firstOrNull?['code'] as String?,
        );
      }
    }
    return false;
  }
}
