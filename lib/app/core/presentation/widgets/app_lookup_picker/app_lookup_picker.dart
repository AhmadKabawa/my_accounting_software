import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/localization/keys/catalog_ui_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/app_enums.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/screen_engine.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown_style.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';

part 'app_lookup_picker_state.dart';
part 'app_lookup_multi_panel.dart';

const _summaryNameLimit = 2;

enum AppLookupSelectionMode { single, multiple }

/// Controlled lookup field. Multiple selection is staged until Done.
class AppLookupPicker<T extends Object> extends StatefulWidget {
  const AppLookupPicker({
    super.key,
    required this.options,
    required this.labelKey,
    required this.optionLabel,
    required this.mode,
    this.value,
    this.selectedValues = const {},
    this.selectedItems = const [],
    this.onChanged,
    this.onMultiChanged,
    this.optionSubtitle,
    this.onQueryChanged,
    this.filterLocally = false,
    this.loading = false,
    this.errorKey,
    this.emptyKey = CatalogUiKeys.noOptions,
    this.clearable = true,
    this.enabled = true,
    this.readOnly = false,
    this.maxSelected,
    this.onRetry,
    this.onAddNew,
  });

  final List<T> options;
  final AppKey labelKey;
  final String Function(T) optionLabel;
  final String? Function(T)? optionSubtitle;
  final AppLookupSelectionMode mode;
  final T? value;
  final Set<T> selectedValues;
  final List<T> selectedItems;
  final ValueChanged<T?>? onChanged;
  final ValueChanged<Set<T>>? onMultiChanged;
  final ValueChanged<String>? onQueryChanged;
  final bool filterLocally;
  final bool loading;
  final AppKey? errorKey;
  final AppKey emptyKey;
  final bool clearable;
  final bool enabled;
  final bool readOnly;
  final int? maxSelected;
  final VoidCallback? onRetry;
  final WidgetBuilder? onAddNew;

  String displaySummary(BuildContext context) {
    final selected = <T>[
      ...selectedItems.where(selectedValues.contains),
      ...options.where(selectedValues.contains),
    ];
    final unique = selected.toSet().toList(growable: false);
    final names = unique.take(_summaryNameLimit).map(optionLabel).join('، ');
    final remaining = unique.length - _summaryNameLimit;
    final suffix = remaining > 0 ? ' +$remaining' : '';
    return '${CatalogUiKeys.selected.tr(context: context)}: ${selectedValues.length}'
        '${names.isEmpty ? '' : ' · $names$suffix'}';
  }

  @override
  State<AppLookupPicker<T>> createState() => _AppLookupPickerState<T>();
}
