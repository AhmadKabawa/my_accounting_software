import 'package:flutter/widgets.dart';

import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import '../../../domain/purchase_invoice_reference_data.dart';
import '../../../domain/purchase_invoice_reference_repository.dart';
import '../../cubit/purchase_invoice_form_cubit.dart';
import '../../localization/purchase_entry_keys.dart';
import '../../localization/purchasing_invoice_keys.dart';
import '../../purchase_quick_create.dart';
import 'purchase_picker_filters.dart';
import 'purchase_remote_picker.dart';

/// Supplier search with a currency filter and an add action.
class PurchaseSupplierPicker extends StatefulWidget {
  const PurchaseSupplierPicker({
    super.key,
    required this.references,
    required this.cubit,
    required this.enabled,
    this.selectedId,
    this.selectedName,
  });

  final PurchaseInvoiceReferenceRepository references;
  final PurchaseInvoiceFormCubit cubit;
  final bool enabled;
  final int? selectedId;
  final String? selectedName;

  @override
  State<PurchaseSupplierPicker> createState() => _PurchaseSupplierPickerState();
}

class _PurchaseSupplierPickerState extends State<PurchaseSupplierPicker> {
  List<PurchaseCurrencyOption> _currencies = const [];

  @override
  void initState() {
    super.initState();
    _loadCurrencies();
  }

  /// Choices for the currency filter; the picker works without them.
  Future<void> _loadCurrencies() async {
    final result = await widget.references.currencies(search: '', page: 1);
    if (!mounted) return;
    result.fold((_) {}, (found) => setState(() => _currencies = found.items));
  }

  Future<PurchaseSupplierOption?> _create(BuildContext context) async {
    final created = await sl<PurchaseQuickCreate>().supplier(context);
    if (created != null && !widget.cubit.isClosed) {
      await widget.cubit.selectSupplier(created);
    }
    return created;
  }

  @override
  Widget build(BuildContext context) {
    final canCreate =
        sl.isRegistered<PurchaseQuickCreate>() &&
        sl<PurchaseQuickCreate>().canCreateSupplier;
    return PurchaseRemotePicker<PurchaseSupplierOption>(
      labelKey: PurchasingInvoiceKeys.supplier,
      enabled: widget.enabled,
      selectedId: widget.selectedId,
      selectedName: widget.selectedName,
      filters: [
        purchaseIdFilter<PurchaseSupplierOption>(
          id: 'currency',
          label: PurchasingInvoiceKeys.currency.tr(context: context),
          choices: [for (final c in _currencies) (c.id, c.code)],
          idIn: (item) => item.defaultCurrencyId,
        ),
      ],
      load: (search, page, filters) => widget.references.suppliers(
        search: search,
        page: page,
        currencyIds: purchaseFilterIds(filters, 'currency'),
      ),
      idOf: (item) => item.id,
      nameOf: (item) => item.name,
      onSelected: widget.cubit.selectSupplier,
      addLabelKey: PurchaseEntryKeys.newSupplier,
      onAdd: canCreate ? _create : null,
    );
  }
}
