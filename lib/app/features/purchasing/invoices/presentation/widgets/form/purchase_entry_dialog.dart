import '../../localization/purchasing_invoice_keys.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import '../purchase_barcode_input.dart';
import 'package:flutter/material.dart';

import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../../../domain/purchase_entry_plan.dart';
import '../../../domain/purchase_invoice_form.dart';
import '../../../domain/purchase_invoice_reference_data.dart';
import '../../../domain/purchase_invoice_reference_repository.dart';
import '../../localization/purchase_entry_keys.dart';
import 'purchase_entry_value_section.dart';

/// Returns the edited [PurchaseInvoiceForm] through the navigator.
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
  });

  final PurchaseInvoiceForm form;
  final int productId;
  final String productName;
  final PurchaseInvoiceReferenceRepository references;
  final List<AccessWarehouse> warehouses;
  final AccessCubit access;
  final bool Function() canScan;

  @override
  State<PurchaseEntryDialog> createState() => _PurchaseEntryDialogState();
}

class _PurchaseEntryDialogState extends State<PurchaseEntryDialog> {
  PurchaseEntryPlan? _plan;
  bool _scanning = false;
  AppKey? _error;
  bool _dirty = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final variants = <int, PurchaseVariantOption>{};
    var page = 1;
    while (true) {
      final result = await widget.references.variants(
        search: '',
        page: page,
        productId: widget.productId,
      );
      if (!mounted) return;
      final found = result.fold((failure) {
        setState(() => _error = failure.messageKey);
        return null;
      }, (value) => value);
      if (found == null) return;
      for (final variant in found.items) {
        variants[variant.id] = variant;
      }
      if (page++ >= found.totalPages || found.items.isEmpty) break;
    }
    if (variants.isEmpty) {
      setState(() => _error = PurchaseEntryKeys.noVariants);
      return;
    }
    final plan = PurchaseEntryPlan(
      variants: variants.values.toList(),
      costDecimals: widget.form.currency!.rounding.decimalPlaces,
      defaultWarehouseId: widget.form.warehouseId,
    );
    plan.prefill(
      [
        for (final line in widget.form.lines)
          if (line.productId == widget.productId &&
              variants.containsKey(line.variantId))
            PurchaseEntryLine(
              variantId: line.variantId,
              warehouseId: line.warehouseId,
              quantity: line.quantity,
              unitCost: line.unitCost,
            ),
      ],
      missingCostVariantIds: {
        for (final line in widget.form.lines)
          if (line.productId == widget.productId && line.needsCost)
            line.variantId,
      },
    );
    setState(() => _plan = plan);
  }

  void _changed() => setState(() => _dirty = true);

  static String _label(PurchaseVariantOption variant) {
    final parts = [?variant.colorName, ?variant.sizeName];
    return parts.isEmpty ? variant.name ?? variant.sku : parts.join(' / ');
  }

  Future<void> _apply() async {
    if (_scanning || !widget.canScan()) return;
    final plan = _plan;
    final entries = plan?.build();
    if (plan == null || entries == null) return;
    Navigator.of(context).pop(
      widget.form.applyProduct(
        productId: widget.productId,
        productName: widget.productName,
        variantLabels: {for (final v in plan.variants) v.id: _label(v)},
        entries: entries,
      ),
    );
  }

  void _toggleColors(PurchaseEntryPlan plan, Set<int> colors) {
    for (final variant in plan.variants) {
      final color = variant.colorId;
      if (color == null) continue;
      final wasOn = plan.included.any((v) => v.colorId == color);
      if (wasOn == colors.contains(color)) continue;
      final ids = [
        for (final v in plan.variants)
          if (v.colorId == color) v.id,
      ];
      wasOn ? plan.excluded.addAll(ids) : plan.excluded.removeAll(ids);
    }
    _changed();
  }

  @override
  Widget build(BuildContext context) {
    final plan = _plan;
    return AppFormDialog(
      titleKey: PurchaseEntryKeys.addProduct,
      saveLabelKey: PurchaseEntryKeys.addToInvoice,
      dirty: _dirty,
      errorKey: _error,
      saveEnabled: !_scanning && plan?.build() != null,
      onSave: _apply,
      child: plan == null
          ? _error == null
                ? const AppSkeleton.card()
                : AppButton(
                    CommonKeys.retry,
                    onPressed: () {
                      setState(() => _error = null);
                      _load();
                    },
                  )
          : _body(plan),
    );
  }

  Widget _body(PurchaseEntryPlan plan) {
    final colors = {
      for (final v in plan.variants)
        if (v.colorId != null && v.colorName != null) v.colorId!: v.colorName!,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.md,
      children: [
        AppText.raw(widget.productName, type: AppTextType.titleMedium),
        PurchaseBarcodeInput(
          access: widget.access,
          references: widget.references,
          canScan: widget.canScan,
          onPendingChanged: (value) => setState(() => _scanning = value),
          onVariant: (variant) {
            if (!plan.included.any((item) => item.id == variant.id)) {
              return PurchasingInvoiceKeys.scanOutsideMatrix;
            }
            if (!plan.incrementScannedVariant(variant.id)) {
              return PurchasingInvoiceKeys.invalidQuantity;
            }
            _changed();
            return null;
          },
        ),
        AppText.raw(
          PurchaseEntryKeys.variantsIncluded.tr(
            context: context,
            namedArgs: {
              'count': '${plan.included.length}',
              'total': '${plan.variants.length}',
            },
          ),
        ),
        const AppText(
          PurchaseEntryKeys.variantsHint,
          type: AppTextType.bodySmall,
        ),
        if (colors.length > 1)
          AppChipSelect<int>(
            options: [
              for (final color in colors.entries)
                AppChipOption(value: color.key, label: color.value),
            ],
            selected: {for (final v in plan.included) ?v.colorId},
            onChanged: (selected) => _toggleColors(plan, selected),
          ),
        AppChipSelect<int>(
          small: true,
          searchable: plan.variants.length > 12,
          options: [
            for (final v in plan.variants)
              AppChipOption(value: v.id, label: _label(v)),
          ],
          selected: {for (final v in plan.included) v.id},
          onChanged: (selected) {
            plan.excluded
              ..clear()
              ..addAll([
                for (final v in plan.variants)
                  if (!selected.contains(v.id)) v.id,
              ]);
            _changed();
          },
        ),
        for (final field in PurchaseEntryField.values)
          PurchaseEntryValueSection(
            key: ValueKey(field),
            plan: plan,
            field: field,
            warehouses: widget.warehouses,
            currencyCode: widget.form.currency!.code,
            onChanged: _changed,
          ),
        if (plan.incompleteCount > 0)
          AppText.raw(
            PurchaseEntryKeys.variantsMissing.tr(
              context: context,
              namedArgs: {'count': '${plan.incompleteCount}'},
            ),
          ),
      ],
    );
  }
}
