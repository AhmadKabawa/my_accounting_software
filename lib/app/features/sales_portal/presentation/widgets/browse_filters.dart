import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import '../../domain/portal_catalog_models.dart';
import '../localization/portal_keys.dart';
import 'catalog_filters.dart';

extension on PortalCatalogQuery {
  Map<PortalKeys, Set<int>> get groups => {
    PortalKeys.category: categoryIds,
    PortalKeys.brand: brandIds,
    PortalKeys.size: sizeIds,
    PortalKeys.color: colorIds,
    PortalKeys.gender: genderIds,
    PortalKeys.age: ageGroupIds,
    PortalKeys.sport: sportIds,
    PortalKeys.season: seasonIds,
  };

  PortalCatalogQuery updateGroup(PortalKeys key, Set<int> ids) => switch (key) {
    PortalKeys.category => copyWith(categoryIds: ids),
    PortalKeys.brand => copyWith(brandIds: ids),
    PortalKeys.color => copyWith(colorIds: ids),
    PortalKeys.size => copyWith(sizeIds: ids),
    PortalKeys.gender => copyWith(genderIds: ids),
    PortalKeys.age => copyWith(ageGroupIds: ids),
    PortalKeys.sport => copyWith(sportIds: ids),
    PortalKeys.season => copyWith(seasonIds: ids),
    _ => this,
  };
}

Map<PortalKeys, List<PortalFacetOption>> _options(PortalFacets f) => {
  PortalKeys.category: f.categories,
  PortalKeys.brand: f.brands,
  PortalKeys.size: f.sizes,
  PortalKeys.color: f.colors,
  PortalKeys.gender: f.genders,
  PortalKeys.age: f.ageGroups,
  PortalKeys.sport: f.sports,
  PortalKeys.season: f.seasons,
};

List<FilterBarFilter> chips(
  BuildContext context,
  PortalCatalogQuery q,
  PortalFacets? f,
  ValueChanged<PortalCatalogQuery> apply,
) {
  final options = f == null
      ? <PortalKeys, List<PortalFacetOption>>{}
      : _options(f);
  return [
    for (final group in q.groups.entries)
      for (final id in group.value)
        FilterBarFilter(
          id: (group.key, id),
          label: group.key,
          value:
              options[group.key]?.where((e) => e.id == id).firstOrNull?.name ??
              '#$id',
          onRemove: () =>
              apply(q.updateGroup(group.key, {...group.value}..remove(id))),
        ),
    if (f?.priceVisible == true && q.priceMin != null)
      FilterBarFilter(
        id: PortalKeys.minPrice,
        label: PortalKeys.minPrice,
        value: q.priceMin!.amount.toString(),
        onRemove: () => apply(q.copyWith(clearPriceMin: true)),
      ),
    if (f?.priceVisible == true && q.priceMax != null)
      FilterBarFilter(
        id: PortalKeys.maxPrice,
        label: PortalKeys.maxPrice,
        value: q.priceMax!.amount.toString(),
        onRemove: () => apply(q.copyWith(clearPriceMax: true)),
      ),
    if (f?.availabilityFilterEnabled == true && q.onlyAvailable)
      FilterBarFilter(
        id: PortalKeys.onlyAvailable,
        label: PortalKeys.onlyAvailable,
        value: PortalKeys.available.tr(context: context),
        onRemove: () => apply(q.copyWith(onlyAvailable: false)),
      ),
  ];
}

class BrowseFilters extends StatefulWidget {
  const BrowseFilters({
    super.key,
    required this.facets,
    required this.query,
    required this.apply,
  });
  final PortalFacets facets;
  final PortalCatalogQuery query;
  final ValueChanged<PortalCatalogQuery> apply;
  @override
  State<BrowseFilters> createState() => _FiltersState();
}

class _FiltersState extends State<BrowseFilters> {
  late var draft = widget.query;
  late final min = TextEditingController(
    text: draft.priceMin?.amount.toString(),
  );
  late final max = TextEditingController(
    text: draft.priceMax?.amount.toString(),
  );
  bool invalid = false;
  @override
  void dispose() {
    min.dispose();
    max.dispose();
    super.dispose();
  }

  void submit() {
    final currency = widget.facets.priceVisible
        ? widget.facets.price?.min.currencyId
        : null;
    Money? parse(String value) {
      if (currency == null || value.trim().isEmpty) return null;
      final number = Decimal.tryParse(value.trim());
      if (number == null || number.sign < 0) throw const FormatException();
      return Money(number, currency);
    }

    try {
      final low = parse(min.text), high = parse(max.text);
      if (low != null && high != null && low.compareTo(high) > 0) {
        throw const FormatException();
      }
      widget.apply(
        draft.copyWith(
          priceMin: low,
          priceMax: high,
          clearPriceMin: low == null,
          clearPriceMax: high == null,
          onlyAvailable:
              widget.facets.availabilityFilterEnabled && draft.onlyAvailable,
        ),
      );
    } on FormatException {
      setState(() => invalid = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.facets;
    final price = f.priceVisible && f.price != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CatalogFilters(
          facets: {
            for (final entry in _options(f).entries)
              entry.key: EntityPickerSource<int>(
                canQuickAdd: false,
                options: [
                  for (final option in entry.value)
                    AppEntityOption(
                      value: option.id,
                      label: option.name,
                      code: option.count.toString(),
                    ),
                ],
              ),
          },
          selected: {
            for (final entry in draft.groups.entries)
              entry.key: entry.value.toList(),
          },
          change: (key, ids) =>
              setState(() => draft = draft.updateGroup(key, ids.toSet())),
          minimum: price ? min : null,
          maximum: price ? max : null,
          onlyAvailable: draft.onlyAvailable,
          onAvailable: f.availabilityFilterEnabled
              ? (v) => setState(() => draft = draft.copyWith(onlyAvailable: v))
              : null,
        ),
        if (invalid) const AppText(PortalKeys.rangeError),
        AppButton(PortalKeys.apply, onPressed: submit),
      ],
    );
  }
}
