import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';

/// One picker filter over `(id, label)` choices. [idIn] reads the matching id
/// from a loaded item; an item added on the spot has none and stays visible.
AppEntityFilter<int> purchaseIdFilter<T>({
  required String id,
  required String label,
  required Iterable<(int, String)> choices,
  required int? Function(T item) idIn,
}) => AppEntityFilter<int>(
  id: id,
  label: label,
  values: [
    for (final (value, name) in choices)
      AppEntityFilterValue<int>(
        id: '$value',
        label: name,
        matches: (option) {
          final item = option.data;
          return item is! T || idIn(item) == value;
        },
      ),
  ],
);

Set<int> purchaseFilterIds(Map<String, Set<String>> filters, String id) => {
  for (final value in filters[id] ?? const <String>{}) ?int.tryParse(value),
};
