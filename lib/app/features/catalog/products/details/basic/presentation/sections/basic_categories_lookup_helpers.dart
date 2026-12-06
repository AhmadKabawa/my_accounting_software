import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

List<CatalogLookup> buildCategoryPathOptions({
  required List<CatalogLookup> options,
  required List<CatalogLookup> knownCategories,
  required Map<int, String> knownNames,
}) {
  final byId = <int, CatalogLookup>{
    for (final item in knownCategories) item.id: item,
    for (final item in options) item.id: item,
    for (final entry in knownNames.entries)
      if (!knownCategories.any((item) => item.id == entry.key) &&
          !options.any((item) => item.id == entry.key))
        entry.key: CatalogLookup(id: entry.key, name: entry.value),
  };
  return [
    for (final item in byId.values)
      CatalogLookup(
        id: item.id,
        name: byId[item.parentId]?.name == null
            ? item.name
            : '${byId[item.parentId]!.name} › ${item.name}',
        code: item.code,
        parentId: item.parentId,
      ),
  ];
}

Map<int, String> buildCategoryNames({
  required Set<int> ids,
  required List<CatalogLookup> currentItems,
  required List<CatalogLookup> pathOptions,
  required Map<int, String> selectedNames,
}) {
  final names = <int, String>{};
  for (final id in ids) {
    CatalogLookup? item;
    for (final candidate in currentItems) {
      if (candidate.id == id) {
        item = candidate;
        break;
      }
    }
    if (item != null) {
      names[id] = item.name;
      continue;
    }
    final knownName = selectedNames[id];
    if (knownName != null) {
      names[id] = knownName;
      continue;
    }
    for (final candidate in pathOptions) {
      if (candidate.id == id) {
        names[id] = candidate.name.split(' › ').last;
        break;
      }
    }
  }
  return names;
}
