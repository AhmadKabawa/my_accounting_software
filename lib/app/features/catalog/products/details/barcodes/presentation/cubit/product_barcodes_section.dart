import 'package:flutter/foundation.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcodes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_result.dart';

class ProductBarcodeVariant {
  const ProductBarcodeVariant({
    required this.id,
    required this.sku,
    required this.productColorId,
    required this.colorName,
    required this.sizeId,
    required this.sizeName,
  });

  final int id;
  final String sku;
  final int? productColorId;
  final String? colorName;
  final int? sizeId;
  final String? sizeName;
}

class ProductBarcodeEntry {
  const ProductBarcodeEntry({
    this.id,
    this.tempId,
    required this.variantId,
    required this.barcode,
    required this.barcodeType,
    required this.source,
    required this.isPrimary,
    required this.isActive,
    this.generateInternal = false,
  });
  final int? id;
  final String? tempId;
  final int variantId;
  final String barcode;
  final String barcodeType;
  final String source;
  final bool isPrimary;
  final bool isActive;
  final bool generateInternal;

  ProductBarcodeEntry copyWith({
    int? id,
    String? barcode,
    String? barcodeType,
    String? source,
    bool? isPrimary,
    bool? isActive,
    bool? generateInternal,
  }) => ProductBarcodeEntry(
    id: id ?? this.id,
    tempId: tempId,
    variantId: variantId,
    barcode: barcode ?? this.barcode,
    barcodeType: barcodeType ?? this.barcodeType,
    source: source ?? this.source,
    isPrimary: isPrimary ?? this.isPrimary,
    isActive: isActive ?? this.isActive,
    generateInternal: generateInternal ?? this.generateInternal,
  );

  Map<String, Object?> toPayload() => {
    if (id != null) 'id': id,
    if (tempId != null) 'temp_id': tempId,
    'variant_id': variantId,
    if (generateInternal)
      'generate_internal': true
    else
      'barcode': barcode.trim(),
    'barcode_type': barcodeType,
    'source': source,
    'is_primary': isPrimary,
    'is_active': isActive,
  };
}

class ProductBarcodesSection extends ChangeNotifier implements ProductSection {
  ProductBarcodesSection({required this.productId, required this.api});
  final int productId;
  final IApiClient api;
  bool loading = true;
  bool failed = false;
  List<ProductBarcodeVariant> variants = const [];
  List<ProductBarcodeEntry> entries = const [];
  List<ProductBarcodeEntry> _baseline = const [];
  List<ProductBarcodeEntry>? _submittedEntries;
  int _nextTempId = 0;

  @override
  ProductSectionKey get sectionKey => ProductSectionKey.barcodes;
  @override
  bool get isDirty => !_sameEntries(entries, _baseline);
  @override
  int get dirtyChanges => isDirty ? 1 : 0;

  Future<void> load() async {
    loading = true;
    failed = false;
    notifyListeners();
    final variantsResult = await api.get<List<ProductBarcodeVariant>>(
      const AppEndpoint('/rest/v1/v_variant_attributes'),
      queryParameters: {
        'select': 'variant_id,sku,product_color_id,color_name,size_id,size_name',
        'product_id': 'eq.$productId',
        'order': 'variant_id.asc',
      },
      fromJsonList: (rows) => rows.map((row) {
        final map = row as Map<String, dynamic>;
        return ProductBarcodeVariant(
          id: _asInt(map['variant_id']) ?? 0,
          sku: '${map['sku'] ?? ''}',
          productColorId: _asInt(map['product_color_id']),
          colorName: map['color_name']?.toString(),
          sizeId: _asInt(map['size_id']),
          sizeName: map['size_name']?.toString(),
        );
      }).where((item) => item.id > 0).toList(growable: false),
      requiresAuth: true,
    );
    List<ProductBarcodeVariant> loadedVariants = const [];
    variantsResult.when(
      success: (value) => loadedVariants = value,
      failure: (_) => failed = true,
    );
    if (failed || loadedVariants.isEmpty) {
      variants = loadedVariants;
      entries = const [];
      _baseline = const [];
      loading = false;
      notifyListeners();
      return;
    }
    final variantIds = loadedVariants.map((item) => item.id).toList();
    final barcodeResult = await api.get<List<ProductBarcodeEntry>>(
      const AppEndpoint('/rest/v1/barcodes'),
      queryParameters: {
        'select': 'id,variant_id,barcode,barcode_type,source,is_primary,is_active',
        'variant_id': 'in.(${variantIds.join(',')})',
        'order': 'variant_id.asc,id.asc',
      },
      fromJsonList: (rows) => rows.map((row) {
        final map = row as Map<String, dynamic>;
        return ProductBarcodeEntry(
          id: _asInt(map['id']),
          variantId: _asInt(map['variant_id']) ?? 0,
          barcode: '${map['barcode'] ?? ''}',
          barcodeType: '${map['barcode_type'] ?? 'EAN13'}',
          source: '${map['source'] ?? 'factory'}',
          isPrimary: map['is_primary'] == true,
          isActive: map['is_active'] == true,
        );
      }).toList(growable: false),
      requiresAuth: true,
    );
    barcodeResult.when(
      success: (value) => entries = value,
      failure: (_) => failed = true,
    );
    variants = loadedVariants;
    _baseline = List.unmodifiable(entries);
    loading = false;
    notifyListeners();
  }

  bool addFactoryBarcode({
    required int variantId,
    required String barcode,
    String barcodeType = 'EAN13',
    bool isPrimary = false,
  }) {
    final normalized = barcode.trim();
    final hasActivePrimary = entries.any(
      (item) =>
          item.variantId == variantId && item.isActive && item.isPrimary,
    );
    if (!_hasVariant(variantId) ||
        normalized.isEmpty ||
        entries.any((item) => item.barcode == normalized) ||
        (isPrimary && hasActivePrimary)) return false;
    entries = [
      ...entries,
      ProductBarcodeEntry(
        tempId: _tempId(),
        variantId: variantId,
        barcode: normalized,
        barcodeType: barcodeType,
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
    if (index < 0 || !entries[index].isActive) return false;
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

  bool requestInternalBarcode({required int variantId}) {
    if (!_hasVariant(variantId) ||
        entries.any(
          (item) => item.variantId == variantId &&
              item.source == 'internal' && item.isActive,
        )) return false;
    entries = [
      ...entries,
      ProductBarcodeEntry(
        tempId: _tempId(),
        variantId: variantId,
        barcode: '',
        barcodeType: 'EAN13',
        source: 'internal',
        isPrimary: !entries.any(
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

  bool deactivate(int? id, String? tempId) {
    final index = entries.indexWhere(
      (item) => id != null ? item.id == id : item.tempId == tempId,
    );
    if (index < 0) return false;
    final entry = entries[index];
    final submittedInFlight = _submittedEntries?.any(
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
    for (final entry in entries) {
      if (!entry.generateInternal && entry.barcode.trim().isNotEmpty &&
          !seen.add(entry.barcode.trim())) {
        issues.add(SectionIssue(
          sectionKey: ProductSectionKey.barcodes,
          messageKey: ProductBarcodesKeys.duplicateBarcode,
          fieldKey: entry.tempId ?? entry.id?.toString(),
        ));
      }
      if (entry.source == 'internal' && entry.isActive &&
          !activeInternal.add(entry.variantId)) {
        issues.add(SectionIssue(
          sectionKey: ProductSectionKey.barcodes,
          messageKey: ProductBarcodesKeys.duplicateInternalBarcode,
          fieldKey: entry.tempId ?? entry.id?.toString(),
        ));
      }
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
          if (!_sameEntry(entry, baselineByKey[_entryKey(entry)]))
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
    entries = [
      for (final entry in entries) _applySaveResult(entry, result),
    ];
    _baseline = List.unmodifiable(savedBaseline);
    _submittedEntries = null;
    notifyListeners();
  }

  @override
  void discard() {
    _submittedEntries = null;
    entries = List.unmodifiable(_baseline);
    notifyListeners();
  }

  bool _hasVariant(int id) => variants.any((item) => item.id == id);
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
      variantId: entry.variantId,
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
        left.barcode == right.barcode &&
        left.barcodeType == right.barcodeType &&
        left.source == right.source &&
        left.isPrimary == right.isPrimary &&
        left.isActive == right.isActive &&
        left.generateInternal == right.generateInternal;
  }

  int? _asInt(Object? value) =>
      value is int ? value : int.tryParse(value?.toString() ?? '');
}
