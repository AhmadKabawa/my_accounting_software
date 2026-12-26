import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/app_field_shell.dart';
import 'package:accounting_software/app/core/foundation/date/date_only.dart';
import 'package:accounting_software/app/core/localization/keys/date_picker_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field_style.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/app_enums.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_constraint.dart';

/// Read-only date input. Features must use this field rather than opening the
/// raw Material date picker themselves.
class AppDatePickerField extends StatelessWidget implements FormWidthAware {
  const AppDatePickerField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.firstDate,
    this.lastDate,
    this.errorText,
    this.validator,
    this.helper,
    this.enabled = true,
    this.clearable = false,
    this.isRequired = false,
    this.fieldWidth,
  });

  final AppKey label;
  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;
  final DateTime? firstDate;
  final DateTime? lastDate;
  final String? errorText;
  final String? Function(DateTime?)? validator;
  final AppKey? helper;
  final bool enabled;
  final bool clearable;
  final bool isRequired;

  @override
  final AppFieldWidth? fieldWidth;

  Future<void> _openPicker(BuildContext context) async {
    if (!enabled) return;
    final today = DateOnly.normalize(DateTime.now());
    final first = DateOnly.normalize(firstDate ?? DateTime(1900));
    final last = DateOnly.normalize(lastDate ?? DateTime(2100, 12, 31));
    assert(!first.isAfter(last), 'firstDate must not be after lastDate');
    final selected = value == null ? today : DateOnly.normalize(value!);
    final initial = selected.isBefore(first)
        ? first
        : selected.isAfter(last)
        ? last
        : selected;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
    );
    if (picked != null) onChanged(DateOnly.normalize(picked));
  }

  @override
  Widget build(BuildContext context) {
    final style = AppTextFieldStyle(context);
    final validationError = errorText ?? validator?.call(value);
    final decoration = style
        .decoration(
          standardBox: !style.isDense,
          suffix: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (clearable && value != null)
                AppIconButton(
                  AppIcons.close,
                  tooltipKey: DatePickerKeys.clear,
                  onPressed: enabled ? () => onChanged(null) : null,
                  color: style.iconColor,
                ),
              AppIconButton(
                AppIcons.calendar,
                tooltipKey: DatePickerKeys.open,
                onPressed: enabled ? () => _openPicker(context) : null,
                color: style.iconColor,
              ),
            ],
          ),
        )
        .copyWith(
          helperText: helper?.tr(context: context),
          errorText: validationError,
        );

    final field = TextFormField(
      key: ValueKey<String?>(
        value == null ? null : DateOnly.toApiString(value!),
      ),
      initialValue: value == null ? '' : DateOnly.format(context, value!),
      enabled: enabled,
      readOnly: true,
      onTap: enabled ? () => _openPicker(context) : null,
      validator: (_) => validationError,
      style: style.textStyle,
      decoration: decoration,
    );
    final localizedLabel = label.tr(context: context);
    return FormFieldConstraint.apply(
      fieldWidth,
      AppFieldShell(
        label: localizedLabel,
        isRequired: isRequired,
        child: Semantics(label: localizedLabel, child: field),
      ),
    );
  }
}
