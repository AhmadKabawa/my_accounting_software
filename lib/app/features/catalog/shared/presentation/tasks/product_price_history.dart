import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import '../../domain/manual_prices.dart';
import 'product_price_keys.dart';
import 'product_task_keys.dart';

class ProductPriceHistory extends StatefulWidget {
  const ProductPriceHistory({super.key, required this.prices, required this.product,
    required this.variant, required this.list, required this.names,
    required this.currencies, required this.lists, required this.allowed});
  final ManualPrices prices;
  final int product;
  final int? variant, list;
  final Map<int, String> names, currencies, lists;
  final bool Function() allowed;

  @override
  State<ProductPriceHistory> createState() => _ProductPriceHistoryState();
}

class _ProductPriceHistoryState extends State<ProductPriceHistory> {
  final _rows = <PriceChange>[];
  bool _busy = false, _more = true, _loaded = false;
  AppKey? _failure;

  Future<void> _load() async {
    if (_busy || !_more || !widget.allowed()) return;
    setState(() { _busy = true; _failure = null; });
    final result = await widget.prices.history(widget.product,
      variant: widget.variant, list: widget.list, before: _rows.lastOrNull?.auditId);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (!widget.allowed()) {
        _rows.clear();
        return;
      }
      result.fold((e) => _failure = e.messageKey, (rows) {
        _loaded = true;
        _more = rows.length == 25;
        _rows.addAll(rows);
      });
    });
  }

  String get _unknown => ProductTaskKeys.unknownValue.tr(context: context);
  String _amount(String? value, int? currency) =>
      value == null ? _unknown : '$value ${widget.currencies[currency] ?? currency ?? _unknown}';

  @override
  Widget build(BuildContext context) => !widget.allowed() ? const SizedBox.shrink() : Column(
    crossAxisAlignment: CrossAxisAlignment.start, spacing: context.ui.spacing.sm,
    children: [
      if (_loaded) const AppText(ProductPriceKeys.history),
      if (_loaded && _rows.isEmpty) const AppText(ProductPriceKeys.noHistory),
      for (final row in _rows)
        AppText.raw(ProductPriceKeys.change.tr(context: context, namedArgs: {
          'time': '${MaterialLocalizations.of(context).formatShortDate(row.at.toLocal())} '
              '${TimeOfDay.fromDateTime(row.at.toLocal()).format(context)}',
          'variant': widget.names[row.variant] ?? '#${row.variant}',
          'list': widget.lists[row.list] ?? '#${row.list}',
          'actor': row.actor ?? _unknown,
          'old': _amount(row.oldAmount, row.oldCurrency),
          'new': _amount(row.newAmount, row.newCurrency),
        })),
      if (_failure case final failure?) AppText(failure),
      if (_more) AppButton(_loaded ? ProductPriceKeys.more : ProductPriceKeys.history,
        variant: AppButtonVariant.outlined, isLoading: _busy, onPressed: _busy ? null : _load),
    ],
  );
}
