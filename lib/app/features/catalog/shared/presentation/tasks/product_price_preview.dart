import '../../domain/manual_prices.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_text.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../../domain/product_variant_facts_repository.dart';
import 'product_price_keys.dart';
import 'product_task_keys.dart';

/// Read snapshot for an exact set of price inputs. B-78 returns current
/// effective prices in the selected list currency, not a future rounded price.
class ProductPricePreview {
  ProductPricePreview({
    required Set<int> ids,
    required this.listId,
    required this.currencyId,
    required this.branchId,
    required this.amount,
    required Map<int, ProductVariantFacts> facts,
    this.quotes = const {},
  }) : ids = Set.unmodifiable(ids),
       facts = Map.unmodifiable(facts);

  final Map<int, PriceQuote> quotes;
  int get outputCurrency => quotes.values.firstOrNull?.currency ?? currencyId;
  final Set<int> ids;
  final int listId;
  final int currencyId;
  final int? branchId;
  final Decimal amount;
  final Map<int, ProductVariantFacts> facts;

  bool matches({
    required Set<int> ids,
    required int? listId,
    required int? currencyId,
    required int? branchId,
    required Decimal? amount,
  }) =>
      this.listId == listId &&
      this.currencyId == currencyId &&
      this.branchId == branchId &&
      this.amount == amount &&
      this.ids.length == ids.length &&
      this.ids.containsAll(ids);

  Decimal? current(int id) {
    if (quotes.isNotEmpty) return quotes[id]?.current;
    final row = facts[id];
    return row?.priceCurrencyId == currencyId ? row?.price : null;
  }

  // No exchange-rate calculation or estimate of server rounding.
  Decimal? difference(int id) {
    if (quotes.isNotEmpty) return quotes[id]?.difference;
    final value = current(id);
    return value == null ? null : amount - value;
  }
}

class ProductPricePreviewTable extends StatelessWidget {
  const ProductPricePreviewTable({
    super.key,
    required this.preview,
    required this.labels,
    required this.currencyCode,
  });

  final ProductPricePreview preview;
  final Map<int, String> labels;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    Widget cell(Widget child) =>
        Padding(padding: context.ui.padding.all(AppSpacing.xs), child: child);

    Widget value(Decimal? amount) {
      if (amount == null) {
        return const AppText(
          ProductTaskKeys.unknownValue,
          type: AppTextType.bodySmall,
        );
      }
      final money = Money(amount, preview.outputCurrency);
      final raw = money.toPlainString();
      final point = raw.indexOf('.');
      final decimals = point < 0 ? 0 : raw.length - point - 1;
      if (decimals > MoneyRounding.maxDecimalPlaces) {
        return AppText.raw(raw, type: AppTextType.bodySmall);
      }
      return AppMoneyText(
        money: money,
        currency: CurrencyDisplay(
          currencyId: money.currencyId,
          decimalPlaces: decimals,
          label: currencyCode,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.xs,
      children: [
        const AppText(
          ProductPriceKeys.previewNote,
          type: AppTextType.bodySmall,
        ),
        Table(
          border: TableBorder(
            horizontalInside: BorderSide(
              color: context.ui.theme.colors.outlineVariant,
            ),
          ),
          children: [
            TableRow(
              children: [
                for (final label in const <AppKey>[
                  ProductPriceKeys.previewVariant,
                  ProductPriceKeys.previewCurrent,
                  ProductPriceKeys.previewRequested,
                  ProductPriceKeys.previewDifference,
                ])
                  cell(AppText(label, type: AppTextType.titleSmall)),
              ],
            ),
            for (final id in preview.ids)
              TableRow(
                children: [
                  cell(
                    AppText.raw(
                      labels[id] ?? '$id',
                      type: AppTextType.bodySmall,
                    ),
                  ),
                  cell(value(preview.current(id))),
                  cell(value(preview.quotes[id]?.proposed ?? preview.amount)),
                  cell(value(preview.difference(id))),
                ],
              ),
          ],
        ),
      ],
    );
  }
}
