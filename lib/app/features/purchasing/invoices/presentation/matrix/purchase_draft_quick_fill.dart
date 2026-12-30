import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import '../localization/purchase_entry_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/app_matrix_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_row.dart';
import '../localization/purchasing_invoice_keys.dart';
import 'purchase_variant_matrix.dart';

class PurchaseDraftQuickFill extends StatefulWidget {
  const PurchaseDraftQuickFill({
    super.key,
    required this.matrix,
    required this.quantity,
    required this.cost,
    required this.enabled,
    required this.onValidation,
    this.showDetails = true,
    this.showFilledSummary = true,
  });

  final PurchaseVariantMatrix matrix;
  final TextEditingController quantity;
  final TextEditingController cost;
  final bool enabled;
  final ValueChanged<AppKey?> onValidation;
  final bool showDetails;
  final bool showFilledSummary;

  @override
  State<PurchaseDraftQuickFill> createState() => _PurchaseDraftQuickFillState();
}

class _PurchaseDraftQuickFillState extends State<PurchaseDraftQuickFill> {
  MatrixScope _base = const MatrixScope.all();

  MatrixController get _controller => widget.matrix.controller;
  MatrixScope get _scope =>
      _controller.selectionMode ? const MatrixScope.selection() : _base;

  @override
  void didUpdateWidget(PurchaseDraftQuickFill oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.matrix != widget.matrix) _base = const MatrixScope.all();
  }

  void _target(List<MatrixScope> values) {
    if (values.isEmpty) return;
    final next = values.single;
    setState(() {
      if (next.kind != MatrixScopeKind.selection) _base = next;
      _controller.selectionMode = next.kind == MatrixScopeKind.selection;
    });
    widget.onValidation(null);
  }

  void _apply({bool quantity = true, bool cost = true}) {
    if (!widget.enabled) return;
    final scope = _scope;
    final matrix = widget.matrix;
    if (_controller.keysFor(scope).isEmpty) {
      widget.onValidation(PurchaseEntryKeys.pickVariants);
      return;
    }
    const qtyLayer = PurchaseVariantMatrix.quantityLayer;
    const costLayer = PurchaseVariantMatrix.costLayer;
    final qty = Decimal.tryParse(widget.quantity.text.trim());
    final price = Decimal.tryParse(widget.cost.text.trim());
    if (quantity && !matrix.validValue(qtyLayer, qty)) {
      widget.onValidation(PurchasingInvoiceKeys.invalidQuantity);
      return;
    }
    if (cost && !matrix.validValue(costLayer, price)) {
      widget.onValidation(PurchasingInvoiceKeys.invalidCost);
      return;
    }
    if (quantity) matrix.fill(qtyLayer, qty!, scope);
    if (cost) matrix.fill(costLayer, price!, scope);
    widget.onValidation(null);
  }

  Widget _targets(BuildContext context) =>
      CoreEntityPickerField<MatrixScope>.fromSource(
        key: const ValueKey('purchase.fill.scope'),
        label: PurchaseEntryKeys.applyTo.tr(context: context),
        selected: [_scope],
        clearable: false,
        enabled: widget.enabled,
        source: EntityPickerSource(
          options: [
            AppEntityOption(
              value: const MatrixScope.all(),
              label: PurchaseEntryKeys.everyVariant.tr(context: context),
            ),
            AppEntityOption(
              value: const MatrixScope.selection(),
              label: PurchaseEntryKeys.selectedVariants.tr(context: context),
            ),
            for (final row in _controller.rows)
              if (row.id != 'no-color')
                AppEntityOption(
                  value: MatrixScope.row(row.id),
                  label: PurchaseEntryKeys.byColor.tr(
                    context: context,
                    namedArgs: {'name': row.label},
                  ),
                ),
            for (final column in _controller.columns)
              if (column.id != 'no-size')
                AppEntityOption(
                  value: MatrixScope.column(column.id),
                  label: PurchaseEntryKeys.bySize.tr(
                    context: context,
                    namedArgs: {'name': column.label},
                  ),
                ),
          ],
        ),
        onChanged: _target,
      );

  Widget _variants(BuildContext context) =>
      CoreEntityPickerField<MatrixCellKey>.fromSource(
        key: const ValueKey('purchase.fill.variants'),
        label: PurchaseEntryKeys.pickVariants.tr(context: context),
        selectionMode: AppEntitySelectionMode.multi,
        selected: _controller.selection.toList(),
        showSelectAll: true,
        enabled: widget.enabled,
        source: EntityPickerSource(
          options: [
            for (final entry in widget.matrix.variants.entries)
              if (_controller.isActive(entry.key))
                AppEntityOption(
                  value: entry.key,
                  label: [
                    ?entry.value.colorName,
                    ?entry.value.sizeName,
                    entry.value.sku,
                  ].join(' · '),
                ),
          ],
        ),
        onChanged: (keys) {
          final changes = _controller.selection.difference(keys.toSet())
            ..addAll(keys.toSet().difference(_controller.selection));
          for (final key in changes) {
            _controller.toggleSelected(key);
          }
          widget.onValidation(null);
        },
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final total = _controller.activeKeys.length;
      final count = _controller.keysFor(_scope).length;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: context.ui.spacing.sm,
        children: [
          if (total > 1) ...[
            _targets(context),
            if (_controller.selectionMode) _variants(context),
          ],
          Semantics(
            liveRegion: true,
            child: AppText.raw(
              PurchasingInvoiceKeys.matrixFillEffect.tr(
                context: context,
                namedArgs: {'count': '$count', 'total': '$total'},
              ),
              type: AppTextType.titleSmall,
              color: context.ui.theme.colors.primary,
            ),
          ),
          FormFieldRow(
            children: [
              _field(
                widget.quantity,
                PurchasingInvoiceKeys.fillQuantity,
                () => _apply(cost: false),
              ),
              _field(
                widget.cost,
                PurchasingInvoiceKeys.fillCost,
                () => _apply(quantity: false),
              ),
            ],
          ),
          Wrap(
            spacing: context.ui.spacing.sm,
            runSpacing: context.ui.spacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AppButton(
                PurchaseEntryKeys.applyBoth,
                icon: AppIcons.check,
                variant: AppButtonVariant.secondary,
                onPressed: widget.enabled && count > 0 ? () => _apply() : null,
              ),
              if (!widget.showDetails)
                AppIconButton(
                  AppIcons.undo,
                  tooltipKey: CommonKeys.undo,
                  onPressed: widget.enabled && _controller.canUndo
                      ? () {
                          _controller.undo();
                          widget.onValidation(null);
                        }
                      : null,
                ),
              if (widget.showFilledSummary)
                AppText.raw(
                  PurchaseEntryKeys.filledVariants.tr(
                    context: context,
                    namedArgs: {
                      'count': widget.matrix.receivedCount.toString(),
                    },
                  ),
                  type: AppTextType.bodySmall,
                ),
            ],
          ),
          if (total > 1)
            const AppText(
              PurchaseEntryKeys.fillHint,
              type: AppTextType.bodySmall,
            ),
        ],
      );
    },
  );

  Widget _field(
    TextEditingController controller,
    AppKey label,
    VoidCallback apply,
  ) => AppTextField(
    controller: controller,
    labelKey: label,
    fieldWidth: AppFieldWidth.medium,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    enabled: widget.enabled,
    textDirection: TextDirection.ltr,
    onChanged: (_) => widget.onValidation(null),
    suffix: AppIconButton(
      AppIcons.check,
      tooltipKey: label,
      onPressed: widget.enabled && _controller.keysFor(_scope).isNotEmpty
          ? apply
          : null,
    ),
  );
}
