import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';

/// Reuses each column's value and label in the phone layout.
Widget costRecordCard<T>(
  BuildContext context,
  T row,
  List<DataTableColumn<T>> columns,
) {
  final ui = context.ui;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      columns.first.cellBuilder(context, row),
      for (final column in columns.skip(1))
        Padding(
          padding: EdgeInsets.only(top: ui.spacing.xs),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: AppText(
                  column.labelKey,
                  type: AppTextType.labelSmall,
                  color: ui.theme.colors.onSurfaceVariant,
                ),
              ),
              SizedBox(width: ui.spacing.sm),
              Expanded(flex: 2, child: column.cellBuilder(context, row)),
            ],
          ),
        ),
    ],
  );
}

Widget costAmount(
  String? value, {
  required int currencyId,
  required int decimalPlaces,
  required String increment,
  required String method,
  String? code,
  bool useDisplayPreferences = false,
}) {
  if (value == null) return const AppText(CommonKeys.noValue);
  final rounding = MoneyRounding.fromCurrencyRow(
    decimalPlaces: decimalPlaces,
    roundingIncrement: increment,
    roundingMethod: method,
  );
  final money = Money.fromRaw(value, currencyId);
  final display = CurrencyDisplay.fromRounding(
    rounding,
    currencyId: currencyId,
    label: code,
  );
  return useDisplayPreferences
      ? AppBatchedMoneyText(money: money, currency: display)
      : AppMoneyText(money: money.rounded(rounding), currency: display);
}
