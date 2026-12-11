import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_collapsible/app_collapsible.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/barcode_matrix_binding.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcodes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_matrix_panel.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_variant_card.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/localization/product_publish_keys.dart';

class BarcodesBlockContent extends StatefulWidget {
  const BarcodesBlockContent({
    super.key,
    required this.section,
    required this.readOnly,
    required this.hasUnsavedVariants,
    required this.errorsByVariant,
    required this.isSaving,
    required this.onSave,
    required this.bulkRequestedCount,
    required this.barcodeTypes,
    required this.controllerFor,
    required this.barcodeTypeFor,
    required this.isManualType,
    required this.onBarcodeTypeChanged,
    required this.onBarcodeChanged,
    required this.onAddFactory,
    required this.onGenerateInternal,
    required this.onGenerateInternalForEmpty,
    required this.advancedVariantId,
    required this.onAdvancedVariantChanged,
  });

  final ProductBarcodesSection section;
  final bool readOnly;
  final bool hasUnsavedVariants;
  final Map<int, AppKey> errorsByVariant;
  final bool isSaving;
  final Future<void> Function()? onSave;
  final int? bulkRequestedCount;
  final List<String> barcodeTypes;
  final TextEditingController Function(int variantId) controllerFor;
  final String Function(int variantId) barcodeTypeFor;
  final bool Function(int variantId) isManualType;
  final ValueChanged<String> Function(int variantId) onBarcodeTypeChanged;
  final ValueChanged<String> Function(int variantId) onBarcodeChanged;
  final VoidCallback Function(int variantId) onAddFactory;
  final VoidCallback Function(int variantId) onGenerateInternal;
  final VoidCallback onGenerateInternalForEmpty;
  final int? advancedVariantId;
  final ValueChanged<int> onAdvancedVariantChanged;

  @override
  State<BarcodesBlockContent> createState() => _BarcodesBlockContentState();
}

class _BarcodesBlockContentState extends State<BarcodesBlockContent> {
  late final TextEditingController _searchController;
  bool _showMatrix = true;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _matches(ProductBarcodeVariant variant, String query) {
    if (query.isEmpty) return true;
    final searchParts = <String>[
      variant.sku,
      variant.colorName ?? '',
      variant.sizeName ?? '',
      for (final entry in widget.section.entries)
        if (entry.variantId == variant.id) entry.barcode,
    ];
    return searchParts.any(
      (part) => part.toLowerCase().contains(query),
    );
  }

  @override
  Widget build(BuildContext context) {
    final section = widget.section;
    final activeVariants = section.activeVariants;
    final inactiveVariants = section.variants
        .where((variant) => !variant.isActive)
        .toList(growable: false);
    final matrixAvailable = BarcodeMatrixBinding.supports(activeVariants);
    final query = _searchController.text.trim().toLowerCase();
    final listVariants = section.variants
        .where((variant) => _matches(variant, query))
        .toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.hasUnsavedVariants) ...[
          const InlineBanner(
            messageKey: ProductBarcodesKeys.unsavedVariantsInBarcodes,
            variant: InlineBannerVariant.warning,
          ),
          SizedBox(height: context.ui.spacing.xs),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AppButton(
              ProductPublishKeys.saveNow,
              isLoading: widget.isSaving,
              onPressed: widget.isSaving || widget.onSave == null
                  ? null
                  : () => widget.onSave!(),
            ),
          ),
        ],
        if (!widget.readOnly) ...[
          SizedBox(height: context.ui.spacing.sm),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AppButton(
              ProductBarcodesKeys.generateInternalForEmptyVariants,
              variant: AppButtonVariant.secondary,
              onPressed: activeVariants.isEmpty
                  ? null
                  : widget.onGenerateInternalForEmpty,
            ),
          ),
        ],
        if (widget.bulkRequestedCount != null)
          Padding(
            padding: EdgeInsets.only(top: context.ui.spacing.xs),
            child: AppText.raw(
              widget.bulkRequestedCount == 0
                  ? ProductBarcodesKeys.bulkNoEmptyVariants.tr(context: context)
                  : ProductBarcodesKeys.bulkInternalRequested.tr(
                      context: context,
                      namedArgs: {
                        'count': widget.bulkRequestedCount.toString(),
                      },
                    ),
              type: AppTextType.bodySmall,
            ),
          ),
        if (matrixAvailable) ...[
          SizedBox(height: context.ui.spacing.sm),
          AppChipSelect<bool>(
            multiple: false,
            options: [
              AppChipOption(
                value: true,
                label: ProductBarcodesKeys.matrixView.tr(context: context),
              ),
              AppChipOption(
                value: false,
                label: ProductBarcodesKeys.listView.tr(context: context),
              ),
            ],
            selected: {_showMatrix},
            onChanged: (value) {
              if (value.isNotEmpty) setState(() => _showMatrix = value.first);
            },
          ),
        ],
        if (matrixAvailable && _showMatrix) ...[
          SizedBox(height: context.ui.spacing.sm),
          BarcodeMatrixPanel(
            section: section,
            readOnly: widget.readOnly,
            noColorLabel: ProductBarcodesKeys.noColorAxis.tr(context: context),
            noSizeLabel: ProductBarcodesKeys.noSizeAxis.tr(context: context),
          ),
          SizedBox(height: context.ui.spacing.md),
          _advanced(context),
          for (final variant in inactiveVariants)
            _card(variant, readOnly: true),
        ] else ...[
          SizedBox(height: context.ui.spacing.sm),
          AppTextField(
            controller: _searchController,
            labelKey: ProductBarcodesKeys.searchVariants,
            onChanged: (_) => setState(() {}),
          ),
          if (listVariants.isEmpty)
            const AppText(ProductBarcodesKeys.noSearchResults)
          else
            for (final variant in listVariants)
              _card(
                variant,
                readOnly: widget.readOnly || !variant.isActive,
              ),
        ],
      ],
    );
  }

  Widget _card(ProductBarcodeVariant variant, {bool? readOnly}) =>
      BarcodeVariantCard(
        section: widget.section,
        variant: variant,
        readOnly: readOnly ?? widget.readOnly,
        controller: widget.controllerFor(variant.id),
        barcodeType: widget.barcodeTypeFor(variant.id),
        isManualType: widget.isManualType(variant.id),
        barcodeTypes: widget.barcodeTypes,
        onBarcodeTypeChanged: widget.onBarcodeTypeChanged(variant.id),
        onBarcodeChanged: widget.onBarcodeChanged(variant.id),
        onAddFactory: widget.onAddFactory(variant.id),
        onGenerateInternal: widget.onGenerateInternal(variant.id),
        errorKey: widget.errorsByVariant[variant.id],
      );

  Widget _advanced(BuildContext context) {
    final activeVariants = widget.section.activeVariants;
    final selected = activeVariants.firstWhere(
      (variant) => variant.id == widget.advancedVariantId,
      orElse: () => activeVariants.first,
    );
    return AppCollapsible(
      header: const AppText(ProductBarcodesKeys.manageUnitBarcodes),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (activeVariants.length > 1)
            AppChipSelect<int>(
              multiple: false,
              options: [
                for (final variant in activeVariants)
                  AppChipOption(value: variant.id, label: variant.sku),
              ],
              selected: {selected.id},
              onChanged: (value) {
                if (value.isNotEmpty) {
                  widget.onAdvancedVariantChanged(value.first);
                }
              },
            ),
          SizedBox(height: context.ui.spacing.sm),
          _card(selected),
        ],
      ),
    );
  }
}
