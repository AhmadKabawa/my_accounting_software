import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/app_matrix_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';

class ProductPricingMatrixSection extends StatefulWidget {
  const ProductPricingMatrixSection({
    super.key,
    required this.state,
    required this.canManage,
  });

  final ProductPricingState state;
  final bool canManage;

  @override
  State<ProductPricingMatrixSection> createState() =>
      _ProductPricingMatrixSectionState();
}

class _ProductPricingMatrixSectionState
    extends State<ProductPricingMatrixSection> {
  MatrixController? _controller;
  int? _currencyId;
  Map<MatrixCellKey, String> _originalValues = const {};
  MatrixController get _matrix => _controller ??= _createController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _currencyId ??= widget.state.baseCurrency?.id ?? widget.state.currenciesById.values.where((item) => item.isBase).firstOrNull?.id;
    _controller ??= _createController();
  }

  @override
  void didUpdateWidget(covariant ProductPricingMatrixSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state.selectedPriceList?.id !=
            widget.state.selectedPriceList?.id ||
        !identical(oldWidget.state.variants, widget.state.variants)) {
      _controller?.dispose();
      _controller = _createController();
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  MatrixController _createController() {
    final variants = widget.state.variants;
    final unavailable = ProductPricingKeys.notAvailable.tr(context: context);
    final colors = variants
        .map((row) => row.colorName?.trim().isNotEmpty == true
            ? row.colorName!.trim()
            : unavailable)
        .toSet()
        .toList();
    final sizes = variants
        .map((row) => row.sizeName?.trim().isNotEmpty == true
            ? row.sizeName!.trim()
            : unavailable)
        .toSet()
        .toList();
    final rows = colors
        .map((name) => MatrixAxisItem(id: name, label: name))
        .toList();
    final columns = sizes
        .map((name) => MatrixAxisItem(id: name, label: name))
        .toList();
    final initialValues = <MatrixCellKey, MatrixCellValue>{};
    final initialStates = <MatrixCellKey, MatrixCellState>{};
    final originals = <MatrixCellKey, String>{};
    for (final row in rows) {
      for (final column in columns) {
        final key = MatrixCellKey(row.id, column.id);
        final matches = variants.where((variant) =>
            (variant.colorName?.trim().isNotEmpty == true
                    ? variant.colorName!.trim()
                    : unavailable) ==
                row.id &&
            (variant.sizeName?.trim().isNotEmpty == true
                    ? variant.sizeName!.trim()
                    : unavailable) ==
                column.id).toList();
        if (matches.isEmpty) {
          initialStates[key] = MatrixCellState.disabled;
          continue;
        }
        final manual = matches.first.manualPrice ?? '';
        originals[key] = manual;
        if (manual.isNotEmpty) {
          initialValues[key] = MatrixCellValue(manual, MatrixSource.manual);
        }
      }
    }
    _originalValues = originals;
    final currencyId = _currencyId ?? widget.state.baseCurrency?.id ?? 0;
    return MatrixController(
      rows: rows,
      columns: columns,
      layers: [
        MatrixLayer(
          id: 'price',
          labelKey: ProductPricingKeys.price,
          kind: MatrixValueKind.money,
          fractionDigits: widget.state.currenciesById[_currencyId]?.decimalPlaces ?? widget.state.baseCurrency?.decimalPlaces ?? 2,
          validator: (value) {
            try {
              return Money.parse(value, currencyId).isPositive
                  ? null
                  : ProductPricingKeys.amountRequired;
            } catch (_) {
              return ProductPricingKeys.amountRequired;
            }
          },
        ),
      ],
      initialValues: {'price': initialValues},
      initialStates: initialStates,
    );
  }

  ({
    Map<String, List<int>> groups,
    List<int> clearIds,
    int affected,
    int manual,
    int scheduled,
  }) _changes() {
    final groups = <String, List<int>>{};
    final clearIds = <int>[];
    var affected = 0;
    var manual = 0;
    var scheduled = 0;
    for (final key in _matrix.activeKeys) {
      final original = _originalValues[key] ?? '';
      final current = _matrix.valueOf('price', key).text.trim();
      if (current == original) continue;
      final matches = widget.state.variants.where((variant) =>
          (variant.colorName?.trim().isNotEmpty == true
                  ? variant.colorName!.trim()
                  : ProductPricingKeys.notAvailable.tr(context: context)) ==
              key.rowId &&
          (variant.sizeName?.trim().isNotEmpty == true
                  ? variant.sizeName!.trim()
                  : ProductPricingKeys.notAvailable.tr(context: context)) ==
              key.columnId);
      for (final variant in matches) {
        affected++;
        if (original.isNotEmpty) manual++;
        if (variant.hasFuturePrice) scheduled++;
        if (current.isEmpty) {
          clearIds.add(variant.variantId);
        } else {
          groups.putIfAbsent(current, () => []).add(variant.variantId);
        }
      }
    }
    return (
      groups: groups,
      clearIds: clearIds,
      affected: affected,
      manual: manual,
      scheduled: scheduled,
    );
  }

  Future<void> _save() async {
    final changes = _changes();
    if (changes.affected == 0 || _matrix.invalidCount('price') > 0) return;
    final currencyId = _currencyId ?? widget.state.baseCurrency?.id;
    if (currencyId == null) return;
    await context.read<ProductPricingCubit>().saveMatrixPrices(
          changes.groups,
          changes.clearIds,
          currencyId: currencyId,
        );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.canManage || widget.state.variants.isEmpty || widget.state.baseCurrency == null) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppText(
          ProductPricingKeys.priceMatrix,
          type: AppTextType.titleMedium,
        ),
        const AppText(ProductPricingKeys.currency),
        AppChipSelect<int>(
          multiple: false,
          options: [for (final currency in widget.state.currenciesById.values.where((item) => item.isActive)) AppChipOption(value: currency.id, label: '${currency.label} (${currency.code})')],
          selected: _currencyId == null ? const {} : {_currencyId!},
          onChanged: (values) {
            if (values.isEmpty) return;
            setState(() {
              _currencyId = values.first;
              _controller?.dispose();
              _controller = _createController();
            });
          },
        ),
        if (_currencyId != null && _currencyId != widget.state.baseCurrency?.id)
          const InlineBanner(messageKey: ProductPricingKeys.fixedNonBaseWarning, variant: InlineBannerVariant.warning),
        SizedBox(height: context.ui.spacing.md),
        AppMatrixEditor(
          controller: _matrix,
          allowEnableDisabledCells: false,
        ),
        ListenableBuilder(
          listenable: _matrix,
          builder: (context, _) {
            final impact = _changes();
            if (impact.affected == 0) return const SizedBox.shrink();
            final hasErrors = _matrix.invalidCount('price') > 0;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: context.ui.spacing.md),
                AppText.raw(
                  ProductPricingKeys.matrixImpact.tr(
                    context: context,
                    namedArgs: {
                      'count': impact.affected.toString(),
                      'manual': impact.manual.toString(),
                      'scheduled': impact.scheduled.toString(),
                    },
                  ),
                ),
                SizedBox(height: context.ui.spacing.sm),
                AppButton(
                  ProductPricingKeys.saveMatrixPrices,
                  onPressed: widget.state.saving || hasErrors ? null : _save,
                  isLoading: widget.state.saving,
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}
