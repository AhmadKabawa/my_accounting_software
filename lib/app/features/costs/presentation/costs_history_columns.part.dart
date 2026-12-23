part of 'costs_history_list_config.dart';

final _columns = <DataTableColumn<CostAdjustment>>[
  DataTableColumn(
    labelKey: CostsKeys.targetId,
    priority: DataTableColumnPriority.primary,
    flex: 2,
    cellBuilder: (_, row) =>
        AppText.raw(_targetName(row), type: AppTextType.titleSmall),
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

Widget _baseAmount(CostAdjustment row, String? value) => costAmount(
  value,
  currencyId: 0,
  decimalPlaces: row.baseCurrencyDecimalPlaces,
  increment: row.baseCurrencyRoundingIncrement,
  method: row.baseCurrencyRoundingMethod,
);
