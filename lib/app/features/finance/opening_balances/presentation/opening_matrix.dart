import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/app_enums.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/app_matrix_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_constraint.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_row.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/variant_matrix_entry/variant_matrix_entry.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../domain/opening_models.dart';
import 'localization/opening_keys.dart';
import 'opening_cubit.dart';
import 'opening_draft.dart';
import 'opening_fields.dart';

class OpeningStockFields extends StatelessWidget {
  const OpeningStockFields({super.key, required this.flow, required this.data});
  final OpeningCubit flow;
  final OpeningLookups data;

  @override
  Widget build(BuildContext context) {
    final product = flow.draft.productId;
    final variants = product == null ? null : flow.variants(product);
    final failure = product == null ? null : flow.failure(product);
    final hasVariants = variants != null && variants.isNotEmpty;
    return FormSection(
      children: [
        FormFieldRow(
          children: [
            OpeningPicker<int>(
              label: OpeningKeys.product,
              selected: product,
              enabled: !flow.busy,
              options: [
                for (final item in data.products)
                  AppEntityOption(value: item.id, label: item.label),
              ],
              onChanged: flow.chooseProduct,
            ),
            if (product != null && hasVariants)
              OpeningPicker<int>(
                label: OpeningKeys.currency,
                selected: flow.draft.stockCurrencies[product],
                options: openingCurrencies(data),
                enabled: !flow.busy,
                onChanged: (id) => flow.edit(
                  (draft) => draft.stockCurrencies[product] = id,
                  field: OpeningField.stock,
                ),
              ),
          ],
        ),
        if (product != null && flow.loading(product)) const AppSkeleton.block(),
        if (product != null && failure != null) ...[
          InlineBanner(
            messageKey: failure.messageKey,
            variant: InlineBannerVariant.error,
          ),
          AppButton(
            CommonKeys.retry,
            onPressed: () => flow.loadVariants(product),
          ),
        ],
        if (variants != null && variants.isEmpty)
          const AppText(OpeningKeys.emptyVariants),
        if (product != null && variants != null && hasVariants)
          _StockMatrix(
            key: ValueKey((flow.draft, product, variants)),
            variants: variants,
            initial: flow.draft.stock[product] ?? const [],
            readOnly: flow.busy,
            onChanged: (lines) => flow.edit(
              (draft) => draft.stock[product] = lines,
              field: OpeningField.stock,
            ),
          ),
        if (flow.errors(OpeningStep.stock).contains(OpeningField.stock))
          const InlineBanner(
            messageKey: OpeningKeys.invalidStock,
            variant: InlineBannerVariant.error,
          ),
      ],
    );
  }
}

class _StockMatrix extends StatefulWidget {
  const _StockMatrix({
    super.key,
    required this.variants,
    required this.initial,
    required this.readOnly,
    required this.onChanged,
  });
  final List<OpeningVariant> variants;
  final List<OpeningCell> initial;
  final bool readOnly;
  final ValueChanged<List<OpeningCell>> onChanged;
  @override
  State<_StockMatrix> createState() => _StockMatrixState();
}

class _StockMatrixState extends State<_StockMatrix> {
  static const _qty = 'quantity', _cost = 'cost';
  final _fill = TextEditingController();
  final _cells = <MatrixCellKey, OpeningVariant>{};
  late List<OpeningCell> _previous = widget.initial;
  MatrixController? _matrix;
  bool _invalidFill = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_matrix != null) return;
    final rows = <String, MatrixAxisItem>{};
    final columns = <String, MatrixAxisItem>{};
    for (final variant in widget.variants) {
      final color = variant.colorId?.toString() ?? 'none';
      final size = variant.sizeId?.toString() ?? 'none';
      final duplicate = _cells.containsKey(MatrixCellKey(color, size));
      final row = duplicate ? 'variant-${variant.id}' : color;
      rows[row] = MatrixAxisItem(
        id: row,
        label: duplicate
            ? variant.label
            : variant.color ?? OpeningKeys.noColor.tr(context: context),
      );
      columns[size] = MatrixAxisItem(
        id: size,
        label: variant.size ?? OpeningKeys.noSize.tr(context: context),
      );
      _cells[MatrixCellKey(row, size)] = variant;
    }
    final previous = {for (final cell in widget.initial) cell.variant.id: cell};
    _matrix = MatrixController(
      rows: rows.values.toList(),
      columns: columns.values.toList(),
      layers: [
        for (final (id, label) in [
          (_qty, OpeningKeys.quantity),
          (_cost, OpeningKeys.cost),
        ])
          MatrixLayer(
            id: id,
            labelKey: label,
            kind: MatrixValueKind.money,
            fractionDigits: 4,
            validator: (value) =>
                value.trim().isEmpty || openingPositiveDecimal(value) != null
                ? null
                : OpeningKeys.positive,
          ),
      ],
      initialStates: {
        for (final row in rows.keys)
          for (final column in columns.keys)
            MatrixCellKey(
              row,
              column,
            ): _cells.containsKey(MatrixCellKey(row, column))
                ? MatrixCellState.locked
                : MatrixCellState.disabled,
      },
      initialValues: {
        for (final layer in [_qty, _cost])
          layer: {
            for (final cell in _cells.entries)
              if (previous[cell.value.id] case final saved?)
                cell.key: MatrixCellValue(
                  layer == _qty ? saved.quantity : saved.cost,
                  MatrixSource.manual,
                ),
          },
      },
    )..addListener(_changed);
  }

  void _changed() {
    final matrix = _matrix!;
    final lines = <OpeningCell>[];
    for (final cell in _cells.entries) {
      final quantity = matrix.valueOf(_qty, cell.key).text;
      final cost = matrix.valueOf(_cost, cell.key).text;
      if (quantity.trim().isNotEmpty || cost.trim().isNotEmpty) {
        lines.add((variant: cell.value, quantity: quantity, cost: cost));
      }
    }
    if (!widget.readOnly && !listEquals(lines, _previous)) {
      _previous = lines;
      widget.onChanged(lines);
    }
  }

  void _fillEmpty() {
    final count = openingPositiveDecimal(_fill.text);
    setState(() => _invalidFill = count == null);
    if (count == null) return;
    _matrix!.apply(
      _qty,
      const MatrixScope.all(),
      MatrixOperation.setValue,
      input: count.toString(),
      overwrite: MatrixOverwrite.emptyOnly,
    );
  }

  @override
  void dispose() {
    _matrix?.removeListener(_changed);
    _matrix?.dispose();
    _fill.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FormSection(
    children: [
      FormFieldRow(
        children: [
          AppTextField(
            controller: _fill,
            labelKey: OpeningKeys.fillAmount,
            enabled: !widget.readOnly,
            fieldWidth: AppFieldWidth.medium,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) {
              if (_invalidFill) setState(() => _invalidFill = false);
            },
          ),
          FormFieldConstraint(
            fieldWidth: AppFieldWidth.medium,
            child: AppButton(
              OpeningKeys.fill,
              onPressed: widget.readOnly ? null : _fillEmpty,
            ),
          ),
        ],
      ),
      if (_invalidFill) const AppText(OpeningKeys.positive),
      VariantMatrixEntry(controller: _matrix!, readOnly: widget.readOnly),
    ],
  );
}
