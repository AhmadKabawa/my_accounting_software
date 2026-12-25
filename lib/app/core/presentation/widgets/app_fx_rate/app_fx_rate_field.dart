import 'package:flutter/material.dart';

import '../../../foundation/formatters/fx_rate_input_formatter.dart';
import '../../../foundation/money/fx_rate.dart';
import '../../../localization/keys/money_keys.dart';
import '../../../localization/translations/app_key.dart';
import '../../design_system/responsive/extension/ui_extension.dart';
import '../../design_system/responsive/engine/app_enums.dart';
import '../app_button/app_button.dart';
import '../app_chip_select/app_chip_select.dart';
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
    this.legacyRate,
    this.loadError,
  });

  final String baseLabel, reason;
  final FxRateOptions? options;
  final FxRateSelection? selection, legacyRate;
  final AppKey? loadError;
  final ValueChanged<FxRateSelection> onChanged;
  final ValueChanged<String> onReasonChanged;
  final bool canManual, enabled, loading;
  final VoidCallback? onAddRate;

  @override
  State<AppFxRateField> createState() => _AppFxRateFieldState();
}

class _AppFxRateFieldState extends State<AppFxRateField> {
  FxRateSelection? get _currentSelection {
    final options = widget.options;
    return widget.selection ??
        (options == null
            ? widget.legacyRate
            : options.approved(options.defaultSide));
  }

  String get _rateText =>
      FxRateInputFormatter.group(_currentSelection?.text ?? '');
  late final _rate = TextEditingController(text: _rateText);
  late final _reason = TextEditingController(text: widget.reason);
  late final _focus = FocusNode()..addListener(_selectOnFocus);

  bool get _editable =>
      widget.enabled &&
      !widget.loading &&
      widget.canManual &&
      widget.legacyRate == null &&
      widget.loadError == null;

  void _selectOnFocus() {
    if (_focus.hasFocus) _selectAll();
  }

  void _selectAll() {
    if (_editable) {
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
    final options = widget.options;
    final side = _currentSelection?.side ?? FxRateSide.manual;
    final noRate =
        options == null &&
        widget.legacyRate == null &&
        !widget.loading &&
        widget.loadError == null;
    final manual = side == FxRateSide.manual && _editable;
    final bounds = options == null
        ? null
        : {
            'min': formatFxRate(options.minimum),
            'max': formatFxRate(options.maximum),
            'percent': formatFxRate(options.deviationPercent),
          };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.xs,
      children: [
        Wrap(
          spacing: context.ui.spacing.sm,
          runSpacing: context.ui.spacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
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
                SizedBox(
                  width: AppFieldWidth.small.of(context),
                  child: AppTextField(
                    controller: _rate,
                    focusNode: _focus,
                    labelKey: MoneyKeys.rateValue,
                    enabled: widget.enabled && !widget.loading,
                    readOnly: !_editable,
                    textDirection: TextDirection.ltr,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: const [FxRateInputFormatter()],
                    onTap: _selectAll,
                    onChanged: (text) {
                      final value = FxRateInputFormatter.ungroup(text);
                      widget.onChanged(
                        options?.typed(value, side) ??
                            FxRateSelection(FxRateSide.manual, value),
                      );
                    },
                  ),
                ),
              ],
            ),
            if (options != null)
              Semantics(
                label: MoneyKeys.chooseRateSide.tr(context: context),
                child: AppChipSelect<FxRateSide>(
                  multiple: false,
                  small: true,
                  enabled: widget.enabled && !widget.loading,
                  options: [
                    for (final entry in options.quotes.entries)
                      AppChipOption(
                        value: entry.key,
                        label: MoneyKeys.rateWithSide.tr(
                          context: context,
                          namedArgs: {
                            'side': fxRateSideLabel(entry.key)
                                .tr(context: context),
                            'rate': FxRateInputFormatter.group(
                              formatFxRate(entry.value),
                            ),
                          },
                        ),
                      ),
                  ],
                  selected: {if (side != FxRateSide.manual) side},
                  // Tapping the active chip empties the set: keep the choice.
                  onChanged: (sides) {
                    if (sides.isNotEmpty) {
                      widget.onChanged(options.approved(sides.first));
                    }
                  },
                ),
              ),
            if (options == null || side == FxRateSide.manual)
              AppFxRateBadge(side: side),
          ],
        ),
        if (widget.loading) const AppText(MoneyKeys.loadingRate),
        if (widget.loadError case final error?) AppText(error),
        if (noRate)
          Wrap(
            spacing: context.ui.spacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const AppText(MoneyKeys.noApprovedRate),
              if (widget.onAddRate != null)
                AppButton(
                  MoneyKeys.addRate,
                  variant: AppButtonVariant.text,
                  onPressed: widget.onAddRate,
                ),
            ],
          ),
        if (!widget.canManual && !widget.loading)
          AppText(
            options == null
                ? MoneyKeys.manualRatePermission
                : MoneyKeys.manualRateReadOnly,
          ),
        if (manual) ...[
          if (bounds == null)
            const AppText(MoneyKeys.manualRateWithoutReference)
          else
            AppText.raw(
              MoneyKeys.manualRateBounds.tr(
                context: context,
                namedArgs: bounds,
              ),
            ),
          if (widget.selection case final selection?
              when !(options?.accepts(selection, canManual: widget.canManual) ??
                  selection.isValidManual))
            AppText.raw(
              bounds == null
                  ? MoneyKeys.manualRatePositive.tr(context: context)
                  : MoneyKeys.manualRateInvalid.tr(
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
