import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_dropdown_menu/app_dropdown_menu.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/barcode_format.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcodes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_count_label.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_variant_entry_row.dart';

class BarcodeVariantCard extends StatelessWidget {
  const BarcodeVariantCard({
    super.key,
    required this.section,
    required this.variant,
    required this.readOnly,
    required this.controller,
    required this.barcodeType,
    required this.isManualType,
    required this.barcodeTypes,
    required this.onBarcodeTypeChanged,
    required this.onBarcodeChanged,
    required this.onAddFactory,
    required this.onGenerateInternal,
    this.errorKey,
  });

  final ProductBarcodesSection section;
  final ProductBarcodeVariant variant;
  final bool readOnly;
  final TextEditingController controller;
  final String barcodeType;
  final bool isManualType;
  final List<String> barcodeTypes;
  final ValueChanged<String> onBarcodeTypeChanged;
  final ValueChanged<String> onBarcodeChanged;
  final Future<bool> Function() onAddFactory;
  final VoidCallback onGenerateInternal;
  final AppKey? errorKey;

  @override
  Widget build(BuildContext context) {
    final entries = section.entries
        .where((entry) => entry.variantId == variant.id)
        .toList(growable: false);
    return Padding(
      padding: EdgeInsets.only(bottom: context.ui.spacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText.raw(variant.sku, type: AppTextType.titleSmall),
          SizedBox(height: context.ui.spacing.xs),
          BarcodeCountLabel(
            count: entries.where((entry) => entry.isActive).length,
          ),
          if (!variant.isActive)
            const AppBadge(
              label: ProductBarcodesKeys.inactiveVariant,
              tone: AppBadgeTone.warning,
              size: AppBadgeSize.small,
            ),
          SizedBox(height: context.ui.spacing.xs),
          for (final entry in entries)
            BarcodeVariantEntryRow(
              section: section,
              entry: entry,
              readOnly: readOnly,
            ),
          if (entries.isEmpty) const AppText(ProductBarcodesKeys.noBarcodes),
          if (!readOnly) ...[
            SizedBox(height: context.ui.spacing.sm),
            Wrap(
              spacing: context.ui.spacing.sm,
              runSpacing: context.ui.spacing.sm,
              children: [
                AppButton(
                  ProductBarcodesKeys.addFactoryBarcode,
                  size: AppButtonSize.small,
                  variant: AppButtonVariant.secondary,
                  onPressed: () => _openFactoryDialog(context),
                ),
                AppButton(
                  ProductBarcodesKeys.generateInternalBarcode,
                  size: AppButtonSize.small,
                  variant: AppButtonVariant.secondary,
                  onPressed: entries.any(
                    (entry) => entry.source == 'internal' && entry.isActive,
                  )
                      ? null
                      : onGenerateInternal,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }


  Future<void> _openFactoryDialog(BuildContext context) async {
    var localError = errorKey;
    var selectedType = barcodeType;
    var manualType = isManualType;
    String? ownerSku = section.lastDuplicateOwner?.sku;
    await showAppFormDialog<void>(
      context,
      (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AppFormDialog(
          titleKey: ProductBarcodesKeys.addFactoryBarcodeTitle,
          subtitleKey: ProductBarcodesKeys.addFactoryBarcodeDescription,
          saveLabelKey: ProductBarcodesKeys.addFactoryBarcode,
          isEditing: false,
          dirty: false,
          requireDirtyToSave: false,
          onSave: () async {
            final value = BarcodeFormat.normalize(controller.text);
            if (value.isEmpty) {
              setDialogState(() => localError = ProductBarcodesKeys.invalidBarcode);
              return;
            }
            if (!BarcodeFormat.hasValidCheckDigit(value, barcodeType: selectedType)) {
              setDialogState(() => localError = ProductBarcodesKeys.invalidCheckDigit);
              return;
            }
            final localOwners = section.entries.where(
              (entry) => entry.isActive && entry.barcode == value,
            );
            final localOwner = localOwners.isEmpty ? null : localOwners.first;
            if (localOwner != null) {
              final owners = section.variants.where(
                (variant) => variant.id == localOwner.variantId,
              );
              final owner = owners.isEmpty ? null : owners.first;
              setDialogState(() {
                localError = ProductBarcodesKeys.duplicateBarcode;
                ownerSku = owner?.sku;
              });
              return;
            }
            final added = await onAddFactory();
            if (!dialogContext.mounted) return;
            if (added) {
              Navigator.of(dialogContext).pop();
            } else {
              setDialogState(() {
                localError = section.lastLookupFailed
                    ? ProductBarcodesKeys.barcodeLookupFailed
                    : ProductBarcodesKeys.duplicateBarcode;
                ownerSku = section.lastDuplicateOwner?.sku;
              });
            }
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (localError != null)
                InlineBanner(
                  messageKey: localError!,
                  variant: InlineBannerVariant.error,
                ),
              AppTextField(
                controller: controller,
                labelKey: ProductBarcodesKeys.factoryBarcodeLabel,
                textDirection: TextDirection.ltr,
                onChanged: (value) {
                  onBarcodeChanged(value);
                  setDialogState(() {
                    ownerSku = null;
                    final normalized = BarcodeFormat.normalize(value);
                    localError = normalized.isNotEmpty &&
                            !BarcodeFormat.hasValidCheckDigit(
                              normalized,
                              barcodeType: selectedType,
                            )
                        ? ProductBarcodesKeys.invalidCheckDigit
                        : null;
                  });
                },
                validator: (_) => localError?.tr(context: context),
              ),
              SizedBox(height: context.ui.spacing.sm),
              AppDropdownMenu(
                minWidth: AppComponentSize.pageSizeControlWidth,
                anchorBuilder: (context, toggle, open) => Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppText.raw(selectedType, type: AppTextType.labelMedium),
                    AppIconButton(
                      AppIcons.expand,
                      tooltipKey: ProductBarcodesKeys.manualTypeOverride,
                      onPressed: toggle,
                      variant: open
                          ? AppButtonVariant.secondary
                          : AppButtonVariant.text,
                      size: AppButtonSize.small,
                    ),
                  ],
                ),
                children: [
                  for (final type in barcodeTypes)
                    AppDropdownItem.raw(
                      label: type,
                      selected: type == selectedType,
                      onPressed: () {
                        selectedType = type;
                        manualType = true;
                        onBarcodeTypeChanged(type);
                        setDialogState(() {
                          final normalized = BarcodeFormat.normalize(controller.text);
                          localError = normalized.isNotEmpty &&
                                  !BarcodeFormat.hasValidCheckDigit(
                                    normalized,
                                    barcodeType: selectedType,
                                  )
                              ? ProductBarcodesKeys.invalidCheckDigit
                              : null;
                        });
                      },
                    ),
                ],
              ),
              if (ownerSku != null) ...[
                SizedBox(height: context.ui.spacing.xs),
                AppText.raw(
                  ProductBarcodesKeys.barcodeOwnerSku.tr(
                    context: context,
                    namedArgs: {'sku': ownerSku!},
                  ),
                  type: AppTextType.bodySmall,
                ),
              ],
              SizedBox(height: context.ui.spacing.xs),
              AppText(
                manualType
                    ? ProductBarcodesKeys.manualTypeOverride
                    : ProductBarcodesKeys.detectedTypeLabel,
                type: AppTextType.bodySmall,
                color: context.ui.theme.colors.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
      sheetOnTablet: true,
    );
  }

}
