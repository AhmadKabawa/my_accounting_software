import 'package:flutter/widgets.dart';

import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import '../../../domain/purchase_invoice_reference_data.dart';
import '../../../domain/purchase_invoice_reference_repository.dart';
import '../../localization/purchase_entry_keys.dart';
import 'purchase_picker_filters.dart';
import 'purchase_remote_picker.dart';

/// Product search with brand and type filters and an add action.
class PurchaseProductPicker extends StatefulWidget {
  const PurchaseProductPicker({
    super.key,
    required this.references,
    required this.enabled,
    required this.onSelected,
    this.onCreate,
  });

  final PurchaseInvoiceReferenceRepository references;
  final bool enabled;
  final ValueChanged<PurchaseProductOption> onSelected;
  final VoidCallback? onCreate;

  @override
  State<PurchaseProductPicker> createState() => _PurchaseProductPickerState();
}

class _PurchaseProductPickerState extends State<PurchaseProductPicker> {
  PurchaseProductFilters? _choices;

  @override
  void initState() {
    super.initState();
    _loadChoices();
  }

  Future<void> _loadChoices() async {
    final result = await widget.references.productFilters();
    if (!mounted) return;
    result.fold((_) {}, (found) => setState(() => _choices = found));
  }

  @override
  Widget build(BuildContext context) {
    final choices = _choices;
    final onCreate = widget.onCreate;
    return PurchaseRemotePicker<PurchaseProductOption>(
      labelKey: PurchaseEntryKeys.addProduct,
      enabled: widget.enabled,
      filters: [
        if (choices != null) ...[
          purchaseIdFilter<PurchaseProductOption>(
            id: 'brand',
            label: PurchaseEntryKeys.brand.tr(context: context),
            choices: [for (final c in choices.brands) (c.id, c.name)],
            idIn: (item) => item.brandId,
          ),
          purchaseIdFilter<PurchaseProductOption>(
            id: 'type',
            label: PurchaseEntryKeys.productType.tr(context: context),
            choices: [for (final c in choices.types) (c.id, c.name)],
            idIn: (item) => item.productTypeId,
          ),
        ],
      ],
      load: (search, page, filters) => widget.references.products(
        search: search,
        page: page,
        brandIds: purchaseFilterIds(filters, 'brand'),
        typeIds: purchaseFilterIds(filters, 'type'),
      ),
      idOf: (item) => item.id,
      nameOf: (item) => item.name,
      codeOf: (item) => item.modelCode,
      onSelected: widget.onSelected,
      addLabelKey: PurchaseEntryKeys.newProduct,
      onAdd: onCreate == null
          ? null
          : (_) async {
              onCreate();
              return null;
            },
    );
  }
}
