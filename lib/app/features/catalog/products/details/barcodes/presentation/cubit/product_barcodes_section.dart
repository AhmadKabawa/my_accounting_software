import 'package:flutter/foundation.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/product_barcode_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/repositories/product_barcodes_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/barcode_format.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcodes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_result.dart';

export 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/product_barcode_data.dart'
    show ProductBarcodeVariant, ProductBarcodeEntry;

class ProductBarcodesSection extends ChangeNotifier implements ProductSection {
  ProductBarcodesSection({
    required this.productId,
    required ProductBarcodesRepository repository,
    ProductPreviewHub? previewHub,
  }) : _repository = repository,
       _previewHub = previewHub;

  final int productId;
  final ProductBarcodesRepository _repository;
  final ProductPreviewHub? _previewHub;

  @override
  void notifyListeners() {
    super.notifyListeners();
    _previewHub?.publish(
      BarcodesPreviewSlice([
        for (final entry in entries)
          {
            'variant_id': entry.variantId,
            'barcode': entry.barcode,
            'source': entry.source,
            'is_primary': entry.isPrimary,
            'is_active': entry.isActive,
          },
      ]),
    );
    final issues = validate();
    final complete = !loading && !failed && issues.isEmpty;
    _previewHub?.publish(
      StepStatusSlice(
        6,
        complete,
        complete ? 0 : issues.isEmpty ? 1 : issues.length,
        source: 'p8',
      ),
    );
  }

  bool loading = true;
  bool failed = false;
  List<ProductBarcodeVariant> variants = const [];
  List<ProductBarcodeVariant> get activeVariants =>
      variants.where((variant) => variant.isActive).toList(growable: false);
  List<ProductBarcodeEntry> entries = const [];
  List<ProductBarcodeEntry> _baseline = const [];
  List<ProductBarcodeEntry>? _submittedEntries;
  int _nextTempId = 0;

  @override
  ProductSectionKey get sectionKey => ProductSectionKey.barcodes;
  @override
  bool get isDirty =>
      !_sameEntries(
        entries.where((entry) => _hasVariant(entry.variantId)).toList(),
        _baseline.where((entry) => _hasVariant(entry.variantId)).toList(),
      ) ||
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
        variants = data.variants;
        entries = data.entries;
        _baseline = List.unmodifiable(entries);
      },
    );
    loading = false;
    notifyListeners();
  }

  bool _hasVariant(int id) =>
      variants.any((item) => item.id == id && item.isActive);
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
