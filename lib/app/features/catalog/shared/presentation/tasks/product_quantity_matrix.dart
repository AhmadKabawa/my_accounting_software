import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import '../../domain/product_context.dart';
import '../../domain/stock_count_draft.dart';
import '../../domain/variant_scope.dart';
import '../widgets/scope_lookup_field.dart';
import '../widgets/scope_picker.dart';
import 'product_quantity_keys.dart';

/// Local draft matrix: no stock, cost or price request or posting path.
class ProductQuantityMatrix extends StatefulWidget {
  const ProductQuantityMatrix({
    super.key,
    required this.product,
    required this.onChanged,
    this.readOnly = false,
  });
  final ProductContext product;
  final ValueChanged<Map<int, String>> onChanged;
  final bool readOnly;
  @override
  State<ProductQuantityMatrix> createState() => _ProductQuantityMatrixState();
}

class _ProductQuantityMatrixState extends State<ProductQuantityMatrix> {
  late final StockCountDraft _draft;
  final _same = TextEditingController();
  late final Map<int, TextEditingController> _cells;
  VariantScope<int> _scope = const WholeProduct<int>();
  bool _invalid = false;
  @override
  void initState() {
    super.initState();
    _draft = StockCountDraft(widget.product.scopeRows);
    _cells = {
      for (final row in widget.product.variants)
        row.id: TextEditingController(),
    };
  }

  void _apply() {
    if (!_draft.apply(_scope, _same.text)) {
      setState(() => _invalid = true);
      return;
    }
    for (final entry in _draft.counts.entries)
      _cells[entry.key]!.text = entry.value;
    setState(() => _invalid = false);
    widget.onChanged(_draft.counts);
  }

  @override
  void dispose() {
    _same.dispose();
    for (final cell in _cells.values) cell.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final colorIds = <int?>[
      ...product.colors.map((c) => c.id),
      if (product.variants.any((v) => v.colorId == null)) null,
    ];
    final sizeIds = <int?>[
      ...product.sizes.map((s) => s.id),
      if (product.variants.any((v) => v.sizeId == null)) null,
    ];
    final colors = {for (final color in product.colors) color.id: color.name};
    final sizes = {for (final size in product.sizes) size.id: size.name};
    final width = context.ui.size.width(AppComponentSize.tableColumnMin);
    final gap = context.ui.spacing.sm;
    final rows = <Widget>[];
    Widget slot(Widget child) => SizedBox(width: width, child: child);
    Widget label(String? value) => AppText.raw(
      value ?? CommonKeys.noValue.tr(context: context),
      type: AppTextType.tableHeader,
    );
    rows.add(
      Row(
        spacing: gap,
        children: [
          slot(const SizedBox.shrink()),
          for (final size in sizeIds) slot(label(sizes[size])),
        ],
      ),
    );
    for (final color in colorIds) {
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: gap,
          children: [
            slot(label(colors[color])),
            for (final size in sizeIds)
              slot(
                Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: gap,
                  children: [
                    for (final v in product.variants.where(
                      (v) => v.colorId == color && v.sizeId == size,
                    ))
                      AppTextField(
                        key: ValueKey(v.id),
                        controller: _cells[v.id]!,
                        labelKey: ProductQuantityKeys.count,
                        readOnly: widget.readOnly,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (raw) {
                          final ok = _draft.set(v.id, raw);
                          setState(() => _invalid = !ok);
                          if (ok) widget.onChanged(_draft.counts);
                        },
                      ),
                  ],
                ),
              ),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: [
        ScopePicker<int>(
          scope: _scope,
          colors: [
            for (final color in product.colors)
              ScopeOption(color.id, color.name, swatchHex: color.swatchHex),
          ],
          sizes: [
            for (final size in product.sizes) ScopeOption(size.id, size.name),
          ],
          variants: [
            for (final v in product.variants) ScopeOption(v.id, v.sku),
          ],
          onChanged: (scope) => setState(() => _scope = scope),
          readOnly: widget.readOnly,
        ),
        if (!widget.readOnly) ...[
          AppTextField(
            controller: _same,
            labelKey: ProductQuantityKeys.sameValue,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          AppButton(ProductQuantityKeys.sameValue, onPressed: _apply),
        ],
        if (_invalid) const AppText(ProductQuantityKeys.invalid),
        FocusTraversalGroup(
          policy: WidgetOrderTraversalPolicy(),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: gap,
              children: rows,
            ),
          ),
        ),
      ],
    );
  }
}
