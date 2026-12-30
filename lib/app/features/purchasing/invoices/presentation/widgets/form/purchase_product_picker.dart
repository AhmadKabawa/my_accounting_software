import 'dart:async';

import 'package:flutter/material.dart';

import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/design_system/tokens/app_motion.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_row.dart';
import '../../../domain/purchase_invoice_reference_data.dart';
import '../../../domain/purchase_invoice_reference_repository.dart';
import '../../localization/purchase_entry_keys.dart';
import 'purchase_catalog_cards.dart';

class PurchaseProductPicker extends StatefulWidget {
  const PurchaseProductPicker({
    super.key,
    required this.references,
    required this.enabled,
    required this.onSelected,
    this.onCreate,
    this.scanner,
    this.inInvoice = const {},
    this.split = const {},
    this.needsCurrency = false,
  });

  final PurchaseInvoiceReferenceRepository references;
  final bool enabled, needsCurrency;
  final Set<int> inInvoice, split;
  final ValueChanged<PurchaseProductOption> onSelected;
  final VoidCallback? onCreate;
  final Widget? scanner;

  @override
  State<PurchaseProductPicker> createState() => _PurchaseProductPickerState();
}

class _PurchaseProductPickerState extends State<PurchaseProductPicker> {
  final _search = TextEditingController();
  final _products = <int, PurchaseProductOption>{};
  Set<int> _brands = {}, _types = {};
  PurchaseProductFilters? _choices;
  AppKey? _error, _filterError;
  Timer? _debounce;
  int _revision = 0, _page = 0;
  bool _more = false, _loading = true;

  @override
  void initState() {
    super.initState();
    _loadChoices();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _loadChoices() async {
    final result = await widget.references.productFilters();
    if (!mounted) return;
    setState(() {
      _filterError = null;
      result.fold((e) => _filterError = e.messageKey, (data) => _choices = data);
    });
  }

  void _restart({bool delayed = false}) {
    _debounce?.cancel();
    _revision++;
    setState(() {
      _page = 0;
      _products.clear();
      _error = null;
      _more = false;
      _loading = true;
    });
    if (delayed) {
      _debounce = Timer(AppMotionDuration.base.value, _load);
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    final request = ++_revision;
    if (!_loading) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    final requestedPage = _page + 1;
    final result = await widget.references.products(
      search: _search.text.trim(),
      page: requestedPage,
      brandIds: _brands,
      typeIds: _types,
    );
    if (!mounted || request != _revision) return;
    setState(() {
      _loading = false;
      result.fold((failure) => _error = failure.messageKey, (page) {
        _products.addEntries(page.items.map((item) => MapEntry(item.id, item)));
        _page = page.currentPage;
        _more = page.currentPage == requestedPage &&
            page.hasNextPage &&
            page.items.isNotEmpty;
      });
    });
  }

  Widget _filter(
    AppKey label,
    List<PurchaseFilterOption> choices,
    Set<int> selected,
    ValueChanged<Set<int>> change,
  ) => CoreEntityPickerField<int>.fromSource(
    label: label.tr(context: context),
    selected: selected.toList(),
    source: EntityPickerSource(
      options: [
        for (final item in choices)
          AppEntityOption(value: item.id, label: item.name),
      ],
    ),
    selectionMode: AppEntitySelectionMode.multi,
    singleLine: true,
    onChanged: (ids) {
      change(ids.toSet());
      _restart();
    },
  );

  Widget _retry(AppKey key, VoidCallback retry) => Column(
    children: [
      InlineBanner(messageKey: key, variant: InlineBannerVariant.error),
      AppButton(CommonKeys.retry, onPressed: retry),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final choices = _choices;
    final filtered = _brands.isNotEmpty || _types.isNotEmpty || _search.text.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.sm,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          spacing: context.ui.spacing.sm,
          runSpacing: context.ui.spacing.xs,
          children: [
            const AppText(PurchaseEntryKeys.browse, type: AppTextType.titleMedium),
            if (widget.onCreate != null)
              AppButton(
                PurchaseEntryKeys.newProduct,
                icon: AppIcons.add,
                size: AppButtonSize.small,
                variant: AppButtonVariant.outlined,
                onPressed: widget.onCreate,
              ),
          ],
        ),
        AppTextField(
          controller: _search,
          labelKey: PurchaseEntryKeys.searchProduct,
          textInputAction: TextInputAction.search,
          prefixIcon: AppIcons.search,
          onChanged: (_) => _restart(delayed: true),
          onSubmitted: () => _restart(),
        ),
        ?widget.scanner,
        if (choices != null && (choices.brands.isNotEmpty || choices.types.isNotEmpty))
          FormFieldRow(
            children: [
              if (choices.brands.isNotEmpty)
                _filter(PurchaseEntryKeys.brand, choices.brands, _brands, (v) => _brands = v),
              if (choices.types.isNotEmpty)
                _filter(PurchaseEntryKeys.productType, choices.types, _types, (v) => _types = v),
            ],
          ),
        if (_filterError case final error?) _retry(error, _loadChoices),
        if (widget.needsCurrency)
          const InlineBanner(messageKey: PurchaseEntryKeys.chooseCurrency),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            AppText.raw(
              PurchaseEntryKeys.productCount.tr(
                context: context,
                namedArgs: {'count': _products.length.toString()},
              ),
              type: AppTextType.bodySmall,
            ),
            if (filtered)
              AppButton(
                PurchaseEntryKeys.resetFilters,
                size: AppButtonSize.small,
                variant: AppButtonVariant.text,
                onPressed: () {
                  _brands = {};
                  _types = {};
                  _search.clear();
                  _restart();
                },
              ),
          ],
        ),
        if (_products.isNotEmpty)
          PurchaseCatalogCards(
            products: _products.values.toList(),
            inInvoice: widget.inInvoice,
            split: widget.split,
            onSelect: widget.enabled ? widget.onSelected : null,
          ),
        if (_loading)
          const AppSkeleton.card()
        else if (_error case final error?)
          _retry(error, _load)
        else if (_products.isEmpty)
          const AppText(PurchaseEntryKeys.noProducts)
        else if (_more)
          AppButton(
            PurchaseEntryKeys.moreProducts,
            variant: AppButtonVariant.outlined,
            onPressed: _load,
          ),
      ],
    );
  }
}
