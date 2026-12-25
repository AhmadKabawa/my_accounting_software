part of 'pricing_control_panel_action.dart';

Widget _withTargetPriceList(
  int? selectedId,
  List<ProductPricingPriceList> lists,
  Widget Function(ProductPricingPriceList list) builder,
) {
  final list = lists.where((item) => item.id == selectedId).firstOrNull;
  return list == null
      ? const SalesUnitsPanelForm(
          children: [AppText(SalesUnitsPanelKeys.choosePriceList)],
        )
      : builder(list);
}

class _PriceListTargetPicker extends StatelessWidget {
  const _PriceListTargetPicker({
    required this.lists,
    required this.selectedId,
    required this.onChanged,
  });
  final List<ProductPricingPriceList> lists;
  final int? selectedId;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const AppText(SalesUnitsPanelKeys.choosePriceList),
      ProductPriceListField(
        options: [
          for (final item in lists)
            AppEntityOption(value: item.id, label: item.name),
        ],
        selectedId: selectedId,
        onChanged: onChanged,
      ),
    ],
  );
}
