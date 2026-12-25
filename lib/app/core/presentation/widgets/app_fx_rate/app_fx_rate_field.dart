import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../foundation/money/fx_rate.dart';
import '../../../localization/keys/money_keys.dart';
import '../../../localization/translations/app_key.dart';
import '../../design_system/responsive/extension/ui_extension.dart';
import '../app_button/app_button.dart';
import '../app_text/app_text.dart';
import '../app_text_field/app_text_field.dart';
import 'app_fx_rate_badge.dart';

/// Inline editor for a server-resolved quote. The owner retains currency and
/// document state, checks the server bounds, and owns the save action.
class AppFxRateField extends StatefulWidget {
  const AppFxRateField({
    super.key,
    required this.baseLabel,
    required this.options,
    required this.selection,
    required this.reason,
    required this.onChanged,
    required this.onReasonChanged,
    required this.canManual,
    this.enabled = true,
    this.loading = false,
    this.onAddRate,
  });

  final String baseLabel, reason;
  final FxRateOptions? options;
  final FxRateSelection? selection;
  final ValueChanged<FxRateSelection> onChanged;
  final ValueChanged<String> onReasonChanged;
  final bool canManual, enabled, loading;
  final VoidCallback? onAddRate;

  @override
  State<AppFxRateField> createState() => _AppFxRateFieldState();
}

class _AppFxRateFieldState extends State<AppFxRateField> {
  String get _rateText => widget.selection?.text ?? '';
  late final _rate = TextEditingController(text: _rateText);
  late final _reason = TextEditingController(text: widget.reason);
  late final _focus = FocusNode()..addListener(_selectOnFocus);

  void _selectOnFocus() {
    if (_focus.hasFocus) _selectAll();
  }

  void _selectAll() {
    if (widget.canManual && widget.enabled) {
      _rate.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _rate.text.length,
      );
    }
  }

  @override
  void didUpdateWidget(AppFxRateField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_rate.text != _rateText) _rate.text = _rateText;
    if (_reason.text != widget.reason) _reason.text = widget.reason;
  }

  @override
  void dispose() {
    _focus.dispose();
    _rate.dispose();
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.loading) return const AppText(MoneyKeys.loadingRate);
    final options = widget.options;
    if (options == null) {
      return Wrap(
        spacing: context.ui.spacing.sm,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const AppText(MoneyKeys.rateUnavailable),
          if (widget.onAddRate != null)
            AppButton(
              MoneyKeys.addRate,
              variant: AppButtonVariant.text,
              onPressed: widget.onAddRate,
            ),
        ],
      );
    }
    final side = widget.selection?.side ?? options.defaultSide;
    final manual = side == FxRateSide.manual;
    final bounds = {
      'min': formatFxRate(options.minimum),
      'max': formatFxRate(options.maximum),
      'percent': formatFxRate(options.deviationPercent),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.xs,
      children: [
        Row(
          children: [
            Directionality(
              textDirection: TextDirection.ltr,
              child: AppText.raw(
                MoneyKeys.rateEquation.tr(
                  context: context,
                  namedArgs: {'base': widget.baseLabel},
                ),
              ),
            ),
            SizedBox(width: context.ui.spacing.sm),
            Expanded(
              child: AppTextField(
                controller: _rate,
                focusNode: _focus,
                labelKey: MoneyKeys.rateValue,
                enabled: widget.enabled,
                readOnly: !widget.canManual,
                textDirection: TextDirection.ltr,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                ],
                onTap: _selectAll,
                onChanged: (value) =>
                    widget.onChanged(options.typed(value, side)),
              ),
            ),
            SizedBox(width: context.ui.spacing.sm),
            PopupMenuButton<FxRateSide>(
              enabled: widget.enabled,
              tooltip: MoneyKeys.chooseRateSide.tr(context: context),
              onSelected: (choice) =>
                  widget.onChanged(options.approved(choice)),
              itemBuilder: (_) => [
                for (final entry in options.quotes.entries)
                  PopupMenuItem(
                    value: entry.key,
                    child: AppFxRateBadge(side: entry.key, amount: entry.value),
                  ),
              ],
              child: AppFxRateBadge(side: side),
            ),
          ],
        ),
        if (!widget.canManual) const AppText(MoneyKeys.manualRateReadOnly),
        if (manual) ...[
          AppText.raw(
            MoneyKeys.manualRateBounds.tr(context: context, namedArgs: bounds),
          ),
          if (widget.selection case final selection?
              when !options.accepts(selection, canManual: widget.canManual))
            AppText.raw(
              MoneyKeys.manualRateInvalid.tr(
                context: context,
                namedArgs: bounds,
              ),
              color: context.ui.theme.colors.error,
            ),
          AppTextField(
            controller: _reason,
            labelKey: MoneyKeys.optionalRateReason,
            enabled: widget.enabled && widget.canManual,
            onChanged: widget.onReasonChanged,
          ),
        ],
      ],
    );
  }
}
