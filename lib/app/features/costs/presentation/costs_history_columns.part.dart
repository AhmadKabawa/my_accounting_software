part of 'costs_history_list_config.dart';

final _columns = <DataTableColumn<CostAdjustment>>[
  DataTableColumn(
    labelKey: CostsKeys.targetId,
    priority: DataTableColumnPriority.primary,
    flex: 2,
    cellBuilder: (context, row) {
      final scope = _scopeLabel(context, row);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: context.ui.spacing.xs,
        children: [
          AppText.raw(_targetName(row), type: AppTextType.titleSmall),
          if (scope != null) AppText.raw(scope, type: AppTextType.bodySmall),
        ],
      );
    },
  ),
  DataTableColumn(
    labelKey: CostsKeys.date,
    cellBuilder: (_, row) => AppDateText(value: row.createdAt),
  ),
  if (AppConfig.productActivity)
    DataTableColumn(
      labelKey: CostsKeys.affectedVariants,
      cellBuilder: (_, row) => ValueOrDash(value: row.variantCount?.toString()),
    )
  else
    DataTableColumn(
      labelKey: CostsKeys.targetType,
      cellBuilder: (_, row) => AppText(_targetType(row.targetType)),
    ),
  DataTableColumn(
    labelKey: CostsKeys.oldCost,
    numeric: true,
    cellBuilder: (_, row) => _baseAmount(row, row.oldCostBase),
  ),
  DataTableColumn(
    labelKey: CostsKeys.newCost,
    numeric: true,
    cellBuilder: (_, row) => _baseAmount(row, row.newCostBase),
  ),
  DataTableColumn(
    labelKey: CostsKeys.inputCost,
    numeric: true,
    cellBuilder: (_, row) => costAmount(
      row.inputCost,
      currencyId: row.inputCurrencyId,
      decimalPlaces: row.inputCurrencyDecimalPlaces,
      increment: row.inputCurrencyRoundingIncrement,
      method: row.inputCurrencyRoundingMethod,
      code: row.inputCurrencyCode,
    ),
  ),
  DataTableColumn(
    labelKey: CostsKeys.reason,
    flex: 2,
    cellBuilder: (_, row) => ValueOrDash(value: row.reason),
  ),
];

String? _scopeLabel(BuildContext context, CostAdjustment row) {
  final scope = row.scope;
  if (scope == null) return null;
  final (key, arguments) = switch (scope.kind) {
    CostAdjustmentScopeKind.product => (
      CostsKeys.scopeWholeProduct,
      <String, String>{},
    ),
    CostAdjustmentScopeKind.colors when scope.colors.isNotEmpty => (
      CostsKeys.scopeColors,
      {'colors': scope.colors.join(' · ')},
    ),
    CostAdjustmentScopeKind.sizes when scope.sizes.isNotEmpty => (
      CostsKeys.scopeSizes,
      {'sizes': scope.sizes.join(' · ')},
    ),
    CostAdjustmentScopeKind.colorSize
        when scope.colors.isNotEmpty && scope.sizes.isNotEmpty =>
      (
        CostsKeys.scopeColorSizes,
        {'colors': scope.colors.join(' · '), 'sizes': scope.sizes.join(' · ')},
      ),
    _ => (null, <String, String>{}),
  };
  return key?.tr(context: context, namedArgs: arguments) ?? scope.sku;
}

Widget _baseAmount(CostAdjustment row, String? value) => costAmount(
  value,
  currencyId: 0,
  decimalPlaces: row.baseCurrencyDecimalPlaces,
  increment: row.baseCurrencyRoundingIncrement,
  method: row.baseCurrencyRoundingMethod,
);
