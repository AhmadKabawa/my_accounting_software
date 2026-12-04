part of 'app_lookup_picker.dart';

extension _AppLookupPickerSummary<T extends Object>
    on _AppLookupPickerState<T> {
  String get _summary {
    final selected = <T>[
      ...widget.selectedItems.where(widget.selectedValues.contains),
      ...widget.options.where(widget.selectedValues.contains),
    ];
    final unique = selected.toSet().toList(growable: false);
    final names = unique.take(_AppLookupPickerState._summaryNameLimit).map(widget.optionLabel).join('، ');
    final remaining = unique.length - _AppLookupPickerState._summaryNameLimit;
    final suffix = remaining > 0 ? ' +$remaining' : '';
    return '${CatalogUiKeys.selected.tr(context: context)}: ${widget.selectedValues.length}'
        '${names.isEmpty ? '' : ' · $names$suffix'}';
  }
}
