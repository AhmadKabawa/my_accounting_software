import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/formatters/product_pricing_formatters.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';

class ProductPricingCostDialog {
  static Future<void> edit(
    BuildContext context,
    List<int> ids,
    int? variantId,
    ProductPricingCurrency currency,
  ) async {
    if (ids.isEmpty) return;
    final values = await showAppFormDialog<Map<String, String>>(
      context,
      (_) => _ProductCostForm(currency: currency, variantId: variantId),
    );
    if (values == null || !context.mounted) return;
    final cubit = context.read<ProductPricingCubit>();
    final preview = await cubit.previewCostChange(ids, values['amount']!);
    if (preview == null || !context.mounted) return;
    final stockRows = preview.where((row) {
      final quantity =
          ProductPricingFormatters.tryDecimal(row.quantityOnHand) ??
          Decimal.zero;
      return quantity.compareTo(Decimal.zero) > 0;
    }).toList();
    if (stockRows.isNotEmpty) {
      final totalQuantity = stockRows.fold<Decimal>(
        Decimal.zero,
        (total, row) =>
            total +
            (ProductPricingFormatters.tryDecimal(row.quantityOnHand) ??
                Decimal.zero),
      );
      final totalDelta = Money.sum(
        currency.id,
        stockRows.map(
          (row) => Money.fromRaw(row.valuationDelta ?? '0', currency.id),
        ),
      );
      final confirmed = await showConfirmDialog(
        context,
        titleKey: ProductPricingKeys.costPreviewTitle,
        messageKey: ProductPricingKeys.costPreview,
        messageArgs: {
          'quantity': totalQuantity.toString(),
          'delta': ProductPricingFormatters.formatLookupMoney(
            context,
            totalDelta.amount.toString(),
            currency,
          ),
        },
        severity: ConfirmDialogSeverity.warning,
      );
      if (!confirmed || !context.mounted) return;
    }
    if (variantId == null) {
      await cubit.setModelCost(
        values['amount']!,
        currency.id,
        values['reason']!,
      );
    } else {
      await cubit.setVariantCost(
        variantId,
        values['amount']!,
        currency.id,
        values['reason']!,
      );
    }
  }
}

class _ProductCostForm extends StatefulWidget {
  const _ProductCostForm({required this.currency, required this.variantId});
  final ProductPricingCurrency currency;
  final int? variantId;

  @override
  State<_ProductCostForm> createState() => _ProductCostFormState();
}

class _ProductCostFormState extends State<_ProductCostForm> {
  final _amount = TextEditingController();
  final _reason = TextEditingController();
  ProductPricingKeys? _error;

  @override
  void dispose() {
    _amount.dispose();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    try {
      if (!Money.parse(_amount.text.trim(), widget.currency.id).isPositive) {
        setState(() => _error = ProductPricingKeys.amountRequired);
        return;
      }
    } catch (_) {
      setState(() => _error = ProductPricingKeys.amountRequired);
      return;
    }
    if (_reason.text.trim().isEmpty) {
      setState(() => _error = ProductPricingKeys.reasonRequired);
      return;
    }
    Navigator.of(
      context,
    ).pop({'amount': _amount.text.trim(), 'reason': _reason.text.trim()});
  }

  @override
  Widget build(BuildContext context) => AppFormDialog(
    titleKey: ProductPricingKeys.costCorrectionTitle,
    onSave: _save,
    saveEnabled:
        _amount.text.trim().isNotEmpty && _reason.text.trim().isNotEmpty,
    dirty: _amount.text.trim().isNotEmpty || _reason.text.trim().isNotEmpty,
    errorKey: _error,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const InlineBanner(
          messageKey: ProductPricingKeys.costCorrectionWarning,
          variant: InlineBannerVariant.warning,
        ),
        AppTextField(
          controller: _amount,
          labelKey: ProductPricingKeys.cost,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textDirection: TextDirection.ltr,
          onChanged: (_) => setState(() => _error = null),
        ),
        AppTextField(
          controller: _reason,
          labelKey: ProductPricingKeys.reason,
          maxLines: 2,
          onChanged: (_) => setState(() => _error = null),
        ),
        Directionality(
          textDirection: TextDirection.ltr,
          child: AppText.raw(widget.currency.symbol ?? widget.currency.code),
        ),
      ],
    ),
  );
}
