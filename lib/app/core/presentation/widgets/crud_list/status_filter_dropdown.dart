import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';

/// The three standard states offered by [StatusFilterDropdown].
enum StatusFilterValue { all, active, inactive }

/// Shared searchable status filter. The all-statuses option is explicit and
/// the control cannot be cleared to an ambiguous null value.
class StatusFilterDropdown extends StatelessWidget {
  const StatusFilterDropdown({
    super.key,
    required this.value,
    required this.onChanged,
    required this.labelKey,
    required this.allStatusesKey,
    required this.activeKey,
    required this.inactiveKey,
  });

  final StatusFilterValue value;
  final ValueChanged<StatusFilterValue> onChanged;
  final AppKey labelKey;
  final AppKey allStatusesKey;
  final AppKey activeKey;
  final AppKey inactiveKey;

  AppKey _label(StatusFilterValue option) => switch (option) {
    StatusFilterValue.all => allStatusesKey,
    StatusFilterValue.active => activeKey,
    StatusFilterValue.inactive => inactiveKey,
  };

  @override
  Widget build(BuildContext context) => SearchableDropdown<StatusFilterValue>(
    options: StatusFilterValue.values,
    labelKey: labelKey,
    optionLabel: (option) => _label(option).tr(context: context),
    value: value,
    onChanged: (next) {
      if (next != null) onChanged(next);
    },
    clearable: false,
    mode: SearchableDropdownMode.panel,
  );
}
