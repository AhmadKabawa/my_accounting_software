import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding_method.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import 'pos_controller.dart';

CurrencyDisplay posCurrency(PosController controller, int id) {
  final info = controller.currencies[id]!;
  return CurrencyDisplay(
    currencyId: id,
    decimalPlaces: info['decimal_places'] as int,
    label: info['code'] as String,
    roundingMethod: MoneyRoundingMethod.fromCode(
      info['rounding_method'] as String,
    ),
  );
}

Widget posMoney(
  PosController controller,
  Money money, {
  bool large = false,
  bool approx = false,
}) => AppBatchedMoneyText(
  money: money,
  keepNative: true,
  currency: posCurrency(controller, money.currencyId),
  textType: large ? AppTextType.amountKpi : AppTextType.amountTable,
  nativeApproximate: approx,
);

String posCurrencyName(PosController controller, int id) =>
    controller.currencies[id]?['code']?.toString() ??
    PosKeys.unknownCurrency.tr();

PosKeys posMethodKey(Object? method) => switch (method) {
  'CASH' => PosKeys.cash,
  'CARD' => PosKeys.card,
  'BANK_TRANSFER' => PosKeys.transfer,
  'E_WALLET' => PosKeys.wallet,
  _ => PosKeys.unknownMethod,
};

class PosAction extends StatelessWidget {
  const PosAction(
    this.label, {
    super.key,
    required this.onPressed,
    this.primary = false,
    this.large = false,
  });
  final AppKey label;
  final VoidCallback? onPressed;
  final bool primary, large;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: (large ? AppComponentSize.posPay : AppComponentSize.large).of(
      context,
    ),
    child: AppButton(
      label,
      onPressed: onPressed,
      size: AppButtonSize.large,
      variant: primary ? AppButtonVariant.primary : AppButtonVariant.outlined,
    ),
  );
}

Future<bool> posConfirm(BuildContext context, AppKey prompt) =>
    showConfirmDialog(
      context,
      titleKey: PosKeys.confirm,
      messageKey: prompt,
      confirmLabelKey: PosKeys.confirm,
      cancelLabelKey: PosKeys.cancel,
    );

Future<String?> posAmountDialog(
  BuildContext context,
  AppKey label,
  String initial,
) => showTransactionDialog<String>(
  context,
  (_) => _PosValueDialog(
    title: label,
    label: label,
    initial: initial,
    quantity: true,
  ),
);

Future<String?> posReasonDialog(
  BuildContext context, {
  required AppKey title,
  required AppKey label,
}) => showTransactionDialog<String>(
  context,
  (_) => _PosValueDialog(title: title, label: label, initial: ''),
);

class _PosValueDialog extends StatefulWidget {
  const _PosValueDialog({
    required this.title,
    required this.label,
    required this.initial,
    this.quantity = false,
  });

  final AppKey title;
  final AppKey label;
  final String initial;
  final bool quantity;

  @override
  State<_PosValueDialog> createState() => _PosValueDialogState();
}

class _PosValueDialogState extends State<_PosValueDialog> {
  late final value = TextEditingController(text: widget.initial);

  String get _normalized =>
      widget.quantity ? posNumber(value.text) : value.text.trim();

  bool get _valid {
    if (_normalized.isEmpty) return false;
    if (!widget.quantity) return true;
    try {
      return posDecimal(_normalized).sign > 0;
    } on FormatException {
      return false;
    }
  }

  void _finish() {
    if (_valid) Navigator.of(context).pop(_normalized);
  }

  @override
  void dispose() {
    value.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText(widget.title, type: AppTextType.titleLarge),
        context.ui.spacing.gap(AppSpacing.sm),
        AppTextField(
          controller: value,
          labelKey: widget.label,
          isRequired: true,
          textDirection: widget.quantity ? TextDirection.ltr : null,
          keyboardType: widget.quantity
              ? const TextInputType.numberWithOptions(decimal: true)
              : null,
          onChanged: (_) => setState(() {}),
          onSubmitted: _finish,
        ),
        if (widget.quantity && !_valid)
          AppText(
            PosKeys.invalidQuantity,
            type: AppTextType.bodySmall,
            color: Theme.of(context).colorScheme.error,
          ),
        context.ui.spacing.gap(AppSpacing.md),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: context.ui.spacing.sm,
          runSpacing: context.ui.spacing.xs,
          children: [
            AppButton(
              PosKeys.cancel,
              onPressed: () => Navigator.of(context).pop(),
              variant: AppButtonVariant.outlined,
              size: AppButtonSize.large,
            ),
            AppButton(
              PosKeys.confirm,
              onPressed: _valid ? _finish : null,
              size: AppButtonSize.large,
            ),
          ],
        ),
      ],
    ),
  );
}

class PosPicker<T> extends StatelessWidget {
  const PosPicker({
    super.key,
    required this.label,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.enabled = true,
    this.clearable = false,
  });
  final AppKey label;
  final List<AppEntityOption<T>> options;
  final T? selected;
  final ValueChanged<T?> onChanged;
  final bool enabled, clearable;
  @override
  Widget build(BuildContext context) => CoreEntityPickerField<T>(
    label: label.tr(context: context),
    options: options,
    selected: [if (selected != null) selected as T],
    clearable: clearable,
    enabled: enabled,
    onChanged: (values) => onChanged(values.isEmpty ? null : values.first),
  );
}

class PosNotice extends StatelessWidget {
  const PosNotice({super.key, required this.controller});

  final PosController controller;

  @override
  Widget build(BuildContext context) => BlocBuilder<PosController, int>(
    bloc: controller,
    builder: (context, _) {
      final notice = controller.notice;
      return Semantics(
        liveRegion: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!controller.online)
              const AppText(PosKeys.offline, type: AppTextType.titleSmall),
            if (notice != null)
              AppText(
                notice,
                type: AppTextType.titleSmall,
                color: Theme.of(context).colorScheme.error,
              ),
            if (controller.busy)
              const Align(
                alignment: AlignmentDirectional.centerStart,
                child: AppLoadingIndicator(),
              ),
          ],
        ),
      );
    },
  );
}
