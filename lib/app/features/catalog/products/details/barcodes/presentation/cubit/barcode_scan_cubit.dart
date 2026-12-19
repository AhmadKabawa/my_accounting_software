import 'dart:collection';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/barcode_format.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/barcode_owner.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/repositories/product_barcodes_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcode_scan_keys.dart';

enum BarcodeScanMode { search, add }

sealed class BarcodeScanOutcome extends Equatable {
  const BarcodeScanOutcome();

  @override
  List<Object?> get props => [];
}

final class BarcodeFoundHere extends BarcodeScanOutcome {
  const BarcodeFoundHere(this.variantId, this.barcode, this.sku);
  final int variantId;
  final String barcode;
  final String sku;

  @override
  List<Object?> get props => [variantId, barcode, sku];
}

final class BarcodeFoundElsewhere extends BarcodeScanOutcome {
  const BarcodeFoundElsewhere(this.owner);
  final BarcodeOwner owner;

  @override
  List<Object?> get props => [
    owner.barcodeId,
    owner.productId,
    owner.variantId,
  ];
}

final class BarcodeNotFound extends BarcodeScanOutcome {
  const BarcodeNotFound();
}

final class BarcodeScanFailed extends BarcodeScanOutcome {
  const BarcodeScanFailed(this.messageKey);
  final AppKey messageKey;

  @override
  List<Object?> get props => [messageKey.key];
}

final class BarcodeAssigned extends BarcodeScanOutcome {
  const BarcodeAssigned(this.variantId, this.barcode);
  final int variantId;
  final String barcode;

  @override
  List<Object?> get props => [variantId, barcode];
}

final class BarcodeDuplicate extends BarcodeScanOutcome {
  const BarcodeDuplicate();
}

final class BarcodeInvalidCheckDigit extends BarcodeScanOutcome {
  const BarcodeInvalidCheckDigit();
}

final class BarcodeScanReadOnly extends BarcodeScanOutcome {
  const BarcodeScanReadOnly();
}

final class BarcodeScanSessionDone extends BarcodeScanOutcome {
  const BarcodeScanSessionDone();
}

sealed class BarcodeScanState extends Equatable {
  const BarcodeScanState();

  BarcodeScanMode get mode;
  int? get currentVariantId;
  bool get busy;
  BarcodeScanOutcome? get outcome;

  BarcodeScanReady copyWith({
    BarcodeScanMode? mode,
    int? currentVariantId,
    bool clearCurrentVariant = false,
    bool? busy,
    BarcodeScanOutcome? outcome,
    bool clearOutcome = false,
  });
}

final class BarcodeScanReady extends BarcodeScanState {
  const BarcodeScanReady({
    required this.mode,
    required this.currentVariantId,
    this.busy = false,
    this.outcome,
  });

  @override
  final BarcodeScanMode mode;
  @override
  final int? currentVariantId;
  @override
  final bool busy;
  @override
  final BarcodeScanOutcome? outcome;

  @override
  BarcodeScanReady copyWith({
    BarcodeScanMode? mode,
    int? currentVariantId,
    bool clearCurrentVariant = false,
    bool? busy,
    BarcodeScanOutcome? outcome,
    bool clearOutcome = false,
  }) => BarcodeScanReady(
    mode: mode ?? this.mode,
    currentVariantId: clearCurrentVariant
        ? null
        : currentVariantId ?? this.currentVariantId,
    busy: busy ?? this.busy,
    outcome: clearOutcome ? null : outcome ?? this.outcome,
  );

  @override
  List<Object?> get props => [mode, currentVariantId, busy, outcome];
}

class BarcodeScanCubit extends Cubit<BarcodeScanState> {
  BarcodeScanCubit({
    required ProductBarcodesSection section,
    required ProductBarcodesRepository repository,
    required bool canManage,
  }) : _section = section,
       _repository = repository,
       _canManage = canManage,
       super(
         BarcodeScanReady(
           mode: BarcodeScanMode.search,
           currentVariantId: _firstWithoutPrimary(section),
         ),
       );

  final ProductBarcodesSection _section;
  final ProductBarcodesRepository _repository;
  final bool _canManage;
  final Set<int> _skippedVariantIds = {};
  static const int maxQueuedScans = 20;
  final Queue<String> _pendingScans = Queue<String>();
  Future<void>? _drainFuture;

  String? get currentVariantSku {
    final id = state.currentVariantId;
    if (id == null) return null;
    for (final variant in _section.variants) {
      if (variant.id == id) return variant.sku;
    }
    return null;
  }

  static int? _firstWithoutPrimary(ProductBarcodesSection section) {
    for (final variant in section.activeVariants) {
      if (section.primaryOf(variant.id) == null) return variant.id;
    }
    return null;
  }

  void refreshInitialVariant() {
    if (_section.loading ||
        state.currentVariantId != null ||
        state.outcome != null) {
      return;
    }
    final next = _firstWithoutPrimary(_section);
    if (next != null) emit(state.copyWith(currentVariantId: next));
  }

  void setMode(BarcodeScanMode mode) {
    if (mode == BarcodeScanMode.add && !_canManage) return;
    _pendingScans.clear();
    if (mode == BarcodeScanMode.add && state.mode != BarcodeScanMode.add) {
      _skippedVariantIds.clear();
      final first = _firstWithoutPrimary(_section);
      emit(
        state.copyWith(
          mode: mode,
          currentVariantId: first,
          clearCurrentVariant: first == null,
          clearOutcome: true,
        ),
      );
      return;
    }
    emit(state.copyWith(mode: mode, clearOutcome: true));
  }

  void clearOutcome() => emit(state.copyWith(clearOutcome: true));

  Future<void> submit(ScanEvent event) async {
    final value = BarcodeFormat.normalize(event.value);
    if (isClosed || value.isEmpty) return;
    if (_pendingScans.length >= maxQueuedScans) return;
    _pendingScans.addLast(value);
    await _ensureScansDraining();
  }

  Future<void> _ensureScansDraining() async {
    while (!isClosed && _pendingScans.isNotEmpty) {
      final activeDrain = _drainFuture;
      if (activeDrain != null) {
        await activeDrain;
        continue;
      }
      final drain = _drainScans();
      _drainFuture = drain;
      try {
        await drain;
      } finally {
        if (identical(_drainFuture, drain)) _drainFuture = null;
      }
    }
  }

  Future<void> _drainScans() async {
    while (!isClosed && _pendingScans.isNotEmpty) {
      final value = _pendingScans.removeFirst();
      if (state.mode == BarcodeScanMode.add) {
        await _assign(value);
        continue;
      }

      final batch = <String>[value];
      while (!isClosed &&
          state.mode == BarcodeScanMode.search &&
          _pendingScans.isNotEmpty) {
        batch.add(_pendingScans.removeFirst());
      }

      final localResults = <String, BarcodeFoundHere>{};
      final remoteValues = <String>[];
      for (final barcode in batch) {
        final local = _section.entries.where(
          (entry) => entry.barcode == barcode,
        );
        if (local.isEmpty) {
          remoteValues.add(barcode);
        } else {
          final variantId = local.first.variantId;
          localResults[barcode] = BarcodeFoundHere(
            variantId,
            barcode,
            _skuForVariant(variantId),
          );
        }
      }

      if (remoteValues.isEmpty) {
        for (final barcode in batch) {
          emit(state.copyWith(outcome: localResults[barcode]));
        }
        continue;
      }

      emit(state.copyWith(busy: true, clearOutcome: true));
      final result = await _repository.findOwners(remoteValues);
      if (isClosed) return;
      if (state.mode != BarcodeScanMode.search) {
        emit(state.copyWith(busy: false, clearOutcome: true));
        continue;
      }
      result.fold(
        (failure) {
          for (final barcode in batch) {
            emit(
              state.copyWith(
                busy: false,
                outcome:
                    localResults[barcode] ??
                    BarcodeScanFailed(failure.messageKey),
              ),
            );
          }
        },
        (owners) {
          for (final barcode in batch) {
            final local = localResults[barcode];
            final owner = owners[barcode];
            emit(
              state.copyWith(
                busy: false,
                outcome:
                    local ??
                    (owner == null
                        ? const BarcodeNotFound()
                        : BarcodeFoundElsewhere(owner)),
              ),
            );
          }
        },
      );
    }
  }

  String _skuForVariant(int variantId) {
    for (final variant in _section.variants) {
      if (variant.id == variantId) return variant.sku;
    }
    return '';
  }

  Future<void> _assign(String value) async {
    if (!_canManage) {
      emit(state.copyWith(outcome: const BarcodeScanReadOnly()));
      return;
    }
    final variantId = state.currentVariantId;
    if (variantId == null) {
      emit(state.copyWith(outcome: const BarcodeScanSessionDone()));
      return;
    }
    final normalized = BarcodeFormat.normalize(value);
    final type = BarcodeFormat.detectType(normalized);
    if (!BarcodeFormat.hasValidCheckDigit(normalized, barcodeType: type)) {
      emit(state.copyWith(outcome: const BarcodeInvalidCheckDigit()));
      return;
    }
    if (_section.entries.any((entry) => entry.barcode == normalized)) {
      emit(state.copyWith(outcome: const BarcodeDuplicate()));
      return;
    }
    final hadInvalidFactoryDraft = _section.hasInvalidFactoryDraft;
    emit(state.copyWith(busy: true, clearOutcome: true));
    final added = await _section.addFactoryBarcodeWithPreflight(
      variantId: variantId,
      barcode: normalized,
      barcodeType: type,
    );
    if (isClosed) return;
    if (hadInvalidFactoryDraft) {
      _section.markInvalidFactoryDraft(true);
    }
    if (!added) {
      final owner = _section.lastDuplicateOwner;
      emit(
        state.copyWith(
          busy: false,
          outcome: _section.lastLookupFailed
              ? const BarcodeScanFailed(BarcodeScanKeys.scanFailed)
              : owner != null && owner.productId != _section.productId
              ? BarcodeFoundElsewhere(owner)
              : const BarcodeDuplicate(),
        ),
      );
      return;
    }
    final next = _nextWithoutPrimary();
    emit(
      state.copyWith(
        busy: false,
        currentVariantId: next,
        clearCurrentVariant: next == null,
        outcome: next == null
            ? const BarcodeScanSessionDone()
            : BarcodeAssigned(variantId, normalized),
      ),
    );
  }

  int? _nextWithoutPrimary({int? excluding}) {
    for (final variant in _section.activeVariants) {
      if (variant.id != excluding &&
          !_skippedVariantIds.contains(variant.id) &&
          _section.primaryOf(variant.id) == null) {
        return variant.id;
      }
    }
    return null;
  }

  void skip() {
    if (state.mode != BarcodeScanMode.add || state.busy) return;
    final current = state.currentVariantId;
    if (current != null) _skippedVariantIds.add(current);
    final next = _nextWithoutPrimary(excluding: current);
    emit(
      state.copyWith(
        currentVariantId: next,
        clearCurrentVariant: next == null,
        outcome: next == null ? const BarcodeScanSessionDone() : null,
        clearOutcome: next != null,
      ),
    );
  }
}
