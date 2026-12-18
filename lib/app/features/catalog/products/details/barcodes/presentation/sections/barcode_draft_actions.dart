import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/barcode_format.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcodes_keys.dart';

/// Owns barcode draft input state and validation for the barcode section.
class BarcodeDraftActions {
  BarcodeDraftActions(this.section);

  final ProductBarcodesSection section;
  final Map<int, TextEditingController> _factoryControllers = {};
  final Map<int, String> manualBarcodeTypes = {};
  final Map<int, AppKey> errorsByVariant = {};

  TextEditingController controllerFor(int variantId) =>
      _factoryControllers.putIfAbsent(variantId, TextEditingController.new);

  String barcodeTypeFor(int variantId) {
    final manual = manualBarcodeTypes[variantId];
    if (manual != null) return manual;
    final value = BarcodeFormat.normalize(controllerFor(variantId).text);
    return value.isEmpty
        ? BarcodeFormat.ean13
        : BarcodeFormat.detectType(value);
  }

  void setVariantError(int variantId, AppKey? error) {
    if (error == null) {
      errorsByVariant.remove(variantId);
    } else {
      errorsByVariant[variantId] = error;
    }
    section.markInvalidFactoryDraft(
      errorsByVariant.values.contains(ProductBarcodesKeys.invalidCheckDigit),
    );
  }

  void onFactoryBarcodeChanged(int variantId, String value) {
    final normalized = BarcodeFormat.normalize(value);
    final type = barcodeTypeFor(variantId);
    final error =
        normalized.isNotEmpty &&
            !BarcodeFormat.hasValidCheckDigit(normalized, barcodeType: type)
        ? ProductBarcodesKeys.invalidCheckDigit
        : null;
    setVariantError(variantId, error);
  }

  Future<bool> addFactoryBarcode(int variantId) async {
    final value = BarcodeFormat.normalize(controllerFor(variantId).text);
    if (value.isEmpty) {
      setVariantError(variantId, ProductBarcodesKeys.invalidBarcode);
      return false;
    }
    final type = barcodeTypeFor(variantId);
    if (!BarcodeFormat.hasValidCheckDigit(value, barcodeType: type)) {
      setVariantError(variantId, ProductBarcodesKeys.invalidCheckDigit);
      return false;
    }
    final added = await section.addFactoryBarcodeWithPreflight(
      variantId: variantId,
      barcode: value,
      barcodeType: type,
    );
    setVariantError(
      variantId,
      added
          ? null
          : section.lastLookupFailed
          ? ProductBarcodesKeys.barcodeLookupFailed
          : ProductBarcodesKeys.duplicateBarcode,
    );
    if (added) controllerFor(variantId).clear();
    return added;
  }

  bool generateInternalBarcode(int variantId) {
    final added = section.requestInternalBarcode(variantId: variantId);
    setVariantError(
      variantId,
      added ? null : ProductBarcodesKeys.duplicateInternalBarcode,
    );
    return added;
  }

  int generateInternalForEmptyVariants() =>
      section.requestInternalForEmptyVariants();

  void dispose() {
    section.markInvalidFactoryDraft(false);
    errorsByVariant.clear();
    for (final controller in _factoryControllers.values) {
      controller.dispose();
    }
  }
}
