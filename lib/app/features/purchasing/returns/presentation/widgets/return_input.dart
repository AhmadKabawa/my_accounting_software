import 'package:accounting_software/app/core/foundation/formatters/fx_rate_input_formatter.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:flutter/material.dart';

import '../localization/return_keys.dart';

class ReturnInput extends StatefulWidget {
  const ReturnInput({
    super.key,
    required this.label,
    required this.value,
    required this.enabled,
    required this.changed,
    this.numeric = false,
    this.requiredField = false,
  });
  final ReturnKeys label;
  final String value;
  final bool enabled, numeric, requiredField;
  final ValueChanged<String> changed;

  @override
  State<ReturnInput> createState() => _ReturnInputState();
}

class _ReturnInputState extends State<ReturnInput> {
  late final _controller = TextEditingController(text: widget.value);

  @override
  void didUpdateWidget(covariant ReturnInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    final input = widget.numeric
        ? FxRateInputFormatter.ungroup(_controller.text)
        : _controller.text;
    if (input != widget.value) {
      _controller.text = widget.numeric
          ? FxRateInputFormatter.group(widget.value)
          : widget.value;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppTextField(
    controller: _controller,
    labelKey: widget.label,
    enabled: widget.enabled,
    isRequired: widget.requiredField,
    onChanged: widget.numeric
        ? (value) => widget.changed(FxRateInputFormatter.ungroup(value))
        : widget.changed,
    inputFormatters: widget.numeric ? const [FxRateInputFormatter()] : null,
    keyboardType: widget.numeric
        ? const TextInputType.numberWithOptions(decimal: true)
        : null,
    textDirection: widget.numeric ? TextDirection.ltr : null,
  );
}
