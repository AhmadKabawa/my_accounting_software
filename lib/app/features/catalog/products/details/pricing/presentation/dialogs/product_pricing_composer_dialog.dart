import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';

Future<void> showProductPricingComposer(BuildContext context) {
  final cubit = context.read<ProductPricingCubit>();
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => BlocProvider.value(value: cubit, child: const _Composer()),
  );
}

/// Creates prices: pick the list, then the variants, then the amount.
class _Composer extends StatefulWidget {
  const _Composer();

  @override
  State<_Composer> createState() => _ComposerState();
}

class _ComposerState extends State<_Composer> {
  final _amount = TextEditingController();
  int? _listId;
  int? _currencyId;
  String _scope = 'all';
  String? _group;
  int? _initialListId;
  int? _initialCurrencyId;
  String _initialScope = 'all';

  @override
  void initState() {
    super.initState();
    final state = context.read<ProductPricingCubit>().state;
    _listId = state.selectedPriceList?.id;
    _currencyId = state.baseCurrency?.id;
    if (state.selectedVariantIds.isNotEmpty) _scope = 'selected';
    _initialListId = _listId;
    _initialCurrencyId = _currencyId;
    _initialScope = _scope;
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  List<int> _ids(ProductPricingState state) => [
    for (final row in state.variants)
      if (switch (_scope) {
        'selected' => state.selectedVariantIds.contains(row.variantId),
        'color' => _group != null && row.colorName == _group,
        'size' => _group != null && row.sizeName == _group,
        _ => true,
      })
        row.variantId,
  ];

  bool _valid(ProductPricingState state) {
    final list = state.priceLists.where((item) => item.id == _listId).firstOrNull;
    final currencyId = _currencyId;
    if (list == null || state.baseCurrency == null || currencyId == null || _ids(state).isEmpty) return false;
    try {
      return Money.parse(_amount.text.trim(), currencyId).isPositive;
    } catch (_) {
      return false;
    }
  }

  Future<void> _save() async {
    final cubit = context.read<ProductPricingCubit>();
    final list = cubit.state.priceLists.where((item) => item.id == _listId).firstOrNull;
    final currencyId = _currencyId;
    if (list == null || cubit.state.baseCurrency == null || currencyId == null) return;
    await cubit.setPrice(_ids(cubit.state), _amount.text.trim(), priceListId: _listId, currencyId: currencyId);
    if (mounted && cubit.state.failure == null) Navigator.pop(context, true);
  }

  Widget _choice<T extends Object>(
    AppKey labelKey,
    Map<T, String> items,
    T? value,
    ValueChanged<T> onPick,
  ) => SearchableDropdown<T>(
    options: items.keys.toList(growable: false),
    labelKey: labelKey,
    optionLabel: (key) => items[key] ?? '',
    value: value,
    mode: SearchableDropdownMode.panel,
    clearable: false,
    showAllOption: false,
    onChanged: (next) {
      if (next != null) setState(() => onPick(next));
    },
  );

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<ProductPricingCubit, ProductPricingState>(
        builder: (context, state) {
          String label(AppKey key) => key.tr(context: context);
          _currencyId ??= state.baseCurrency?.id;
          final ids = _ids(state).toSet();
          final manual = (state.pricesByPriceList[_listId] ?? const [])
              .where((row) => ids.contains(row.variantId) && row.manualPrice != null)
              .length;
          final groups = <String, String>{};
          for (final row in state.variants) {
            final name = _scope == 'color' ? row.colorName : row.sizeName;
            if (name != null) groups[name] = name;
          }
          final gap = SizedBox(height: context.ui.spacing.md);
          return AppFormDialog(
            titleKey: ProductPricingKeys.newPricing,
            onSave: _save,
            saveEnabled: _valid(state),
            busy: state.saving,
            dirty: _amount.text.trim().isNotEmpty ||
                _listId != _initialListId ||
                _currencyId != _initialCurrencyId ||
                _scope != _initialScope ||
                _group != null,
            errorKey: state.failure?.messageKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _choice<int>(
                  ProductPricingKeys.priceList,
                  {for (final list in state.priceLists) list.id: '${list.name} (${list.currencyCode})'},
                  _listId,
                  (value) => _listId = value,
                ),
                gap,
                _choice<int>(
                  ProductPricingKeys.currency,
                  {for (final currency in state.currenciesById.values.where((item) => item.isActive)) currency.id: '${currency.label} (${currency.code})'},
                  _currencyId,
                  (value) => _currencyId = value,
                ),
                if (_currencyId != null && _currencyId != state.baseCurrency?.id) ...[
                  gap,
                  const AppText(ProductPricingKeys.fixedNonBaseWarning),
                ],
                gap,
                AppText(ProductPricingKeys.pricingScope),
                AppChipSelect<String>(
                  multiple: false,
                  selected: {_scope},
                  options: [
                    AppChipOption(value: 'all', label: label(ProductPricingKeys.marketCostScopeAll)),
                    if (state.selectedVariantIds.isNotEmpty)
                      AppChipOption(value: 'selected', label: label(ProductPricingKeys.marketCostScopeSelected)),
                    AppChipOption(value: 'color', label: label(ProductPricingKeys.marketCostScopeColor)),
                    AppChipOption(value: 'size', label: label(ProductPricingKeys.marketCostScopeSize)),
                  ],
                  onChanged: (values) => setState(() {
                    if (values.isNotEmpty) _scope = values.first;
                    _group = null;
                  }),
                ),
                if (_scope == 'color' || _scope == 'size') ...[
                  gap,
                  _choice<String>(
                    _scope == 'color'
                        ? ProductPricingKeys.marketCostScopeColor
                        : ProductPricingKeys.marketCostScopeSize,
                    groups,
                    _group,
                    (value) => _group = value,
                  ),
                ],
                gap,
                AppTextField(
                  controller: _amount,
                  labelKey: ProductPricingKeys.price,
                  textDirection: TextDirection.ltr,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => setState(() {}),
                ),
                gap,
                AppText.raw(ProductPricingKeys.composerImpact.tr(
                  context: context,
                  namedArgs: {'count': '${ids.length}', 'manual': '$manual'},
                )),
              ],
            ),
          );
        },
      );
}
