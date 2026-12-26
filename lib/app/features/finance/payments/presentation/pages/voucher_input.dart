import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_input.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/pages/payment_vouchers_screen.dart';

class VoucherInput extends StatefulWidget {
  const VoucherInput(
    this.label,
    this.value,
    this.change, {
    super.key,
    this.code,
    this.error,
  });
  final K label;
  final K? error;
  final String value;
  final String? code;
  final ValueChanged<String> change;
  @override
  State<VoucherInput> createState() => _InputState();
}

class _InputState extends State<VoucherInput> {
  late final controller = TextEditingController(text: widget.value);
  @override
  void didUpdateWidget(VoucherInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (controller.text != widget.value) controller.text = widget.value;
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      widget.code == null
          ? AppTextField(
              controller: controller,
              labelKey: widget.label,
              onChanged: widget.change,
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppMoneyInput.amount(
                  controller: controller,
                  amountLabel: widget.label,
                  onAmountChanged: widget.change,
                ),
                AppText.raw(widget.code!),
              ],
            ),
      if (widget.error case final error?)
        AppText(error, color: Theme.of(context).colorScheme.error),
    ],
  );
}
