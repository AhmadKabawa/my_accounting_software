import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_bulk_operation_result.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_row_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/core/storage/storage_service.dart';
import 'package:accounting_software/app/core/storage/storage_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_snapshot_store.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/domain/product_sku_generator.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_result.dart';
import '../../domain/product_variant_record.dart';
import '../../domain/variant_unit_record.dart';
import '../../domain/variant_unit_policy.dart';
import '../../domain/variants_repository.dart';
import '../localization/variants_keys.dart';
import 'variant_draft.dart';
import '../../domain/variant_inheritance_copy.dart';
import 'variants_section_state.dart';

class VariantsSectionCubit extends Cubit<VariantsSectionState>
    implements ProductSection, ProductDetailsVariantActions {
  VariantsSectionCubit({
    required int productId,
    required VariantsRepository repository,
    required ProductDetailsScope scope,
    required ProductPreviewSnapshotStore previewSnapshots,
    StorageService? storage,
    VariantUnitPolicy? unitPolicy,
  }) : _productId = productId,
       _repository = repository,
       _scope = scope,
       _snapshots = previewSnapshots,
       _storage = storage,
       _unitPolicy = unitPolicy ?? const OptionalVariantUnitPolicy(),
       super(const VariantsSectionState()) {
    _syncIdentity(_snapshots.latest<IdentityPreviewSlice>());
    _syncColors(_snapshots.latest<ColorsPreviewSlice>());
    _syncSizes(_snapshots.latest<SizesPreviewSlice>());
    _previewSubscription = _snapshots.stream.listen(_onPreviewSlice);
    _eventsSubscription = _scope.events?.stream.listen(_onEvent);
  }

  final int _productId;
  int get productId => _productId;
  final VariantsRepository _repository;
  final ProductDetailsScope _scope;
  final ProductPreviewSnapshotStore _snapshots;
  final StorageService? _storage;
  final VariantUnitPolicy _unitPolicy;
  int? _productTypeId;
  StreamSubscription<ProductPreviewSlice>? _previewSubscription;
  StreamSubscription<ProductDetailsEvent>? _eventsSubscription;
  List<VariantDraft> _baseline = const [];
  List<VariantDraft>? _submittedRows;
  int _nextTempId = 0;
  Map<String, String> _reservedSkusBySelection = {};

  bool canEditVariantName(String rowKey) {
    final row = _findRow(rowKey);
    if (row == null || _scope.readOnly) return false;
    return !row.isProtected ||
        (_findBaseline(rowKey)?.variantName.trim().isEmpty ?? false);
  }

  bool canFillVariantUnit(String rowKey) {
    final row = _findRow(rowKey);
    if (row == null || _scope.readOnly) return false;
    return !row.isProtected || _findBaseline(rowKey)?.unitId == null;
  }

  @override
  ProductSectionKey get sectionKey => ProductSectionKey.variants;
  @override
  bool get isDirty => !_sameRows(state.rows, _baseline);

  bool hasChangesSince(List<VariantDraft> snapshot) =>
      !_sameRows(state.rows, snapshot);

  void discardChangesSince(List<VariantDraft> snapshot) =>
      _mutate(List<VariantDraft>.unmodifiable(snapshot));
  @override
  int get dirtyChanges {
    var count = 0;
    for (final row in state.rows) {
      if (_findBaseline(row.key) != row) count++;
    }
    count += _baseline
        .where((row) => !_containsKey(state.rows, row.key))
        .length;
    return count;
  }

  Future<void> load() async {
    emit(
      state.copyWith(status: VariantsLoadStatus.loading, clearFailure: true),
    );
    final result = await _repository.load(_productId);
    final optionsResult = await _repository.loadOptions(_productId);
    // Units are an optional lookup: a failure leaves the list empty instead of
    // blocking the variants editor.
    final unitsResult = await _repository.loadUnits();
    int? storedUnitId;
    try {
      storedUnitId = await _storage?.read<int>(StorageKeys.cat02VariantNewUnit);
    } catch (_) {
      // A local preference failure must not block editing the product.
    }
    if (isClosed) return;
    final units = unitsResult.fold(
      (_) => const <VariantUnitRecord>[],
      (items) => List<VariantUnitRecord>.unmodifiable(items),
    );
    result.fold(
      (failure) => emit(
        state.copyWith(status: VariantsLoadStatus.error, failure: failure),
      ),
      (records) => optionsResult.fold(
        (failure) => emit(
          state.copyWith(status: VariantsLoadStatus.error, failure: failure),
        ),
        (options) {
          final rows = records.map(_fromRecord).toList(growable: false);
          _baseline = List.unmodifiable(rows);
          _productTypeId = options.productTypeId;
          final preferredUnitId = storedUnitId ?? state.selectedUnitId;
          final selectedUnitId = units.any((unit) => unit.id == preferredUnitId)
              ? preferredUnitId
              : null;
          emit(
            state.copyWith(
              status: VariantsLoadStatus.ready,
              rows: List.unmodifiable(rows),
              units: units,
              modelCode: options.modelCode,
              requiresVariantOptionValues: options.requiresVariantOptionValues,
              colors: [
                for (final color in options.colors)
                  VariantColorOption(
                    key: 'id:${color.id}',
                    id: color.id,
                    name: color.name,
                    skuCode: color.skuCode,
                  ),
              ],
              sizes: [
                for (final size in options.sizes)
                  VariantSizeOption(
                    id: size.id,
                    name: size.name,
                    code: size.code,
                    sortOrder: size.sortOrder,
                  ),
              ],
              selectedUnitId: selectedUnitId,
              clearSelectedUnit: selectedUnitId == null,
              clearFailure: true,
            ),
          );
          // The database is the direct-open baseline. The latest draft slices
          // then override it, including an intentionally empty selection.
          _syncIdentity(_snapshots.latest<IdentityPreviewSlice>());
          _syncColors(_snapshots.latest<ColorsPreviewSlice>());
          _syncSizes(_snapshots.latest<SizesPreviewSlice>());
          _publish();
        },
      ),
    );
  }

  VariantDraft _fromRecord(ProductVariantRecord record) => VariantDraft(
    id: record.id,
    productColorId: record.productColorId,
    sizeId: record.sizeId,
    unitId: record.unitId,
    variantName: record.variantName ?? '',
    isVariantNameManual:
        record.variantName?.trim().isNotEmpty == true &&
        record.variantNameSource != 'generated',
    sku: record.sku,
    // B-57 has no persisted override flag. Preserve loaded SKU values.
    isSkuManual: true,
    isProtected: record.isProtected,
    isActive: record.isActive,
    isDefault: record.isDefault,
  );

  void _onPreviewSlice(ProductPreviewSlice slice) {
    if (slice is IdentityPreviewSlice) {
      _syncIdentity(slice);
    } else if (slice is ColorsPreviewSlice) {
      _syncColors(slice);
    } else if (slice is SizesPreviewSlice) {
      _syncSizes(slice);
    }
  }

  void _syncIdentity(IdentityPreviewSlice? slice) {
    final value = slice?.values['model_code'];
    if (value is String) setModelCode(value);
    final productTypeId = _asInt(slice?.values['product_type_id']);
    if (productTypeId != null) _productTypeId = productTypeId;
  }

  void _syncColors(ColorsPreviewSlice? slice) {
    if (slice == null) return;
    final options = <VariantColorOption>[];
    for (final color in slice.values) {
      final name = color['name'];
      final id = _asInt(color['id']);
      final tempId = color['temp_id'] is String
          ? color['temp_id'] as String
          : null;
      if (name is! String) continue;
      final rawKey = color['key'];
      final key = rawKey is String
          ? rawKey
          : id != null
          ? 'id:$id'
          : tempId == null
          ? null
          : 'temp:$tempId';
      if (key == null) continue;
      final componentCodes = <({String code, num percentage, int order})>[];
      final parts = color['parts'];
      if (parts is List) {
        for (final part in parts) {
          if (part is! Map) continue;
          final components = part['components'];
          if (components is! List) continue;
          for (final component in components) {
            if (component is! Map) continue;
            final code = component['code'];
            if (code is! String || code.trim().isEmpty) continue;
            componentCodes.add((
              code: code,
              percentage: _asNum(component['percentage']),
              order: _asInt(component['sort_order']) ?? 0,
            ));
          }
        }
      }
      componentCodes.sort((left, right) {
        final percentage = right.percentage.compareTo(left.percentage);
        return percentage != 0 ? percentage : left.order.compareTo(right.order);
      });
      final skuCode = componentCodes.isEmpty
          ? null
          : componentCodes.take(3).map((component) => component.code).join('*');
      options.add(
        VariantColorOption(
          key: key,
          name: name,
          id: id,
          tempId: tempId,
          skuCode: skuCode,
        ),
      );
    }
    final selected = state.selectedColorKey;
    // Keep draft rows when an upstream color is removed. Validation below
    // reports the stale reference instead of silently deleting user work.
    emit(
      state.copyWith(
        colors: List.unmodifiable(options),
        clearSelectedColor:
            selected != null &&
            !options.any((option) => option.key == selected),
      ),
    );
    _refreshGeneratedSkus();
  }

  void _syncSizes(SizesPreviewSlice? slice) {
    if (slice == null) return;
    final options = <VariantSizeOption>[];
    for (final size in slice.values) {
      final id = _asInt(size['size_id']);
      final name = size['name'];
      if (id == null || name is! String) continue;
      options.add(
        VariantSizeOption(
          id: id,
          name: name,
          code: size['code'] is String ? size['code'] as String : null,
          sortOrder: _asInt(size['sort_order']) ?? 0,
        ),
      );
    }
    final selected = state.selectedSizeId;
    // Keep draft rows when an upstream size is removed. Validation reports
    // the stale reference and the user explicitly removes or repairs the row.
    emit(
      state.copyWith(
        sizes: List.unmodifiable(options),
        clearSelectedSize:
            selected != null && !options.any((option) => option.id == selected),
      ),
    );
    _refreshGeneratedSkus();
  }

  void setModelCode(String value) {
    if (value == state.modelCode) return;
    emit(state.copyWith(modelCode: value));
    _refreshGeneratedSkus();
  }

  void selectColorForNew(String? key) {
    if (_scope.readOnly) return;
    emit(
      state.copyWith(selectedColorKey: key, clearSelectedColor: key == null),
    );
  }

  void selectSizeForNew(int? id) {
    if (_scope.readOnly) return;
    emit(state.copyWith(selectedSizeId: id, clearSelectedSize: id == null));
  }

  /// Unit applied to variants added next; chosen once and kept between adds.
  void selectUnitForNew(int? id) {
    if (_scope.readOnly) return;
    emit(state.copyWith(selectedUnitId: id, clearSelectedUnit: id == null));
    unawaited(_persistSelectedUnit(id));
  }

  Future<void> _persistSelectedUnit(int? id) async {
    try {
      if (id == null) {
        await _storage?.delete(StorageKeys.cat02VariantNewUnit);
      } else {
        await _storage?.write<int>(StorageKeys.cat02VariantNewUnit, id);
      }
    } catch (_) {
      // Local preference storage is best-effort only.
    }
  }

  bool addSelectedVariant() {
    if (_scope.readOnly ||
        state.status != VariantsLoadStatus.ready ||
        state.requiresVariantOptionValues)
      return false;
    final colorMatches = state.colors.where(
      (option) => option.key == state.selectedColorKey,
    );
    final sizeMatches = state.sizes.where(
      (option) => option.id == state.selectedSizeId,
    );
    final color = colorMatches.isEmpty ? null : colorMatches.first;
    final size = sizeMatches.isEmpty ? null : sizeMatches.first;
    final colorId = color?.id;
    final colorTempId = colorId == null ? color?.tempId : null;
    final existing = state.rows.where((row) {
      final sameColor = colorId != null
          ? row.productColorId == colorId ||
                (color?.tempId != null &&
                    row.productColorTempId == color?.tempId)
          : row.productColorId == null && row.productColorTempId == colorTempId;
      return sameColor && row.sizeId == size?.id;
    });
    if (existing.isNotEmpty) {
      final match = existing.first;
      if (!match.isActive && match.isPersisted) {
        toggleActive(match.key);
        return true;
      }
      return false;
    }
    final tempId = _productId.toString() + '-' + (++_nextTempId).toString();
    final row = VariantDraft(
      tempId: tempId,
      productColorId: color?.id,
      productColorTempId: color?.id == null ? color?.tempId : null,
      sizeId: size?.id,
      unitId: state.selectedUnitId,
      variantName: _generateVariantName(color, size),
      sku: _uniqueSku(_generateSku(color, size)),
    );
    _mutate([...state.rows, row]);
    return true;
  }

  /// Atomically reserves generated SKU candidates before applying a matrix.
  /// A failed reservation leaves the draft untouched and can be retried.
  Future<bool> preflightAndSyncMatrixSelection(
    List<({String? colorKey, int? sizeId, String sku})> selections, {
    Map<VariantCombination, VariantInheritanceCopy>? inheritance,
  }) async {
    if (_scope.readOnly ||
        state.status != VariantsLoadStatus.ready ||
        state.requiresVariantOptionValues)
      return false;

    final candidates = <String>[];
    final reservationKeys = <String>[];
    final seenKeys = <String>{};
    for (final selection in selections) {
      if (selection.sku.trim().isNotEmpty) continue;
      final key = _selectionKey(selection.colorKey, selection.sizeId);
      if (!seenKeys.add(key)) continue;

      final colorMatches = state.colors.where(
        (item) => item.key == selection.colorKey,
      );
      final color = colorMatches.isEmpty ? null : colorMatches.first;
      if (selection.colorKey == null
          ? state.colors.isNotEmpty
          : color == null) {
        continue;
      }
      if (selection.sizeId == null
          ? state.sizes.isNotEmpty
          : !state.sizes.any((item) => item.id == selection.sizeId)) {
        continue;
      }
      if (_hasCombination(color, selection.sizeId)) continue;

      candidates.add(_generateSku(color, _sizeFor(selection.sizeId)));
      reservationKeys.add(key);
    }

    if (candidates.isEmpty) {
      _reservedSkusBySelection.clear();
      syncMatrixSelection(selections, inheritance: inheritance);
      return true;
    }

    final result = await _repository.reserveVariantSkus(candidates);
    if (isClosed) return false;
    return result.fold((_) => false, (reserved) {
      if (reserved.length != reservationKeys.length) return false;
      _reservedSkusBySelection = Map<String, String>.fromIterables(
        reservationKeys,
        reserved,
      );
      syncMatrixSelection(selections, inheritance: inheritance);
      _reservedSkusBySelection.clear();
      return true;
    });
  }

  String _selectionKey(String? colorKey, int? sizeId) =>
      '${colorKey ?? 'null'}:${sizeId ?? 'null'}';

  bool _hasCombination(VariantColorOption? color, int? sizeId) {
    final colorId = color?.id;
    final colorTempId = colorId == null ? color?.tempId : null;
    return state.rows.any((row) {
      final sameColor = colorId != null
          ? row.productColorId == colorId ||
                (color?.tempId != null &&
                    row.productColorTempId == color?.tempId)
          : row.productColorId == null && row.productColorTempId == colorTempId;
      return sameColor && row.sizeId == sizeId;
    });
  }

  /// Reconciles selected axis combinations with the local draft rows.
  /// Persisted variants remain protected except for reactivation.
  void syncMatrixSelection(
    List<({String? colorKey, int? sizeId, String sku})> selections, {
    Map<VariantCombination, VariantInheritanceCopy>? inheritance,
  }) {
    if (_scope.readOnly ||
        state.status != VariantsLoadStatus.ready ||
        state.requiresVariantOptionValues)
      return;
    final next = <VariantDraft>[
      for (final row in state.rows)
        if (row.isProtected) row,
    ];
    for (final selection in selections) {
      final inherited =
          inheritance?[(
            colorKey: selection.colorKey,
            sizeId: selection.sizeId,
          )];
      final colorMatches = state.colors.where(
        (option) => option.key == selection.colorKey,
      );
      final color = colorMatches.isEmpty ? null : colorMatches.first;
      if (selection.colorKey == null
          ? state.colors.isNotEmpty
          : color == null) {
        continue;
      }
      if (selection.sizeId == null
          ? state.sizes.isNotEmpty
          : !state.sizes.any((option) => option.id == selection.sizeId)) {
        continue;
      }
      final colorId = color?.id;
      final colorTempId = colorId == null ? color?.tempId : null;
      bool sameCombination(VariantDraft row) {
        final sameColor = colorId != null
            ? row.productColorId == colorId ||
                  (color?.tempId != null &&
                      row.productColorTempId == color?.tempId)
            : row.productColorId == null &&
                  row.productColorTempId == colorTempId;
        return sameColor && row.sizeId == selection.sizeId;
      }

      final protectedIndex = next.indexWhere(
        (row) => row.isProtected && sameCombination(row),
      );
      if (protectedIndex >= 0) {
        if (!next[protectedIndex].isActive) {
          next[protectedIndex] = next[protectedIndex].copyWith(isActive: true);
        }
        continue;
      }
      bool matches(VariantDraft row) =>
          !row.isProtected && sameCombination(row);

      final existingIndex = next.indexWhere(matches);
      final previous = existingIndex >= 0
          ? next[existingIndex]
          : state.rows.where(matches).isEmpty
          ? null
          : state.rows.where(matches).first;
      final generated = _generateSku(color, _sizeFor(selection.sizeId));
      final enteredSku = selection.sku.trim();
      final reservedSku = _reservedSkusBySelection.remove(
        _selectionKey(selection.colorKey, selection.sizeId),
      );
      final sku = enteredSku.isNotEmpty
          ? enteredSku
          : previous?.sku ??
                reservedSku ??
                ProductSkuGenerator.unique(
                  generated,
                  next
                      .where((row) => row.key != previous?.key)
                      .map((row) => row.sku),
                );
      final isManual = enteredSku.isNotEmpty
          ? enteredSku != generated
          : previous?.isSkuManual ?? false;
      if (previous != null) {
        final updated = previous.copyWith(
          inheritance: previous.isPersisted ? null : inherited,
          clearInheritance:
              previous.isPersisted ||
              (inheritance != null && inherited == null),
          sku: sku,
          isSkuManual: isManual,
          variantName: previous.isVariantNameManual
              ? previous.variantName
              : _generateVariantName(color, _sizeFor(selection.sizeId)),
        );
        if (existingIndex >= 0) {
          next[existingIndex] = updated;
        } else {
          next.add(updated);
        }
      } else {
        final tempId = _productId.toString() + '-' + (++_nextTempId).toString();
        next.add(
          VariantDraft(
            tempId: tempId,
            productColorId: colorId,
            productColorTempId: colorTempId,
            sizeId: selection.sizeId,
            unitId: state.selectedUnitId,
            variantName: _generateVariantName(
              color,
              _sizeFor(selection.sizeId),
            ),
            sku: sku,
            isSkuManual: isManual,
            inheritance: inherited,
          ),
        );
      }
    }
    if (!_sameRows(next, state.rows)) _mutate(next);
  }

  void updateColor(String rowKey, String? colorKey) {
    final row = _findRow(rowKey);
    if (row == null || row.isProtected || _scope.readOnly) return;
    final matches = state.colors.where((option) => option.key == colorKey);
    final color = matches.isEmpty ? null : matches.first;
    final next = row.copyWith(
      productColorId: color?.id,
      clearProductColorId: color == null,
      productColorTempId: color?.id == null ? color?.tempId : null,
      clearProductColorTempId: color == null || color.id != null,
      clearInheritance: true,
    );
    _replace(rowKey, _withGeneratedSku(next));
  }

  /// Renames one product-owned color and refreshes only generated variant names.
  /// Saved SKU/barcode/price/identity fields are intentionally untouched.
  AppKey? renameColor(String colorKey, String newName, {String? newSwatch}) {
    if (_scope.readOnly) return ProductVariantsKeys.staleColorReference;
    final colorIndex = state.colors.indexWhere((item) => item.key == colorKey);
    if (colorIndex < 0) return ProductVariantsKeys.staleColorReference;
    final owner = _scope.section(ProductSectionKey.colors);
    final ProductDetailsColorManager? colorManager =
        owner is ProductDetailsColorManager
        ? owner as ProductDetailsColorManager
        : null;
    if (colorManager == null) {
      return ProductVariantsKeys.staleColorReference;
    }
    final validation = colorManager.renameColor(
      colorKey,
      newName,
      newSwatch: newSwatch,
    );
    if (validation != null) return validation;

    final previous = state.colors[colorIndex];
    final renamed = VariantColorOption(
      key: previous.key,
      id: previous.id,
      tempId: previous.tempId,
      name: newName.trim(),
      skuCode: previous.skuCode,
    );
    final colors = [...state.colors]..[colorIndex] = renamed;
    // Update the color option list first so generated SKU calculation keeps
    // the same stable color ordinal as before the display-name change.
    emit(state.copyWith(colors: List.unmodifiable(colors)));
    final rows = [
      for (final row in state.rows)
        if ((row.productColorId != null && row.productColorId == renamed.id) ||
            (row.productColorTempId != null &&
                row.productColorTempId == renamed.tempId))
          row.copyWith(
            variantName: row.isVariantNameManual
                ? row.variantName
                : _generateVariantName(renamed, _sizeFor(row.sizeId)),
            sku: row.isPersisted || row.isSkuManual
                ? row.sku
                : _uniqueSku(
                    _generateSku(renamed, _sizeFor(row.sizeId)),
                    excludingKey: row.key,
                  ),
          )
        else
          row,
    ];
    _mutate(rows);
    return null;
  }

  void updateSize(String rowKey, int? sizeId) {
    final row = _findRow(rowKey);
    if (row == null || row.isProtected || _scope.readOnly) return;
    _replace(
      rowKey,
      _withGeneratedSku(
        row.copyWith(
          sizeId: sizeId,
          clearSizeId: sizeId == null,
          clearInheritance: true,
        ),
      ),
    );
  }

  void updateUnit(String rowKey, int? unitId) {
    final row = _findRow(rowKey);
    if (row == null || _scope.readOnly) return;
    if (row.isProtected && _findBaseline(rowKey)?.unitId != null) return;
    _replace(rowKey, row.copyWith(unitId: unitId, clearUnitId: unitId == null));
  }

  void updateVariantName(String rowKey, String value) {
    final row = _findRow(rowKey);
    if (row == null || _scope.readOnly) return;
    final baseline = _findBaseline(rowKey);
    if (row.isProtected && baseline?.variantName.trim().isNotEmpty == true)
      return;
    final trimmed = value.trim();
    final generated = _generateVariantName(
      _colorForRow(row),
      _sizeFor(row.sizeId),
    );
    _replace(
      rowKey,
      row.copyWith(
        variantName: trimmed.isEmpty ? generated : trimmed,
        isVariantNameManual: trimmed.isNotEmpty && trimmed != generated,
      ),
    );
  }

  void updateSku(String rowKey, String value) {
    final row = _findRow(rowKey);
    if (row == null || row.isProtected || _scope.readOnly) return;
    final trimmed = value.trim();
    final generated = _generateSku(_colorForRow(row), _sizeFor(row.sizeId));
    _replace(
      rowKey,
      row.copyWith(
        sku: trimmed.isEmpty
            ? _uniqueSku(generated, excludingKey: row.key)
            : trimmed,
        isSkuManual: trimmed.isNotEmpty && trimmed != generated,
      ),
    );
  }

  /// Saved SKU changes require an explicit UI confirmation and remain subject
  /// to the database-wide unique constraint during B-57.
  void updatePersistedSku(
    String rowKey,
    String value, {
    required bool confirmed,
  }) {
    final row = _findRow(rowKey);
    final trimmed = value.trim();
    if (!confirmed ||
        row == null ||
        !row.isPersisted ||
        _scope.readOnly ||
        trimmed.isEmpty) {
      return;
    }
    _replace(rowKey, row.copyWith(sku: trimmed, isSkuManual: true));
  }

  void setDefault(String rowKey, bool value) {
    final row = _findRow(rowKey);
    if (row == null || _scope.readOnly || (value && !row.isActive)) return;
    if (value) {
      _mutate([
        for (final current in state.rows)
          current.copyWith(isDefault: current.key == rowKey),
      ]);
    } else {
      _replace(rowKey, row.copyWith(isDefault: false));
    }
  }

  SalesUnitsBulkOperationResult setActiveRows(
    Set<String> rowKeys,
    bool active,
  ) {
    final skipped = <AppKey, int>{};
    final next = [...state.rows];
    var executed = 0;
    for (final rawKey in rowKeys) {
      final parsed = SalesUnitsRowKey.tryParse(rawKey);
      if (parsed == null) {
        skipped.update(
          SalesUnitsKeys.bulkSkipInvalidKey,
          (count) => count + 1,
          ifAbsent: () => 1,
        );
        continue;
      }
      final rowKey = parsed.value;
      final index = next.indexWhere((row) => row.key == rowKey);
      if (index < 0) {
        skipped.update(
          SalesUnitsKeys.bulkSkipMissingRow,
          (count) => count + 1,
          ifAbsent: () => 1,
        );
        continue;
      }
      final row = next[index];
      if (row.isActive == active) {
        skipped.update(
          SalesUnitsKeys.bulkSkipAlreadyInState,
          (count) => count + 1,
          ifAbsent: () => 1,
        );
        continue;
      }
      if (row.isProtected && !active) {
        skipped.update(
          SalesUnitsKeys.bulkSkipProtected,
          (count) => count + 1,
          ifAbsent: () => 1,
        );
        continue;
      }
      next[index] = row.copyWith(
        isActive: active,
        isDefault: active ? row.isDefault : false,
      );
      executed++;
    }
    if (executed > 0) _mutate(next);
    return SalesUnitsBulkOperationResult(
      executedCount: executed,
      skippedByReason: Map.unmodifiable(skipped),
    );
  }

  SalesUnitsBulkOperationResult setColorRows(
    Set<String> rowKeys,
    String? colorKey,
  ) {
    if (_scope.readOnly) {
      return SalesUnitsBulkOperationResult(
        executedCount: 0,
        skippedByReason: rowKeys.isEmpty
            ? const {}
            : {SalesUnitsKeys.bulkSkipOperationFailed: rowKeys.length},
      );
    }
    final skipped = <AppKey, int>{};
    final colorMatches = state.colors.where((item) => item.key == colorKey);
    final color = colorMatches.isEmpty ? null : colorMatches.first;
    if (colorKey != null && color == null) {
      if (rowKeys.isNotEmpty)
        skipped[SalesUnitsKeys.bulkSkipOperationFailed] = rowKeys.length;
      return SalesUnitsBulkOperationResult(
        executedCount: 0,
        skippedByReason: Map.unmodifiable(skipped),
      );
    }
    final next = [...state.rows];
    var executed = 0;
    for (final rawKey in rowKeys) {
      final parsed = SalesUnitsRowKey.tryParse(rawKey);
      if (parsed == null) {
        skipped.update(
          SalesUnitsKeys.bulkSkipInvalidKey,
          (count) => count + 1,
          ifAbsent: () => 1,
        );
        continue;
      }
      final index = next.indexWhere((row) => row.key == parsed.value);
      if (index < 0) {
        skipped.update(
          SalesUnitsKeys.bulkSkipMissingRow,
          (count) => count + 1,
          ifAbsent: () => 1,
        );
        continue;
      }
      final row = next[index];
      if (row.isProtected) {
        skipped.update(
          SalesUnitsKeys.bulkSkipProtected,
          (count) => count + 1,
          ifAbsent: () => 1,
        );
        continue;
      }
      if (row.productColorId == color?.id &&
          row.productColorTempId ==
              (color?.id == null ? color?.tempId : null)) {
        skipped.update(
          SalesUnitsKeys.bulkSkipAlreadyInState,
          (count) => count + 1,
          ifAbsent: () => 1,
        );
        continue;
      }
      next[index] = _withGeneratedSku(
        row.copyWith(
          productColorId: color?.id,
          clearProductColorId: color == null,
          productColorTempId: color?.id == null ? color?.tempId : null,
          clearProductColorTempId: color == null || color.id != null,
        ),
      );
      executed++;
    }
    if (executed > 0) _mutate(next);
    return SalesUnitsBulkOperationResult(
      executedCount: executed,
      skippedByReason: Map.unmodifiable(skipped),
    );
  }

  SalesUnitsBulkOperationResult setSizeRows(Set<String> rowKeys, int? sizeId) {
    if (_scope.readOnly) {
      return SalesUnitsBulkOperationResult(
        executedCount: 0,
        skippedByReason: rowKeys.isEmpty
            ? const {}
            : {SalesUnitsKeys.bulkSkipOperationFailed: rowKeys.length},
      );
    }
    final skipped = <AppKey, int>{};
    if (sizeId != null && !state.sizes.any((item) => item.id == sizeId)) {
      if (rowKeys.isNotEmpty)
        skipped[SalesUnitsKeys.bulkSkipOperationFailed] = rowKeys.length;
      return SalesUnitsBulkOperationResult(
        executedCount: 0,
        skippedByReason: Map.unmodifiable(skipped),
      );
    }
    final next = [...state.rows];
    var executed = 0;
    for (final rawKey in rowKeys) {
      final parsed = SalesUnitsRowKey.tryParse(rawKey);
      if (parsed == null) {
        skipped.update(
          SalesUnitsKeys.bulkSkipInvalidKey,
          (count) => count + 1,
          ifAbsent: () => 1,
        );
        continue;
      }
      final index = next.indexWhere((row) => row.key == parsed.value);
      if (index < 0) {
        skipped.update(
          SalesUnitsKeys.bulkSkipMissingRow,
          (count) => count + 1,
          ifAbsent: () => 1,
        );
        continue;
      }
      final row = next[index];
      if (row.isProtected) {
        skipped.update(
          SalesUnitsKeys.bulkSkipProtected,
          (count) => count + 1,
          ifAbsent: () => 1,
        );
        continue;
      }
      if (row.sizeId == sizeId) {
        skipped.update(
          SalesUnitsKeys.bulkSkipAlreadyInState,
          (count) => count + 1,
          ifAbsent: () => 1,
        );
        continue;
      }
      next[index] = _withGeneratedSku(
        row.copyWith(sizeId: sizeId, clearSizeId: sizeId == null),
      );
      executed++;
    }
    if (executed > 0) _mutate(next);
    return SalesUnitsBulkOperationResult(
      executedCount: executed,
      skippedByReason: Map.unmodifiable(skipped),
    );
  }

  SalesUnitsBulkOperationResult setUnitRows(Set<String> rowKeys, int unitId) {
    final skipped = <AppKey, int>{};
    if (!state.units.any((unit) => unit.id == unitId)) {
      if (rowKeys.isNotEmpty) {
        skipped[SalesUnitsKeys.bulkSkipOperationFailed] = rowKeys.length;
      }
      return SalesUnitsBulkOperationResult(
        executedCount: 0,
        skippedByReason: Map.unmodifiable(skipped),
      );
    }
    final next = [...state.rows];
    var executed = 0;
    for (final rawKey in rowKeys) {
      final parsed = SalesUnitsRowKey.tryParse(rawKey);
      if (parsed == null) {
        skipped.update(
          SalesUnitsKeys.bulkSkipInvalidKey,
          (count) => count + 1,
          ifAbsent: () => 1,
        );
        continue;
      }
      final index = next.indexWhere((row) => row.key == parsed.value);
      if (index < 0) {
        skipped.update(
          SalesUnitsKeys.bulkSkipMissingRow,
          (count) => count + 1,
          ifAbsent: () => 1,
        );
        continue;
      }
      final row = next[index];
      if (row.unitId == unitId) {
        skipped.update(
          SalesUnitsKeys.bulkSkipAlreadyInState,
          (count) => count + 1,
          ifAbsent: () => 1,
        );
        continue;
      }
      if (row.isProtected && _findBaseline(row.key)?.unitId != null) {
        skipped.update(
          SalesUnitsKeys.bulkSkipProtected,
          (count) => count + 1,
          ifAbsent: () => 1,
        );
        continue;
      }
      next[index] = row.copyWith(unitId: unitId, clearUnitId: false);
      executed++;
    }
    if (executed > 0) _mutate(next);
    return SalesUnitsBulkOperationResult(
      executedCount: executed,
      skippedByReason: Map.unmodifiable(skipped),
    );
  }

  SalesUnitsBulkOperationResult regenerateAutomaticIdentifiers(
    Set<String> rowKeys,
  ) {
    final skipped = <AppKey, int>{};
    final next = [...state.rows];
    var executed = 0;
    for (final rawKey in rowKeys) {
      final parsed = SalesUnitsRowKey.tryParse(rawKey);
      if (parsed == null) {
        skipped.update(
          SalesUnitsKeys.bulkSkipInvalidKey,
          (count) => count + 1,
          ifAbsent: () => 1,
        );
        continue;
      }
      final index = next.indexWhere((row) => row.key == parsed.value);
      if (index < 0) {
        skipped.update(
          SalesUnitsKeys.bulkSkipMissingRow,
          (count) => count + 1,
          ifAbsent: () => 1,
        );
        continue;
      }
      final row = next[index];
      if (row.isProtected) {
        skipped.update(
          SalesUnitsKeys.bulkSkipProtected,
          (count) => count + 1,
          ifAbsent: () => 1,
        );
        continue;
      }
      if (row.isSkuManual && row.isVariantNameManual) {
        skipped.update(
          SalesUnitsKeys.bulkSkipAlreadyInState,
          (count) => count + 1,
          ifAbsent: () => 1,
        );
        continue;
      }
      next[index] = _withGeneratedSku(row);
      executed++;
    }
    if (executed > 0) _mutate(next);
    return SalesUnitsBulkOperationResult(
      executedCount: executed,
      skippedByReason: Map.unmodifiable(skipped),
    );
  }

  @override
  bool setActiveVariants(Set<int> variantIds, bool active) {
    var changed = false;
    for (final row in [...state.rows]) {
      if (variantIds.contains(row.id) && row.isActive != active) {
        if (row.isProtected && !active) continue;
        toggleActive(row.key);
        changed = true;
      }
    }
    return changed;
  }

  void toggleActive(String rowKey) {
    final row = _findRow(rowKey);
    if (row == null || _scope.readOnly) return;
    // Usage status is loaded from the all-branch backend contract. Unknown
    // status remains protected; the database trigger is the final guard.
    if (row.isProtected && row.isActive) return;
    if (!row.isPersisted) {
      _mutate(state.rows.where((item) => item.key != rowKey).toList());
    } else {
      _replace(
        rowKey,
        row.copyWith(
          isActive: !row.isActive,
          isDefault: row.isActive ? false : row.isDefault,
        ),
      );
    }
  }

  void _refreshGeneratedSkus() {
    final rows = [for (final row in state.rows) _withGeneratedSku(row)];
    if (!_sameRows(rows, state.rows)) _mutate(rows);
  }

  VariantDraft _withGeneratedSku(VariantDraft row) {
    if (row.isProtected) return row;
    final color = _colorForRow(row);
    final size = _sizeFor(row.sizeId);
    final hasColorReference =
        row.productColorId != null || row.productColorTempId != null;
    if (hasColorReference && color == null) return row;
    if (row.sizeId != null && size == null) return row;
    return row.copyWith(
      sku: row.isSkuManual
          ? row.sku
          : _uniqueSku(_generateSku(color, size), excludingKey: row.key),
      variantName: row.isVariantNameManual
          ? row.variantName
          : _generateVariantName(color, size),
    );
  }

  String _generateVariantName(
    VariantColorOption? color,
    VariantSizeOption? size,
  ) {
    final parts = [
      if (color?.name.trim().isNotEmpty == true) color!.name.trim(),
      if (size?.name.trim().isNotEmpty == true) size!.name.trim(),
    ];
    if (parts.isNotEmpty) return parts.join(' / ');
    return state.modelCode.trim().isEmpty ? 'Variant' : state.modelCode.trim();
  }

  String _generateSku(VariantColorOption? color, VariantSizeOption? size) =>
      ProductSkuGenerator.generateVariant(
        productId: _productId,
        modelCode: state.modelCode,
        colorCode: color?.skuCode,
        // A composite uses its stable product-color identity. Component-code
        // aggregation remains intentionally undefined by the approved decision.
        colorIdentity: color?.id?.toString(),
        colorOrdinal: color == null ? null : state.colors.indexOf(color) + 1,
        sizeCode: size?.code,
        sizeId: size?.id,
      );

  String _uniqueSku(String candidate, {String? excludingKey}) =>
      ProductSkuGenerator.unique(
        candidate,
        state.rows
            .where((row) => row.isActive && row.key != excludingKey)
            .map((row) => row.sku),
      );

  VariantColorOption? _colorForRow(VariantDraft row) {
    if (row.productColorId == null && row.productColorTempId == null) {
      return null;
    }
    final matches = state.colors.where(
      (option) => row.productColorId != null
          ? option.id == row.productColorId
          : option.tempId == row.productColorTempId,
    );
    return matches.isEmpty ? null : matches.first;
  }

  VariantSizeOption? _sizeFor(int? id) {
    if (id == null) return null;
    final matches = state.sizes.where((option) => option.id == id);
    return matches.isEmpty ? null : matches.first;
  }

  VariantDraft? _findRow(String key) {
    for (final row in state.rows) {
      if (row.key == key) return row;
    }
    return null;
  }

  VariantDraft? _findBaseline(String key) {
    for (final row in _baseline) {
      if (row.key == key) return row;
    }
    return null;
  }

  void _replace(String key, VariantDraft next) =>
      _mutate([for (final row in state.rows) row.key == key ? next : row]);

  void _mutate(List<VariantDraft> rows) {
    emit(state.copyWith(rows: List.unmodifiable(rows)));
    _publish();
  }

  @override
  List<SectionIssue> validate() {
    final seen = <String>{};
    final seenCombinations = <String>{};
    final issues = <SectionIssue>[];
    for (final row in state.rows.where((item) => item.isActive)) {
      final hasColor =
          row.productColorId != null || row.productColorTempId != null;
      if (!row.isProtected &&
          hasColor &&
          !state.colors.any(
            (option) =>
                row.productColorId != null && option.id == row.productColorId ||
                row.productColorTempId != null &&
                    option.tempId == row.productColorTempId,
          )) {
        issues.add(
          SectionIssue(
            sectionKey: ProductSectionKey.variants,
            messageKey: ProductVariantsKeys.staleColorReference,
            fieldKey: row.key,
          ),
        );
      }
      if (!row.isProtected &&
          row.sizeId != null &&
          !state.sizes.any((option) => option.id == row.sizeId)) {
        issues.add(
          SectionIssue(
            sectionKey: ProductSectionKey.variants,
            messageKey: ProductVariantsKeys.staleSizeReference,
            fieldKey: row.key,
          ),
        );
      }
      final resolvedColor = _colorForRow(row);
      final colorIdentity =
          resolvedColor?.id?.toString() ??
          resolvedColor?.tempId ??
          row.productColorId?.toString() ??
          row.productColorTempId ??
          'null';
      final combination = '$colorIdentity:${row.sizeId ?? 'null'}';
      if (!seenCombinations.add(combination)) {
        issues.add(
          SectionIssue(
            sectionKey: ProductSectionKey.variants,
            messageKey: ProductVariantsKeys.duplicateCombination,
            fieldKey: row.key,
          ),
        );
      }
      if (_unitPolicy.isRequired(productTypeId: _productTypeId) &&
          row.unitId == null) {
        issues.add(
          SectionIssue(
            sectionKey: ProductSectionKey.variants,
            messageKey: ProductVariantsKeys.unitRequired,
            fieldKey: row.key,
          ),
        );
      }
      if (!ProductSkuGenerator.isValidVariantSku(row.sku.trim())) {
        issues.add(
          SectionIssue(
            sectionKey: ProductSectionKey.variants,
            messageKey: ProductVariantsKeys.invalidSku,
            fieldKey: row.key,
          ),
        );
      }
      if (!seen.add(row.sku.trim().toUpperCase())) {
        issues.add(
          SectionIssue(
            sectionKey: ProductSectionKey.variants,
            messageKey: ProductVariantsKeys.duplicateSku,
            fieldKey: row.key,
          ),
        );
      }
    }
    return List.unmodifiable(issues);
  }

  @override
  Map<String, Object?> buildPayload() {
    _submittedRows = List.unmodifiable([
      for (final row in state.rows)
        if (_findBaseline(row.key) != row) row,
    ]);
    return {
      'variants': [
        for (final row in _submittedRows!)
          {
            if (row.id != null) 'id': row.id,
            if (row.tempId != null) 'temp_id': row.tempId,
            if (row.isPersisted) 'product_color_id': row.productColorId,
            if (!row.isPersisted && row.productColorId != null)
              'product_color_id': row.productColorId,
            if (row.productColorTempId != null)
              'product_color_temp_id': row.productColorTempId,
            'size_id': row.sizeId,
            if (row.unitId != null) 'unit_id': row.unitId,
            'sku': row.sku.trim(),
            'variant_name': row.variantName.trim().isEmpty
                ? null
                : row.variantName.trim(),
            'is_active': row.isActive,
            'is_default': row.isDefault,
            if (row.inheritance case final inheritance? when !row.isPersisted)
              'inheritance': variantInheritancePayload(inheritance),
          },
      ],
    };
  }

  @override
  void onSaved(
    ProductDefinitionSaveResult result, {
    required Map<String, Object?> submittedPayload,
  }) {
    final submitted = _submittedRows ?? const <VariantDraft>[];
    final nextBaseline = [..._baseline];
    for (final row in submitted) {
      final mapped = _applyIdMaps(row, result);
      final index = nextBaseline.indexWhere((item) => item.key == row.key);
      if (index >= 0) {
        nextBaseline[index] = mapped;
      } else {
        nextBaseline.add(mapped);
      }
    }
    _baseline = List.unmodifiable(nextBaseline);
    emit(
      state.copyWith(
        rows: List.unmodifiable([
          for (final row in state.rows) _applyIdMaps(row, result),
        ]),
      ),
    );
    _submittedRows = null;
    _publish();
    _scope.events?.publish(const VariantsChanged());
  }

  VariantDraft _applyIdMaps(
    VariantDraft row,
    ProductDefinitionSaveResult result,
  ) {
    final variantId = row.tempId == null
        ? null
        : result.variantIdMap[row.tempId!];
    final colorId = row.productColorTempId == null
        ? null
        : result.colorIdMap[row.productColorTempId!];
    return row.copyWith(
      id: variantId,
      clearTempId: variantId != null,
      productColorId: colorId,
      clearProductColorTempId: colorId != null,
      isProtected: variantId != null ? true : row.isProtected,
      clearInheritance: variantId != null,
    );
  }

  void _onEvent(ProductDetailsEvent event) {
    if (event is! SaveCompleted || event.result.colorIdMap.isEmpty) return;
    final current = [
      for (final row in state.rows) _applyIdMaps(row, event.result),
    ];
    _baseline = List.unmodifiable([
      for (final row in _baseline) _applyIdMaps(row, event.result),
    ]);
    emit(state.copyWith(rows: List.unmodifiable(current)));
    _publish();
  }

  @override
  void discard() {
    emit(state.copyWith(rows: _baseline));
    _publish();
  }

  void clearMatrixInheritance() {
    if (_scope.readOnly) return;
    _mutate([
      for (final row in state.rows)
        if (row.inheritance == null)
          row
        else
          row.copyWith(clearInheritance: true),
    ]);
  }

  void _publish() {
    _scope.previewHub?.publish(
      VariantsPreviewSlice([
        for (final row in state.rows)
          {
            'key': row.key,
            'id': row.id,
            'temp_id': row.tempId,
            'sku': row.sku,
            'variant_name': row.variantName,
            'product_color_id': row.productColorId,
            'product_color_temp_id': row.productColorTempId,
            'product_color_name': _colorForRow(row)?.name,
            'size_id': row.sizeId,
            'size_name': _sizeFor(row.sizeId)?.name,
            'unit_id': row.unitId,
            'unit_name': _unitFor(row.unitId)?.name,
            'is_active': row.isActive,
            'is_default': row.isDefault,
          },
      ]),
    );
    _scope.previewHub?.publish(
      StepStatusSlice(
        5,
        state.rows.any((row) => row.isActive),
        0,
        source: 'p7',
      ),
    );
  }

  VariantUnitRecord? _unitFor(int? id) {
    if (id == null) return null;
    for (final unit in state.units) {
      if (unit.id == id) return unit;
    }
    return null;
  }

  num _asNum(Object? value) =>
      value is num ? value : num.tryParse(value?.toString() ?? '') ?? 0;

  int? _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }

  bool _sameRows(List<VariantDraft> left, List<VariantDraft> right) =>
      left.length == right.length &&
      List.generate(
        left.length,
        (index) => left[index] == right[index],
      ).every((same) => same);

  bool _containsKey(List<VariantDraft> rows, String key) =>
      rows.any((row) => row.key == key);

  @override
  Future<void> close() async {
    final preview = _previewSubscription;
    final events = _eventsSubscription;
    _previewSubscription = null;
    _eventsSubscription = null;
    if (preview != null) await preview.cancel();
    if (events != null) await events.cancel();
    await super.close();
  }
}
