import 'package:flutter/material.dart';

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/product_line/product_line_document_adapter.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import '../../../domain/purchase_entry_line.dart';
import '../../../domain/purchase_invoice_form.dart';
import '../../../domain/purchase_invoice_reference_data.dart';
import '../../../domain/purchase_invoice_reference_repository.dart';
import '../../localization/purchase_entry_keys.dart';
import '../../localization/purchasing_invoice_keys.dart';
import '../../matrix/purchase_matrix_fields.dart';
import '../../matrix/purchase_variant_matrix.dart';
import '../purchase_barcode_input.dart';

part 'purchase_entry_matrix_body.dart';

/// Returns local variant line edits through the navigator.
class PurchaseEntryDialog extends StatefulWidget {
  const PurchaseEntryDialog({
    super.key,
    required this.form,
    required this.productId,
    required this.productName,
    required this.references,
    required this.warehouses,
    required this.access,
    required this.canScan,
    this.initialVariantId,
  });

  final PurchaseInvoiceForm form;
  final int productId;
  final String productName;
  final PurchaseInvoiceReferenceRepository references;
  final List<AccessWarehouse> warehouses;
  final AccessCubit access;
  final bool Function() canScan;
  final int? initialVariantId;

  @override
  State<PurchaseEntryDialog> createState() => _PurchaseEntryDialogState();
}

class _PurchaseEntryDialogState extends State<PurchaseEntryDialog> {
  final _quantity = TextEditingController();
  final _cost = TextEditingController();
  final _warehousesByVariant = <int, int>{};
  List<PurchaseVariantOption> _variants = const [];
  PurchaseVariantMatrix? _matrix;
  int? _warehouse;
  bool _scanning = false;
  bool _dirty = false;
  bool _expanded = false;
  bool _requested = false;
  AppKey? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_requested) return;
    _requested = true;
    _load();
  }

  Future<void> _load() async {
    final unspecified = CommonKeys.noValue.tr(context: context);
    final variants = <int, PurchaseVariantOption>{};
    var page = 1;
    while (true) {
      final result = await widget.references.variants(
        search: '',
        page: page,
        productId: widget.productId,
      );
      if (!mounted) return;
      final response = result.fold((failure) {
        setState(() => _error = failure.messageKey);
        return null;
      }, (value) => value);
      if (response == null) return;
      for (final variant in response.items) {
        if (variant.productId == widget.productId)
          variants[variant.id] = variant;
      }
      if (page >= response.totalPages) break;
      if (response.currentPage != page || response.items.isEmpty) {
        setState(() => _error = PurchasingInvoiceKeys.matrixUnavailable);
        return;
      }
      page++;
    }
    if (variants.isEmpty) {
      setState(() => _error = PurchaseEntryKeys.noVariants);
      return;
    }
    final existing = [
      for (final line in widget.form.lines)
        if (line.productId == widget.productId &&
            variants.containsKey(line.variantId))
          line,
    ];
    final allowed = widget.warehouses.map((warehouse) => warehouse.id).toSet();
    final previousWarehouse = existing.firstOrNull?.warehouseId;
    _warehouse = allowed.contains(previousWarehouse)
        ? previousWarehouse
        : allowed.contains(widget.form.warehouseId)
        ? widget.form.warehouseId
        : allowed.length == 1
        ? allowed.single
        : null;
    _warehousesByVariant.addEntries([
      for (final line in existing)
        if (allowed.contains(line.warehouseId) &&
            line.warehouseId != _warehouse)
          MapEntry(line.variantId, line.warehouseId),
    ]);

    try {
      final currency = widget.form.currency!;
      final matrix = PurchaseVariantMatrix(
        variants: variants.values.toList(growable: false),
        warehouseId: null,
        currencyId: currency.id,
        currencyDecimalPlaces: currency.rounding.decimalPlaces,
        noColorLabel: unspecified,
        noSizeLabel: unspecified,
        entryValues: {
          for (final line in existing)
            line.variantId: (
              quantity: line.quantity,
              cost: line.needsCost ? null : line.unitCost,
            ),
        },
      );
      if (widget.initialVariantId case final id?) {
        _expanded = true;
        if (!variants.containsKey(id)) {
          _error = PurchasingInvoiceKeys.scanOutsideMatrix;
        } else if (!matrix.incrementScannedVariant(id)) {
          _error = PurchasingInvoiceKeys.invalidQuantity;
        }
      }
      _quantity.text = matrix.uniformValue(PurchaseVariantMatrix.quantityLayer);
      _cost.text = matrix.uniformValue(PurchaseVariantMatrix.costLayer);
      setState(() {
        _variants = variants.values.toList(growable: false);
        _matrix = matrix;
      });
    } on ArgumentError {
      setState(() => _error = PurchasingInvoiceKeys.matrixUnavailable);
    }
  }

  @override
  void dispose() {
    _matrix?.dispose();
    _quantity.dispose();
    _cost.dispose();
    super.dispose();
  }

  static String _label(PurchaseVariantOption variant) {
    final parts = [?variant.colorName, ?variant.sizeName];
    return parts.isEmpty ? variant.name ?? variant.sku : parts.join(' / ');
  }

  Future<void> _apply() async {
    if (_scanning || !widget.canScan()) return;
    FocusManager.instance.primaryFocus?.unfocus();
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted || _scanning || !widget.canScan()) return;
    final matrix = _matrix;
    if (matrix == null) return;
    try {
      final lines = matrix.exportLines(
        receivingWarehouses: {
          for (final variant in _variants)
            if ((_warehousesByVariant[variant.id] ?? _warehouse) case final id?)
              variant.id: id,
        },
      );
      if (lines.isEmpty) throw ArgumentError('A quantity is required');
      Navigator.of(context).pop(
        widget.form.applyProduct(
          productId: widget.productId,
          productName: widget.productName,
          variantLabels: {for (final v in _variants) v.id: _label(v)},
          editableVariantIds: {for (final v in _variants) v.id},
          entries: [
            for (final line in lines)
              PurchaseEntryLine(
                variantId: line.variantId,
                warehouseId: line.warehouseId,
                quantity: line.quantity,
                unitCost: line.unitCost.amount,
              ),
          ],
        ),
      );
    } on ArgumentError {
      setState(() => _error = PurchasingInvoiceKeys.invalidDraftLines);
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<AccessState>(
    stream: widget.access.stream,
    builder: (context, _) {
      if (!widget.canScan()) {
        return _dialog(
          child: const AppText(PurchasingInvoiceKeys.detailPermissionDenied),
        );
      }
      final matrix = _matrix;
      if (matrix == null) {
        return _dialog(
          child: _error == null
              ? const AppSkeleton.card()
              : AppButton(
                  CommonKeys.retry,
                  onPressed: () {
                    setState(() => _error = null);
                    _load();
                  },
                ),
        );
      }
      return ListenableBuilder(
        listenable: matrix.controller,
        builder: (context, _) => _dialog(
          saveEnabled: !_scanning && widget.canScan(),
          dirty: _dirty || matrix.controller.canUndo,
          child: _entryMatrixBody(this, matrix),
        ),
      );
    },
  );

  Widget _dialog({
    required Widget child,
    bool saveEnabled = false,
    bool dirty = false,
  }) => AppFormDialog(
    titleKey: PurchaseEntryKeys.addProduct,
    saveLabelKey: PurchaseEntryKeys.addToInvoice,
    dirty: dirty,
    errorKey: _error,
    saveEnabled: saveEnabled,
    onSave: _apply,
    child: child,
  );

  void _toggleDetails() => setState(() => _expanded = !_expanded);

  void _changeDefaultWarehouse(int? id) => setState(() {
    _warehouse = id;
    _warehousesByVariant.clear();
    _dirty = true;
  });

  void _changeVariantWarehouse(int variantId, int? id) => setState(() {
    if (id == null || id == _warehouse) {
      _warehousesByVariant.remove(variantId);
    } else {
      _warehousesByVariant[variantId] = id;
    }
    _dirty = true;
  });

  void _setScanning(bool value) => setState(() => _scanning = value);

  void _validate(AppKey? error) => setState(() => _error = error);
}
