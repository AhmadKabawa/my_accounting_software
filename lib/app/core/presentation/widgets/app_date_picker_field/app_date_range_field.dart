import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/date/date_only.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/keys/date_picker_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'app_date_picker_field.dart';

/// Inclusive calendar date filter. The owning query decides the business timezone.
class AppDateRangeField extends StatefulWidget {
  const AppDateRangeField({
    super.key,
    required this.value,
    required this.onChanged,
    this.label = DatePickerKeys.range,
    this.firstDate,
    this.lastDate,
    this.today,
    this.enabled = true,
  }) : _start = null,
       _end = null,
       _onDatesChanged = null;

  /// Preserves filters that permit a start or end date on its own.
  const AppDateRangeField.openEnded({
    super.key,
    required DateTime? start,
    required DateTime? end,
    required void Function(DateTime? start, DateTime? end) onDatesChanged,
    this.label = DatePickerKeys.range,
    this.firstDate,
    this.lastDate,
    this.today,
    this.enabled = true,
  }) : value = null,
       onChanged = null,
       _start = start,
       _end = end,
       _onDatesChanged = onDatesChanged;

  final DateTimeRange? value;
  final ValueChanged<DateTimeRange?>? onChanged;
  final DateTime? _start, _end;
  final void Function(DateTime? start, DateTime? end)? _onDatesChanged;

  DateTime? get _from => value?.start ?? _start;
  DateTime? get _through => value?.end ?? _end;
  bool get _hasDates => _from != null || _through != null;

  void _update(DateTime? start, DateTime? end) {
    if (_onDatesChanged case final update?) {
      update(start, end);
    } else {
      onChanged!(
        start == null || end == null
            ? null
            : DateTimeRange(start: start, end: end),
      );
    }
  }

  final AppKey label;
  final DateTime? firstDate, lastDate, today;
  final bool enabled;

  @override
  State<AppDateRangeField> createState() => _AppDateRangeFieldState();
}

class _AppDateRangeFieldState extends State<AppDateRangeField> {
  final _text = TextEditingController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _setText();
  }

  @override
  void didUpdateWidget(covariant AppDateRangeField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget._from != oldWidget._from ||
        widget._through != oldWidget._through) {
      _setText();
    }
  }

  void _setText() {
    final start = widget._from;
    final end = widget._through;
    _text.text = switch ((start, end)) {
      (final from?, final through?) => DatePickerKeys.rangeValue.tr(
        context: context,
        namedArgs: {
          'start': DateOnly.format(context, from),
          'end': DateOnly.format(context, through),
        },
      ),
      (final from?, null) => DatePickerKeys.fromValue.tr(
        context: context,
        namedArgs: {'date': DateOnly.format(context, from)},
      ),
      (null, final through?) => DatePickerKeys.throughValue.tr(
        context: context,
        namedArgs: {'date': DateOnly.format(context, through)},
      ),
      (null, null) => '',
    };
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    final first = DateOnly.normalize(widget.firstDate ?? DateTime(1900));
    final last = DateOnly.normalize(widget.lastDate ?? DateTime(2100, 12, 31));
    final today = DateOnly.normalize(widget.today ?? DateTime.now());
    final startOfMonth = DateTime(today.year, today.month);
    DateTime? start = widget._from;
    DateTime? end = widget._through;
    final result = await showAppFormDialog<(DateTime?, DateTime?)>(
      context,
      (_) => StatefulBuilder(
        builder: (context, setState) {
          Widget shortcut(AppKey label, DateTime from, DateTime until) =>
              AppButton(
                label,
                variant: AppButtonVariant.outlined,
                onPressed: from.isBefore(first) || until.isAfter(last)
                    ? null
                    : () {
                        setState(() {
                          start = from;
                          end = until;
                        });
                      },
              );
          final valid =
              (widget._onDatesChanged != null
                  ? start != null || end != null
                  : start != null && end != null) &&
              !(start?.isBefore(first) ?? false) &&
              !(end?.isAfter(last) ?? false) &&
              (start == null || end == null || !end!.isBefore(start!));
          return AppFormDialog(
            titleKey: widget.label,
            saveLabelKey: CommonKeys.confirm,
            saveEnabled: valid,
            onSave: () async {
              if (valid) Navigator.of(context).pop((start, end));
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: context.ui.spacing.md,
              children: [
                Wrap(
                  spacing: context.ui.spacing.sm,
                  runSpacing: context.ui.spacing.sm,
                  children: [
                    shortcut(DatePickerKeys.today, today, today),
                    shortcut(
                      DatePickerKeys.thisMonth,
                      startOfMonth,
                      DateTime(today.year, today.month + 1, 0),
                    ),
                    shortcut(
                      DatePickerKeys.previousMonth,
                      DateTime(today.year, today.month - 1),
                      DateTime(today.year, today.month, 0),
                    ),
                  ],
                ),
                AppDatePickerField(
                  label: DatePickerKeys.from,
                  clearable: widget._onDatesChanged != null,
                  value: start,
                  firstDate: first,
                  lastDate: last,
                  onChanged: (value) => setState(() {
                    start = value;
                    if (start != null && end != null && end!.isBefore(start!))
                      end = null;
                  }),
                ),
                AppDatePickerField(
                  label: DatePickerKeys.through,
                  clearable: widget._onDatesChanged != null,
                  value: end,
                  firstDate: first,
                  lastDate: last,
                  onChanged: (value) => setState(() => end = value),
                ),
              ],
            ),
          );
        },
      ),
    );
    if (mounted && result != null) widget._update(result.$1, result.$2);
  }

  @override
  Widget build(BuildContext context) => AppTextField(
    controller: _text,
    labelKey: widget.label,
    readOnly: true,
    enabled: widget.enabled,
    onTap: widget.enabled ? _open : null,
    suffix: AppIconButton(
      !widget._hasDates ? AppIcons.calendar : AppIcons.close,
      tooltipKey: !widget._hasDates
          ? DatePickerKeys.open
          : DatePickerKeys.clear,
      onPressed: !widget.enabled
          ? null
          : !widget._hasDates
          ? _open
          : () => widget._update(null, null),
    ),
  );
}
