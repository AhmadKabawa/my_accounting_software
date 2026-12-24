import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_color_swatch/app_color_swatch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/widgets.dart';

import '../../domain/product_context.dart';
import '../../domain/product_variant_facts_repository.dart';
import '../tasks/product_task_keys.dart';
import 'product_matrix_selection.dart';

part 'product_matrix_value.part.dart';

/// Variants of one product, showing one measure at a time.
///
/// Wide panes get a colour × size grid; narrow panes, and products whose
/// colour and size pairs are not unique, get tiles grouped by colour.
class ProductVariantMatrix extends StatefulWidget {
  const ProductVariantMatrix({
    super.key,
    required this.product,
    required this.facts,
    required this.actionFor,
    this.onEditPrice,
    this.onEditCost,
    this.initialSelection = const {},
  });

  final ProductContext product;

  /// Only what the server let this user read; empty when nothing is readable.
  final Map<int, ProductVariantFacts> facts;

  /// The task opened by a value, or null when the value is read-only.
  final VoidCallback? Function(String moduleId, int variantId) actionFor;

  final ValueChanged<Set<int>>? onEditPrice;
  final ValueChanged<Set<int>>? onEditCost;
  final Set<int> initialSelection;

  @override
  State<ProductVariantMatrix> createState() => _ProductVariantMatrixState();
}

class _ProductVariantMatrixState extends State<ProductVariantMatrix> {
  _Measure? _selected;
  final _selection = ProductMatrixSelection();

  bool get _canSelect => widget.onEditPrice != null || widget.onEditCost != null;

  @override
  void initState() {
    super.initState();
    if (_canSelect) _selection.toggle(widget.initialSelection);
  }

  void _toggle(Set<int> ids) => setState(() => _selection.toggle(ids));

  @override
  void didUpdateWidget(ProductVariantMatrix oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.product.id != widget.product.id || !_canSelect) {
      _selection.clear();
    } else {
      _selection.retain(widget.product.variants.map((row) => row.id));
    }
  }

  ProductContext get _product => widget.product;

  @override
  Widget build(BuildContext context) {
    final measures = [
      for (final measure in _Measure.values)
        if (widget.facts.values.any((row) => measure.amount(row) != null))
          measure,
    ];
    final measure = measures.contains(_selected)
        ? _selected
        : measures.firstOrNull;
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = _product.sizes.length;
        final grid =
            _isGrid &&
            constraints.maxWidth >=
                AppComponentSize.matrixHeaderWidth.of(context) +
                    columns * AppComponentSize.matrixCellWidth.of(context);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: context.ui.spacing.md,
          children: [
            if (measures.length > 1) _switcher(context, measures, measure),
            if (_canSelect && _selection.ids.isNotEmpty)
              ProductMatrixActionBar(
                selection: _selection.ids,
                onEditPrice: widget.onEditPrice,
                onEditCost: widget.onEditCost,
                onClear: () => setState(_selection.clear),
              ),
            if (grid) _grid(context, measure) else _groups(context, measure),
          ],
        );
      },
    );
  }

  bool get _isGrid {
    final colors = {for (final color in _product.colors) color.id};
    final sizes = {for (final size in _product.sizes) size.id};
    final pairs = <(int?, int?)>{};
    return colors.isNotEmpty &&
        sizes.isNotEmpty &&
        _product.variants.every(
          (variant) =>
              colors.contains(variant.colorId) &&
              sizes.contains(variant.sizeId) &&
              pairs.add((variant.colorId, variant.sizeId)),
        );
  }

  Widget _switcher(
    BuildContext context,
    List<_Measure> measures,
    _Measure? current,
  ) => Wrap(
    spacing: context.ui.spacing.sm,
    runSpacing: context.ui.spacing.xs,
    children: [
      for (final measure in measures)
        AppButton(
          measure.label,
          size: AppButtonSize.small,
          variant: measure == current
              ? AppButtonVariant.secondary
              : AppButtonVariant.text,
          onPressed: () => setState(() => _selected = measure),
        ),
    ],
  );

  Widget _grid(BuildContext context, _Measure? measure) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: context.ui.spacing.sm,
    children: [
      Row(
        children: [
          SizedBox(width: AppComponentSize.matrixHeaderWidth.of(context)),
          for (final size in _product.sizes)
            Expanded(
              child: _sizeHeader(size),
            ),
        ],
      ),
      for (final color in _product.colors)
        if (_product.variants.any((v) => v.colorId == color.id))
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: AppComponentSize.matrixHeaderWidth.of(context),
                child: _colorHeader(context, color),
              ),
              for (final size in _product.sizes)
                Expanded(child: _gridCell(context, color.id, size.id, measure)),
            ],
          ),
    ],
  );

  Widget _gridCell(
    BuildContext context,
    int colorId,
    int sizeId,
    _Measure? measure,
  ) {
    final variant = _product.variants
        .where((v) => v.colorId == colorId && v.sizeId == sizeId)
        .firstOrNull;
    return variant == null
        ? const SizedBox.shrink()
        : _cell(context, variant, measure);
  }

  Widget _groups(BuildContext context, _Measure? measure) {
    final sizes = {for (final size in _product.sizes) size.id: size.name};
    final order = {
      for (var i = 0; i < _product.sizes.length; i++) _product.sizes[i].id: i,
    };
    final colorIds = {for (final color in _product.colors) color.id};
    List<ProductContextVariant> sorted(
      bool Function(ProductContextVariant) test,
    ) => _product.variants.where(test).toList()
      ..sort(
        (a, b) => (order[a.sizeId] ?? order.length).compareTo(
          order[b.sizeId] ?? order.length,
        ),
      );
    Widget tiles(List<ProductContextVariant> rows) => Wrap(
      spacing: context.ui.spacing.sm,
      runSpacing: context.ui.spacing.sm,
      children: [
        for (final variant in rows)
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(color: context.ui.theme.colors.outlineVariant),
              borderRadius: context.ui.radius.md,
            ),
            child: Padding(
              padding: context.ui.padding.all(AppSpacing.sm),
              child: _cell(context, variant, measure, sizes[variant.sizeId]),
            ),
          ),
      ],
    );
    final uncolored = sorted((v) => !colorIds.contains(v.colorId));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.md,
      children: [
        if (_canSelect && _product.sizes.isNotEmpty)
          Wrap(
            spacing: context.ui.spacing.sm,
            runSpacing: context.ui.spacing.xs,
            children: [for (final size in _product.sizes) _sizeHeader(size)],
          ),
        for (final color in _product.colors)
          if (sorted((v) => v.colorId == color.id) case final rows
              when rows.isNotEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: context.ui.spacing.sm,
              children: [_colorHeader(context, color), tiles(rows)],
            ),
        if (uncolored.isNotEmpty) tiles(uncolored),
      ],
    );
  }

  Widget _colorHeader(BuildContext context, ProductContextDimension color) {
    return Row(
      spacing: context.ui.spacing.sm,
      children: [
        AppColorSwatch(hex: color.swatchHex),
        Expanded(
          child: _selector(
            color.name,
            {for (final v in _product.variants) if (v.colorId == color.id) v.id},
          ),
        ),
      ],
    );
  }

  Widget _sizeHeader(ProductContextDimension size) => _selector(
    size.name,
    {for (final v in _product.variants) if (v.sizeId == size.id) v.id},
  );

  Widget _selector(String label, Set<int> ids) => _canSelect && ids.isNotEmpty
      ? ProductMatrixSelectButton(
          label: label,
          selected: _selection.containsAll(ids),
          onPressed: () => _toggle(ids),
        )
      : AppText.raw(label, type: AppTextType.titleSmall);

  Widget _cell(
    BuildContext context,
    ProductContextVariant variant,
    _Measure? measure, [
    String? sizeName,
  ]) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: context.ui.spacing.xs,
    children: [
      if (sizeName != null) AppText.raw(sizeName, type: AppTextType.titleSmall),
      if (measure != null) _value(context, variant.id, measure),
      if (_canSelect && (measure == null || measure == _Measure.quantity))
        _selector(variant.sku, {variant.id})
      else
        AppText.raw(variant.sku, type: AppTextType.bodySmall),
      if (!variant.active)
        AppText(
          ProductTaskKeys.inactiveVariant,
          type: AppTextType.bodySmall,
          color: context.ui.theme.colors.error,
        ),
    ],
  );
}
