part of 'print_tab.dart';

extension _PrintFieldOptions on _PrintTabState {
  Widget _printFieldOptions(
    BuildContext context,
    PrintTabState state,
    PrintPricingView? prices,
  ) {
    final selection = state.selection;
    final lists = {
      for (final p in prices?.priceLists ?? const <ProductPricingPriceList>[])
        if (p.isActive) p.id: p.name,
    };
    final currencies = {
      for (final c
          in prices?.currenciesById.values ?? const <ProductPricingCurrency>[])
        if (c.isActive) c.id: c.label,
    };
    void change({
      int? previous,
      Set<int>? priceIds,
      Set<int>? currencyIds,
      ProductPrintColorMode? color,
      ProductPrintComponentMode? material,
      ProductPrintSizeMode? size,
    }) {
      final ids = priceIds ?? selection.priceListIds.toSet();
      final selectedCurrencies = currencyIds ?? selection.currencyIds.toSet();
      if (selectedCurrencies.isEmpty && ids.isNotEmpty && priceIds != null) {
        for (final list
            in (prices?.priceLists ?? const <ProductPricingPriceList>[]).where(
              (l) => ids.contains(l.id),
            )) {
          if (currencies.containsKey(list.currencyId)) {
            selectedCurrencies.add(list.currencyId);
          }
        }
      }
      unawaited(
        cubit.refresh(
          selection: ProductPrintSelection(
            previousListId: priceIds != null || currencyIds != null
                ? null : previous == 0 ? null : previous ?? selection.previousListId,
            priceListIds: ids.where(lists.containsKey),
            currencyIds: ids.isEmpty
                ? const []
                : selectedCurrencies.where(currencies.containsKey),
            colorMode: color ?? selection.colorMode,
            materialMode: material ?? selection.materialMode,
            sizeMode: size ?? selection.sizeMode,
          ),
        ),
      );
    }

    Widget choice<T>(
      AppKey title,
      T value,
      Map<T, AppKey> labels,
      ValueChanged<T> update,
    ) => AppCollapsible(
      header: AppText(title),
      child: AppChipSelect<T>(
        options: [
          for (final e in labels.entries)
            AppChipOption(
              value: e.key,
              label: e.value.tr(context: context),
            ),
        ],
        selected: {value},
        multiple: false,
        onChanged: (v) {
          if (v.isNotEmpty) update(v.first);
        },
      ),
    );
    Widget multiple(
      AppKey title,
      Map<int, String> items,
      List<int> selected,
      int max,
      ValueChanged<Set<int>> update,
    ) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(title),
        AppChipSelect<int>(
          options: [
            for (final entry in items.entries)
              AppChipOption(value: entry.key, label: entry.value),
          ],
          selected: selected.toSet(),
          maxSelected: max,
          onChanged: update,
        ),
      ],
    );

    return AppCard(
      child: Column(
        spacing: context.ui.spacing.md,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppText(K.printFields),
          for (final group
              in ProductPrintFields.registry.definitions
                  .map((field) => field.group)
                  .toSet())
            if (group != 'price' || cubit.loader.canReadPrices)
              AppChipSelect<String>(
                options: [
                  for (final field in ProductPrintFields.registry.definitions)
                    if (field.group == group &&
                        !{'colorParts', 'priceAll'}.contains(field.id))
                      AppChipOption(
                        value: field.id,
                        label: field.labelKey.tr(context: context),
                      ),
                ],
                selected: state.fields
                    .where(
                      (id) => ProductPrintFields.registry[id]?.group == group,
                    )
                    .toSet(),
                onChanged: (fields) => cubit.changeFields({
                  ...state.fields.where(
                    (id) => ProductPrintFields.registry[id]?.group != group,
                  ),
                  ...fields,
                }),
              ),
          if (state.fields.contains('color'))
            choice(ProductPrintKeys.color, selection.colorMode, {
              ProductPrintColorMode.name: K.nameOnly,
              ProductPrintColorMode.parts: K.parts,
              ProductPrintColorMode.partsWithPercentages: K.percent,
            }, (v) => change(color: v)),
          if (state.fields.contains('materials'))
            choice(
              ProductPrintKeys.materials,
              selection.materialMode,
              {
                ProductPrintComponentMode.names: K.nameOnly,
                ProductPrintComponentMode.namesWithPercentages: K.percent,
              },
              (v) => change(material: v),
            ),
          if (state.fields.contains('size'))
            choice(ProductPrintKeys.size, selection.sizeMode, {
              ProductPrintSizeMode.name: K.nameOnly,
              ProductPrintSizeMode.code: K.code,
            }, (v) => change(size: v)),
          if (cubit.loader.canReadPrices &&
              state.fields.any({'price', 'priceAll'}.contains)) ...[
            multiple(
              K.lists,
              lists,
              selection.priceListIds,
              5,
              (v) => change(priceIds: v),
            ),
            if (selection.priceListIds.length == 2 &&
                selection.currencyIds.length == 1 &&
                selection.priceListIds.every(lists.containsKey)) ...[
              const AppText(K.previousList),
              AppChipSelect<int>(
                multiple: false,
                selected: {selection.previousListId ?? 0},
                options: [
                  AppChipOption(value: 0, label: K.normalLists.tr(context: context)),
                  for (final id in selection.priceListIds)
                    AppChipOption(value: id, label: lists[id]!),
                ],
                onChanged: (ids) {
                  if (ids.isNotEmpty) change(previous: ids.first);
                },
              ),
            ],
            if (selection.priceListIds.isNotEmpty)
              multiple(
                K.currencies,
                currencies,
                selection.currencyIds,
                4,
                (v) => change(currencyIds: v),
              ),
            AppButton(
              K.noPrices,
              onPressed: selection.priceListIds.isEmpty
                  ? null
                  : () => change(priceIds: {}),
            ),
          ],
        ],
      ),
    );
  }
}
