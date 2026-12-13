import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/repositories/product_barcodes_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/actions/pricing_price_cards_print_action.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/product_pricing_composer_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variants_section_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_overview_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';

/// Main sales-units screen; the variants editor opens on demand.
class ProductSalesUnitsBoard extends StatefulWidget {
  const ProductSalesUnitsBoard({super.key, required this.scope, required this.editor});

  /// Kept mounted while hidden so its drafts and the save bar keep working.
  final Widget editor;

  final ProductDetailsScope scope;

  @override
  State<ProductSalesUnitsBoard> createState() => _BoardState();
}

class _BoardState extends State<ProductSalesUnitsBoard> {
  Map<int, List<String>>? _barcodes;

  bool _editorOpen = false;
  bool _pending = false;
  ProductPricingCubit? _pricing;
  StreamSubscription<ProductDetailsEvent>? _events;

  bool get _canEdit => widget.scope.canManage && !widget.scope.readOnly;

  bool _can(String code) => sl<AccessCubit>().can(Permission(code));

  bool get _visible =>
      widget.scope.productId != null &&
      sl.isRegistered<AccessCubit>() &&
      sl.isRegistered<ProductPricingCubit>() &&
      (_can('pricing.manage') || _can('costs.view'));

  @override
  void initState() {
    super.initState();
    if (!_visible) return;
    _pricing = sl<ProductPricingCubit>(param1: widget.scope.productId!)..load();
    unawaited(_loadBarcodes());
    _events = widget.scope.events?.stream.listen((event) {
      if (event is! SaveCompleted || !mounted) return;
      setState(() => _pending = false);
      _pricing?.load();
      unawaited(_loadBarcodes());
    });
  }

  @override
  void dispose() {
    _events?.cancel();
    _pricing?.close();
    super.dispose();
  }

  void _setActive(Set<int> ids, bool active) {
    final section = widget.scope.registry.section(ProductSectionKey.variants);
    if (section is! VariantsSectionCubit) return;
    var changed = false;
    for (final row in [...section.state.rows]) {
      if (ids.contains(row.id) && row.isActive != active) {
        section.toggleActive(row.key);
        changed = true;
      }
    }
    if (changed) setState(() => _pending = true);
  }

  Future<void> _internalBarcodes(Set<int> ids) async {
    final section = widget.scope.ensure(
      ProductSectionKey.barcodes,
      () => ProductBarcodesSection(
        productId: widget.scope.productId!,
        repository: sl<ProductBarcodesRepository>(),
        previewHub: widget.scope.previewHub,
      ),
    ) as ProductBarcodesSection;
    if (!section.isDirty) await section.load();
    if (!mounted) return;
    var changed = false;
    for (final id in ids) {
      // Never replace an existing primary (factory) barcode.
      if (section.primaryOf(id) == null && section.useInternalAsPrimary(id)) {
        changed = true;
      }
    }
    if (changed) setState(() => _pending = true);
  }

  Widget _toolbar(BuildContext context, ProductPricingState state) {
    final ids = state.selectedVariantIds;
    Widget button(ProductPricingKeys key, VoidCallback onPressed) => AppButton(
      key,
      size: AppButtonSize.small,
      variant: AppButtonVariant.outlined,
      onPressed: onPressed,
    );
    return Wrap(
      spacing: context.ui.spacing.sm,
      runSpacing: context.ui.spacing.sm,
      children: [
        if (!widget.scope.readOnly && _can('pricing.manage'))
          button(ProductPricingKeys.newPricing, () => showProductPricingComposer(context)),
        if (_canEdit) ...[
          button(ProductPricingKeys.activate, () => _setActive(ids, true)),
          button(ProductPricingKeys.deactivate, () => _setActive(ids, false)),
          button(ProductPricingKeys.internalBarcode, () => _internalBarcodes(ids)),
        ],
        if (PricingPriceCardsPrintAction.isSupported)
          button(
            ProductPricingKeys.priceCards,
            () => PricingPriceCardsPrintAction.show(
              context,
              scope: widget.scope,
              state: state.copyWith(
                variants: state.variants.where((row) => ids.contains(row.variantId)).toList(),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _loadBarcodes() async {
    if (!sl.isRegistered<ProductBarcodesRepository>()) return;
    final result = await sl<ProductBarcodesRepository>().load(widget.scope.productId!);
    if (!mounted) return;
    setState(() {
      _barcodes = result.fold((_) => null, (data) {
        final codes = <int, List<String>>{};
        for (final entry in data.entries.where((item) => item.isActive)) {
          codes.putIfAbsent(entry.variantId, () => []).add(entry.barcode);
        }
        return codes;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final pricing = _pricing;
    if (pricing == null) return widget.editor;
    return BlocProvider.value(
      value: pricing,
      child: BlocBuilder<ProductPricingCubit, ProductPricingState>(
        builder: (context, state) {
          final gap = SizedBox(height: context.ui.spacing.sm);
          // Nothing to manage yet, or unsaved drafts: keep the editor in view.
          final forced = (!state.loading && state.variants.isEmpty) ||
              widget.scope.registry.dirtyKeys.contains(ProductSectionKey.variants);
          final showEditor = forced || _editorOpen;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (state.failure != null)
                InlineBanner(
                  messageKey: state.failure!.messageKey,
                  variant: InlineBannerVariant.error,
                ),
              if (_pending)
                const InlineBanner(
                  messageKey: ProductPricingKeys.pendingSave,
                  variant: InlineBannerVariant.info,
                ),
              if (state.selectedVariantIds.isNotEmpty) ...[
                _toolbar(context, state),
                gap,
              ],
              ProductPricingOverviewSection(
                state: state,
                canManage: !widget.scope.readOnly && _can('pricing.manage'),
                canViewCosts: _can('costs.view'),
                unified: true,
                barcodes: _barcodes,
              ),
              gap,
              if (_canEdit && !forced)
                AppButton(
                  _editorOpen ? ProductPricingKeys.closeEditor : ProductPricingKeys.openEditor,
                  variant: AppButtonVariant.secondary,
                  onPressed: () => setState(() => _editorOpen = !_editorOpen),
                ),
              Visibility(
                visible: showEditor,
                maintainState: true,
                child: widget.editor,
              ),
            ],
          );
        },
      ),
    );
  }
}
