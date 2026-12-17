part of 'pricing_control_panel_action.dart';

Widget _withTargetPriceList(
  ValueNotifier<int?> selectedId,
  List<ProductPricingPriceList> lists,
  Widget Function(ProductPricingPriceList list) builder,
) => ValueListenableBuilder<int?>(
  valueListenable: selectedId,
  builder: (context, id, _) {
    final list = lists.where((item) => item.id == id).firstOrNull;
    return list == null
        ? const AppText(SalesUnitsPanelKeys.choosePriceList)
        : builder(list);
  },
);

class _PriceListTargetPicker extends StatelessWidget {
  const _PriceListTargetPicker({required this.lists, required this.selectedId});
  final List<ProductPricingPriceList> lists;
  final ValueNotifier<int?> selectedId;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppText(SalesUnitsPanelKeys.choosePriceList),
      ValueListenableBuilder<int?>(
        valueListenable: selectedId,
        builder: (context, id, _) => AppChipSelect<int>(
          searchable: true,
          multiple: false,
          options: [
            for (final item in lists)
              AppChipOption(value: item.id, label: item.name),
          ],
          selected: id == null ? const {} : {id},
          onChanged: (values) => selectedId.value = values.firstOrNull,
        ),
      ),
    ],
  );
}

