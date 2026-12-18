import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/product_barcode_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/barcode_owner.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/repositories/product_barcodes_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/barcode_format.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcodes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_result.dart';

export 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/product_barcode_data.dart'
    show ProductBarcodeVariant, ProductBarcodeEntry;

class ProductBarcodesSection extends ChangeNotifier
    implements ProductSection, ProductDetailsBarcodeManager {
  ProductBarcodesSection({
    required this.productId,
    required ProductBarcodesRepository repository,
    ProductPreviewHub? previewHub,
    ProductDetailsScope? scope,
  }) : _repository = repository,
       _previewHub = previewHub,
       _scope = scope {
    _previewSubscription = _scope?.previewHub?.stream.listen(_onPreviewSlice);
    _applyVariantPreview(_scope?.latestPreviewSlice<VariantsPreviewSlice>());
  }

  final int productId;
  final ProductBarcodesRepository _repository;
  final ProductPreviewHub? _previewHub;
  final ProductDetailsScope? _scope;
  StreamSubscription<ProductPreviewSlice>? _previewSubscription;
  List<ProductBarcodeVariant> _persistedVariants = const [];
  final Map<String, int> _draftVariantIds = {};
  int _nextDraftVariantId = -1;

  @override
  void notifyListeners() {
    super.notifyListeners();
    _previewHub?.publish(
      BarcodesPreviewSlice([
        for (final entry in entries)
          {
            'key': entry.id != null ? 'id:${entry.id}' : 'temp:${entry.tempId}',
            'id': entry.id,
            'temp_id': entry.tempId,
            'variant_ref': entry.variantRef,
            'barcode': entry.generateInternal ? null : entry.barcode,
            'barcode_type': entry.barcodeType,
            'source': entry.source,
            'is_primary': entry.isPrimary,
            'is_active': entry.isActive,
            'pending_generation': entry.generateInternal,
          },
      ]),
    );
    final activeVariants = variants.where((variant) => variant.isActive);
    final hasActiveVariants = activeVariants.isNotEmpty;
    final allHaveActiveBarcode =
        hasActiveVariants &&
        activeVariants.every(
          (variant) => entries.any(
            (entry) =>
                entry.variantId == variant.id &&
                entry.isActive &&
                (!entry.generateInternal && entry.barcode.trim().isNotEmpty),
          ),
        );
    _previewHub?.publish(
      StepStatusSlice(
        6,
        !loading && !failed && allHaveActiveBarcode,
        0,
        source: 'p8',
      ),
    );
  }

  bool loading = true;
  bool failed = false;
  BarcodeOwner? lastDuplicateOwner;
  bool lastLookupFailed = false;
  List<ProductBarcodeVariant> variants = const [];
  List<ProductBarcodeEntry> entries = const [];
  List<ProductBarcodeEntry> _baseline = const [];
  List<ProductBarcodeEntry>? _submittedEntries;
  int _nextTempId = 0;

  @override
  List<ProductDetailsBarcode> get activeBarcodes => [
    for (final entry in entries.where(
      (item) =>
          item.isActive &&
          !item.generateInternal &&
          item.barcode.trim().isNotEmpty,
    ))
      ProductDetailsBarcode(
        variantId: entry.variantId,
        barcode: entry.barcode,
        barcodeType: entry.barcodeType,
        isPrimary: entry.isPrimary,
        isActive: entry.isActive,
      ),
  ];

  @override
  bool hasActivePrimary(int variantId) => primaryOf(variantId) != null;

  @override
  ProductSectionKey get sectionKey => ProductSectionKey.barcodes;
  @override
  bool get isDirty =>
      !_sameEntries(entries, _baseline) ||
      hasInvalidDraft ||
      hasInvalidFactoryDraft;
  @override
  int get dirtyChanges => isDirty ? 1 : 0;

  Future<void> load() async {
    loading = true;
    failed = false;
    notifyListeners();
    final result = await _repository.load(productId);
    result.fold(
      (_) {
        failed = true;
        variants = const [];
        entries = const [];
        _baseline = const [];
      },
      (data) {
        _persistedVariants = data.variants;
        variants = data.variants;
        entries = data.entries;
        _baseline = List.unmodifiable(entries);
        _applyVariantPreview(
          _scope?.latestPreviewSlice<VariantsPreviewSlice>(),
        );
      },
    );
    loading = false;
    notifyListeners();
  }

  void markInvalidMatrixDraft(bool invalid) {
    if (hasInvalidDraft == invalid) return;
    hasInvalidDraft = invalid;
    notifyListeners();
  }

  void markInvalidFactoryDraft(bool invalid) {
    if (hasInvalidFactoryDraft == invalid) return;
    hasInvalidFactoryDraft = invalid;
    notifyListeners();
  }

  Future<bool> addFactoryBarcodeWithPreflight({
    required int variantId,
    required String barcode,
    required String barcodeType,
  }) async {
    final normalized = BarcodeFormat.normalize(barcode);
    lastDuplicateOwner = null;
    lastLookupFailed = false;
    final lookup = await _repository.findOwner(normalized);
    return lookup.fold(
      (_) {
        lastLookupFailed = true;
        return false;
      },
      (owner) {
        if (owner != null) {
          lastDuplicateOwner = owner;
          return false;
        }
        return addFactoryBarcode(
          variantId: variantId,
          barcode: normalized,
          barcodeType: barcodeType,
        );
      },
    );
  }

  bool addFactoryBarcode({
    required int variantId,
    required String barcode,
    String? barcodeType,
    bool isPrimary = false,
  }) {
    final normalized = BarcodeFormat.normalize(barcode);
    if (!_hasVariant(variantId) || normalized.isEmpty) return false;
    if (!BarcodeFormat.hasValidCheckDigit(
      normalized,
      barcodeType: barcodeType ?? BarcodeFormat.detectType(normalized),
    )) {
      markInvalidFactoryDraft(true);
      return false;
    }
    markInvalidFactoryDraft(false);
    final hasActivePrimary = entries.any(
      (item) => item.variantId == variantId && item.isActive && item.isPrimary,
    );
    if (entries.any((item) => item.barcode == normalized) ||
        (isPrimary && hasActivePrimary))
      return false;
    entries = [
      ...entries,
      ProductBarcodeEntry(
        tempId: _tempId(),
        variantId: variantId,
        variantTempId: _variantTempIdFor(variantId),
        barcode: normalized,
        barcodeType: barcodeType ?? BarcodeFormat.detectType(normalized),
        source: 'factory',
        isPrimary: isPrimary || !hasActivePrimary,
        isActive: true,
      ),
    ];
    notifyListeners();
    return true;
  }

  bool setPrimary({required int? id, required String? tempId}) {
    final index = entries.indexWhere(
      (item) => id != null ? item.id == id : item.tempId == tempId,
    );
    if (index < 0 ||
        !entries[index].isActive ||
        !_hasVariant(entries[index].variantId))
      return false;
    final target = entries[index];
    entries = [
      for (final entry in entries)
        if (entry.variantId != target.variantId)
          entry
        else
          entry.copyWith(isPrimary: identical(entry, target)),
    ];
    notifyListeners();
    return true;
  }

  bool requestInternalBarcode({
    required int variantId,
    bool makePrimary = false,
  }) {
    if (!_hasVariant(variantId) ||
        entries.any(
          (item) =>
              item.variantId == variantId &&
              item.source == 'internal' &&
              item.isActive,
        ))
      return false;
    final base = makePrimary
        ? _leavePrimary(variantId, retire: false)
        : entries;
    entries = [
      ...base,
      ProductBarcodeEntry(
        tempId: _tempId(),
        variantId: variantId,
        variantTempId: _variantTempIdFor(variantId),
        barcode: '',
        barcodeType: 'EAN13',
        source: 'internal',
        isPrimary: !base.any(
          (item) =>
              item.variantId == variantId && item.isActive && item.isPrimary,
        ),
        isActive: true,
        generateInternal: true,
      ),
    ];
    notifyListeners();
    return true;
  }

  /// Active primary barcode of a variant, or null.
  ProductBarcodeEntry? primaryOf(int variantId) {
    for (final entry in entries) {
      if (entry.variantId == variantId && entry.isActive && entry.isPrimary) {
        return entry;
      }
    }
    return null;
  }

  /// Set by the matrix while a cell holds a value that cannot be applied
  /// (bad check digit, duplicate...). Blocks saving until it is fixed.
  bool hasInvalidDraft = false;
  bool hasInvalidFactoryDraft = false;

  /// Requests an internal barcode for every active variant without a primary.
  /// Existing factory primaries are left untouched; active internal secondaries
  /// are promoted rather than duplicated.
  int requestInternalForEmptyVariants() {
    var requested = 0;
    for (final variant in variants) {
      if (primaryOf(variant.id) == null && useInternalAsPrimary(variant.id)) {
        requested++;
      }
    }
    return requested;
  }

  /// Makes [barcode] the variant's primary factory barcode (matrix edit).
  /// An existing active barcode of the same variant is promoted instead of
  /// duplicated; a value used by another variant or inactive row is refused.
  /// The previous primary is retired (unsaved rows vanish, saved factory rows
  /// become inactive, a saved owner barcode only loses its primary flag).
  bool setPrimaryFactoryBarcode({
    required int variantId,
    required String barcode,
    String? barcodeType,
  }) {
    final normalized = BarcodeFormat.normalize(barcode);
    if (!_hasVariant(variantId) || normalized.isEmpty) return false;
    final selectedType = barcodeType ?? BarcodeFormat.detectType(normalized);
    if (!BarcodeFormat.hasValidCheckDigit(
      normalized,
      barcodeType: selectedType,
    )) {
      markInvalidMatrixDraft(true);
      return false;
    }
    markInvalidMatrixDraft(false);
    final current = primaryOf(variantId);
    if (current != null &&
        !current.generateInternal &&
        current.barcode == normalized) {
      return true;
    }
    for (final entry in entries) {
      if (entry.barcode != normalized) continue;
      if (entry.variantId != variantId || !entry.isActive) return false;
      return setPrimary(id: entry.id, tempId: entry.tempId);
    }
    entries = [
      ..._leavePrimary(variantId, retire: true),
      ProductBarcodeEntry(
        tempId: _tempId(),
        variantId: variantId,
        variantTempId: _variantTempIdFor(variantId),
        barcode: normalized,
        barcodeType: barcodeType ?? BarcodeFormat.detectType(normalized),
        source: 'factory',
        isPrimary: true,
        isActive: true,
      ),
    ];
    notifyListeners();
    return true;
  }

  /// Empties the variant's primary barcode (matrix cell cleared).
  bool clearPrimaryBarcode(int variantId) {
    if (!_hasVariant(variantId)) return false;
    if (primaryOf(variantId) == null) return true;
    entries = _leavePrimary(variantId, retire: true, retireInternal: true);
    notifyListeners();
    return true;
  }

  /// Makes the variant's owner (internal) barcode its primary one: promotes
  /// the active owner barcode, or requests a new one at save time.
  bool useInternalAsPrimary(int variantId) {
    if (!_hasVariant(variantId)) return false;
    for (final entry in entries) {
      if (entry.variantId == variantId &&
          entry.isActive &&
          entry.source == 'internal') {
        return entry.isPrimary ||
            setPrimary(id: entry.id, tempId: entry.tempId);
      }
    }
    return requestInternalBarcode(variantId: variantId, makePrimary: true);
  }

  /// Takes the variant's primary flag away. [retire] false: keep the row as a
  /// secondary barcode. [retire] true: drop unsaved rows and deactivate saved
  /// factory rows (and saved owner rows when [retireInternal]).
  List<ProductBarcodeEntry> _leavePrimary(
    int variantId, {
    required bool retire,
    bool retireInternal = false,
  }) {
    final inFlight = _submittedEntries ?? const <ProductBarcodeEntry>[];
    final next = <ProductBarcodeEntry>[];
    for (final entry in entries) {
      final leaving =
          entry.variantId == variantId && entry.isActive && entry.isPrimary;
      if (!leaving) {
        next.add(entry);
        continue;
      }
      if (!retire) {
        next.add(entry.copyWith(isPrimary: false));
        continue;
      }
      final unsaved =
          entry.id == null &&
          !inFlight.any((submitted) => submitted.tempId == entry.tempId);
      if (unsaved) continue;
      final deactivate = entry.source == 'factory' || retireInternal;
      next.add(
        entry.copyWith(
          isPrimary: false,
          isActive: deactivate ? false : entry.isActive,
        ),
      );
    }
    return next;
  }

  bool deactivate(int? id, String? tempId) {
    final index = entries.indexWhere(
      (item) => id != null ? item.id == id : item.tempId == tempId,
    );
    if (index < 0) return false;
    final entry = entries[index];
    if (!_hasVariant(entry.variantId)) return false;
    final submittedInFlight =
        _submittedEntries?.any(
          (submitted) => submitted.tempId == entry.tempId,
        ) ??
        false;
    final next = [...entries];
    if (entry.id == null && !submittedInFlight) {
      next.removeAt(index);
    } else {
      next[index] = entry.copyWith(isActive: false, isPrimary: false);
    }
    entries = next;
    notifyListeners();
    return true;
  }

  @override
  List<SectionIssue> validate() {
    final issues = <SectionIssue>[];
    final seen = <String>{};
    final activeInternal = <int>{};
    final primaryVariants = <int>{};
    for (final entry in entries) {
      if (!_hasVariant(entry.variantId)) continue;
      if (!entry.generateInternal &&
          entry.barcode.trim().isNotEmpty &&
          !seen.add(entry.barcode.trim())) {
        issues.add(
          SectionIssue(
            sectionKey: ProductSectionKey.barcodes,
            messageKey: ProductBarcodesKeys.duplicateBarcode,
            fieldKey: entry.tempId ?? entry.id?.toString(),
          ),
        );
      }
      if (entry.isPrimary && !primaryVariants.add(entry.variantId)) {
        issues.add(
          SectionIssue(
            sectionKey: ProductSectionKey.barcodes,
            messageKey: ProductBarcodesKeys.duplicatePrimaryBarcode,
            fieldKey: entry.tempId ?? entry.id?.toString(),
          ),
        );
      }
      if (entry.source == 'internal' &&
          entry.isActive &&
          !activeInternal.add(entry.variantId)) {
        issues.add(
          SectionIssue(
            sectionKey: ProductSectionKey.barcodes,
            messageKey: ProductBarcodesKeys.duplicateInternalBarcode,
            fieldKey: entry.tempId ?? entry.id?.toString(),
          ),
        );
      }
    }
    final baselinePrimaryVariants = _baseline
        .where((entry) => entry.isPrimary && entry.isActive)
        .map((entry) => entry.variantId)
        .toSet();
    for (final variantId in baselinePrimaryVariants) {
      if (!_hasVariant(variantId)) continue;
      if (!entries.any(
        (entry) =>
            entry.variantId == variantId && entry.isActive && entry.isPrimary,
      )) {
        issues.add(
          SectionIssue(
            sectionKey: ProductSectionKey.barcodes,
            messageKey: ProductBarcodesKeys.primaryRequired,
            fieldKey: variantId.toString(),
          ),
        );
      }
    }
    if (hasInvalidDraft || hasInvalidFactoryDraft) {
      issues.add(
        const SectionIssue(
          sectionKey: ProductSectionKey.barcodes,
          messageKey: ProductBarcodesKeys.invalidBarcode,
        ),
      );
    }
    return List.unmodifiable(issues);
  }

  @override
  Map<String, Object?> buildPayload() {
    _submittedEntries = List.unmodifiable(entries);
    final baselineByKey = {
      for (final entry in _baseline) _entryKey(entry): entry,
    };
    return {
      'barcodes': [
        for (final entry in entries)
          if (_hasVariant(entry.variantId) &&
              !_sameEntry(entry, baselineByKey[_entryKey(entry)]))
            entry.toPayload(),
      ],
    };
  }

  @override
  void onSaved(
    ProductDefinitionSaveResult result, {
    required Map<String, Object?> submittedPayload,
  }) {
    final submitted = _submittedEntries ?? entries;
    final savedBaseline = submitted
        .map((entry) => _applySaveResult(entry, result))
        .toList(growable: false);
    entries = [for (final entry in entries) _applySaveResult(entry, result)];
    variants = List.unmodifiable([
      for (final variant in variants)
        if (variant.tempId != null &&
            result.variantIdMap.containsKey(variant.tempId!))
          ProductBarcodeVariant(
            id: result.variantIdMap[variant.tempId!]!,
            sku: variant.sku,
            productColorId: variant.productColorId,
            colorName: variant.colorName,
            sizeId: variant.sizeId,
            sizeName: variant.sizeName,
            isActive: variant.isActive,
          )
        else
          variant,
    ]);
    _persistedVariants = variants;
    _baseline = List.unmodifiable(savedBaseline);
    hasInvalidDraft = false;
    hasInvalidFactoryDraft = false;
    _submittedEntries = null;
    notifyListeners();
  }

  @override
  void discard() {
    hasInvalidDraft = false;
    hasInvalidFactoryDraft = false;
    _submittedEntries = null;
    entries = List.unmodifiable(_baseline);
    variants = List.unmodifiable(_persistedVariants);
    _applyVariantPreview(_scope?.latestPreviewSlice<VariantsPreviewSlice>());
    notifyListeners();
  }

  bool _hasVariant(int id) =>
      variants.any((item) => item.id == id && item.isActive);

  String? _variantTempIdFor(int id) {
    for (final variant in variants) {
      if (variant.id == id) return variant.tempId;
    }
    return null;
  }

  void _onPreviewSlice(ProductPreviewSlice slice) {
    if (slice is VariantsPreviewSlice) _applyVariantPreview(slice);
  }

  void _applyVariantPreview(VariantsPreviewSlice? slice) {
    if (slice == null) return;
    final previousDraftIds = variants
        .where((variant) => variant.tempId != null)
        .map((variant) => variant.tempId!)
        .toSet();
    final next = <ProductBarcodeVariant>[];
    for (final row in slice.values) {
      final id = _asInt(row['id']);
      final tempId = row['temp_id'] is String ? row['temp_id'] as String : null;
      if (id == null && tempId == null) continue;
      final variantId =
          id ??
          _draftVariantIds.putIfAbsent(tempId!, () => _nextDraftVariantId--);
      next.add(
        ProductBarcodeVariant(
          id: variantId,
          tempId: tempId,
          sku: row['sku']?.toString() ?? '',
          productColorId: _asInt(row['product_color_id']),
          colorName: row['product_color_name']?.toString(),
          sizeId: _asInt(row['size_id']),
          sizeName: row['size_name']?.toString(),
          isActive: row['is_active'] != false,
        ),
      );
    }
    final currentDraftIds = next
        .where((variant) => variant.tempId != null)
        .map((variant) => variant.tempId!)
        .toSet();
    final removedDraftIds = previousDraftIds.difference(currentDraftIds);
    if (removedDraftIds.isNotEmpty) {
      final submittedTempIds =
          (_submittedEntries ?? const <ProductBarcodeEntry>[])
              .map((entry) => entry.variantTempId)
              .whereType<String>()
              .toSet();
      entries = List.unmodifiable(
        entries.where(
          (entry) =>
              entry.variantTempId == null ||
              !removedDraftIds.contains(entry.variantTempId) ||
              submittedTempIds.contains(entry.variantTempId),
        ),
      );
    }
    variants = List.unmodifiable(next);
    notifyListeners();
  }

  int? _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }

  List<ProductBarcodeVariant> get activeVariants =>
      variants.where((item) => item.isActive).toList(growable: false);
  String _tempId() => 'barcode-$productId-${++_nextTempId}';

  ProductBarcodeEntry _applySaveResult(
    ProductBarcodeEntry entry,
    ProductDefinitionSaveResult result,
  ) {
    final tempId = entry.tempId;
    final savedId = tempId == null ? null : result.barcodeIdMap[tempId];
    final generatedBarcode = tempId == null
        ? null
        : result.generatedBarcodeMap[tempId];
    final generated = entry.generateInternal && generatedBarcode != null;
    return ProductBarcodeEntry(
      id: savedId ?? entry.id,
      tempId: savedId == null ? tempId : null,
      variantId: entry.variantTempId != null
          ? result.variantIdMap[entry.variantTempId!] ?? entry.variantId
          : entry.variantId,
      variantTempId:
          entry.variantTempId != null &&
              result.variantIdMap.containsKey(entry.variantTempId!)
          ? null
          : entry.variantTempId,
      barcode: generated ? generatedBarcode : entry.barcode,
      barcodeType: entry.barcodeType,
      source: entry.source,
      isPrimary: entry.isPrimary,
      isActive: entry.isActive,
      generateInternal: entry.generateInternal && !generated,
    );
  }

  String _entryKey(ProductBarcodeEntry entry) =>
      entry.id != null ? 'id:${entry.id}' : 'temp:${entry.tempId}';

  bool _sameEntries(
    List<ProductBarcodeEntry> left,
    List<ProductBarcodeEntry> right,
  ) {
    if (left.length != right.length) return false;
    final rightByKey = {for (final entry in right) _entryKey(entry): entry};
    return left.every(
      (entry) => _sameEntry(entry, rightByKey[_entryKey(entry)]),
    );
  }

  bool _sameEntry(ProductBarcodeEntry left, ProductBarcodeEntry? right) {
    if (right == null) return false;
    return left.id == right.id &&
        left.tempId == right.tempId &&
        left.variantId == right.variantId &&
        left.variantTempId == right.variantTempId &&
        left.barcode == right.barcode &&
        left.barcodeType == right.barcodeType &&
        left.source == right.source &&
        left.isPrimary == right.isPrimary &&
        left.isActive == right.isActive &&
        left.generateInternal == right.generateInternal;
  }

  @override
  void dispose() {
    unawaited(_previewSubscription?.cancel() ?? Future<void>.value());
    super.dispose();
  }
}
