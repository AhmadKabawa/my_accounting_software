import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';

export 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart'
    show AppEntityOption, AppEntitySelectionMode, AppEntityQueryChanged;

/// Feature-facing adapter for the shared entity picker, including remote search.
class AppEntityPickerAdapter<T> extends StatelessWidget {
  const AppEntityPickerAdapter({
    super.key,
    required this.options,
    required this.onChanged,
    this.selected,
    this.label,
    this.errorText,
    this.enabled = true,
    this.readOnly = false,
    this.isLoading = false,
    this.loadError,
    this.onRetry,
    this.onQueryChanged,
  });

  final List<AppEntityOption<T>> options;
  final ValueChanged<List<T>> onChanged;
  final List<T>? selected;
  final String? label;
  final String? errorText;
  final bool enabled;
  final bool readOnly;
  final bool isLoading;
  final String? loadError;
  final VoidCallback? onRetry;
  final AppEntityQueryChanged? onQueryChanged;

  @override
  Widget build(BuildContext context) => AppEntityPicker<T>(
    options: options,
    onChanged: onChanged,
    selected: selected,
    label: label,
    errorText: errorText,
    enabled: enabled,
    readOnly: readOnly,
    isLoading: isLoading,
    loadError: loadError,
    onRetry: onRetry,
    onQueryChanged: onQueryChanged,
  );
}
