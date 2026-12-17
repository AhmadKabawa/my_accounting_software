import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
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

class BarcodeFactoryDialog {
  static Future<void> show({
    required BuildContext context,
    required ProductBarcodesSection section,
    required TextEditingController controller,
    required String barcodeType,
    required bool isManualType,
    required List<String> barcodeTypes,
    required ValueChanged<String> onBarcodeTypeChanged,
    required ValueChanged<String> onBarcodeChanged,
    required Future<bool> Function() onAddFactory,
    AppKey? errorKey,
  }) async {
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


/// Inline factory-barcode step used inside the Sales Units row/control panel.
class BarcodeFactoryForm extends StatefulWidget {
  const BarcodeFactoryForm({
    super.key,
    required this.section,
    required this.controller,
    required this.barcodeType,
    required this.isManualType,
    required this.barcodeTypes,
    required this.onBarcodeTypeChanged,
    required this.onBarcodeChanged,
    required this.onAddFactory,
    required this.onCancel,
    required this.onSaved,
    this.errorKey,
  });

  final ProductBarcodesSection section;
  final TextEditingController controller;
  final String barcodeType;
  final bool isManualType;
  final List<String> barcodeTypes;
  final ValueChanged<String> onBarcodeTypeChanged;
  final ValueChanged<String> onBarcodeChanged;
  final Future<bool> Function() onAddFactory;
  final VoidCallback onCancel;
  final VoidCallback onSaved;
  final AppKey? errorKey;

  @override
  State<BarcodeFactoryForm> createState() => _BarcodeFactoryFormState();
}

class _BarcodeFactoryFormState extends State<BarcodeFactoryForm> {
  late AppKey? _localError = widget.errorKey;
  late String _selectedType = widget.barcodeType;
  late bool _manualType = widget.isManualType;
  String? _ownerSku;

  @override
  void didUpdateWidget(covariant BarcodeFactoryForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.errorKey != widget.errorKey) {
      _localError = widget.errorKey;
    }
    if (oldWidget.barcodeType != widget.barcodeType) {
      _selectedType = widget.barcodeType;
    }
    if (oldWidget.isManualType != widget.isManualType) {
      _manualType = widget.isManualType;
    }
  }

  Future<void> _submit() async {
    final value = BarcodeFormat.normalize(widget.controller.text);
    if (value.isEmpty) {
      setState(() => _localError = ProductBarcodesKeys.invalidBarcode);
      return;
    }
    if (!BarcodeFormat.hasValidCheckDigit(value, barcodeType: _selectedType)) {
      setState(() => _localError = ProductBarcodesKeys.invalidCheckDigit);
      return;
    }
    final localOwner = widget.section.entries
        .where((entry) => entry.isActive && entry.barcode == value)
        .firstOrNull;
    if (localOwner != null) {
      final owner = widget.section.variants
          .where((variant) => variant.id == localOwner.variantId)
          .firstOrNull;
      setState(() {
        _localError = ProductBarcodesKeys.duplicateBarcode;
        _ownerSku = owner?.sku;
      });
      return;
    }
    final added = await widget.onAddFactory();
    if (!mounted) return;
    if (added) {
      widget.onSaved();
    } else {
      setState(() {
        _localError = widget.section.lastLookupFailed
            ? ProductBarcodesKeys.barcodeLookupFailed
            : ProductBarcodesKeys.duplicateBarcode;
        _ownerSku = widget.section.lastDuplicateOwner?.sku;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (_localError != null)
        InlineBanner(
          messageKey: _localError!,
          variant: InlineBannerVariant.error,
        ),
      AppTextField(
        controller: widget.controller,
        labelKey: ProductBarcodesKeys.factoryBarcodeLabel,
        textDirection: TextDirection.ltr,
        onChanged: (value) {
          widget.onBarcodeChanged(value);
          setState(() {
            _ownerSku = null;
            final normalized = BarcodeFormat.normalize(value);
            _localError = normalized.isNotEmpty &&
                    !BarcodeFormat.hasValidCheckDigit(
                      normalized,
                      barcodeType: _selectedType,
                    )
                ? ProductBarcodesKeys.invalidCheckDigit
                : null;
          });
        },
        validator: (_) => _localError?.tr(context: context),
      ),
      SizedBox(height: context.ui.spacing.sm),
      AppDropdownMenu(
        minWidth: AppComponentSize.pageSizeControlWidth,
        anchorBuilder: (menuContext, toggle, open) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppText.raw(_selectedType, type: AppTextType.labelMedium),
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
          for (final type in widget.barcodeTypes)
            AppDropdownItem.raw(
              label: type,
              selected: type == _selectedType,
              onPressed: () {
                _selectedType = type;
                _manualType = true;
                widget.onBarcodeTypeChanged(type);
                setState(() {
                  final normalized = BarcodeFormat.normalize(
                    widget.controller.text,
                  );
                  _localError = normalized.isNotEmpty &&
                          !BarcodeFormat.hasValidCheckDigit(
                            normalized,
                            barcodeType: _selectedType,
                          )
                      ? ProductBarcodesKeys.invalidCheckDigit
                      : null;
                });
              },
            ),
        ],
      ),
      if (_ownerSku != null) ...[
        SizedBox(height: context.ui.spacing.xs),
        AppText.raw(
          ProductBarcodesKeys.barcodeOwnerSku.tr(
            context: context,
            namedArgs: {'sku': _ownerSku!},
          ),
          type: AppTextType.bodySmall,
        ),
      ],
      SizedBox(height: context.ui.spacing.xs),
      AppText(
        _manualType
            ? ProductBarcodesKeys.manualTypeOverride
            : ProductBarcodesKeys.detectedTypeLabel,
        type: AppTextType.bodySmall,
        color: context.ui.theme.colors.onSurfaceVariant,
      ),
      SizedBox(height: context.ui.spacing.md),
      Wrap(
        spacing: context.ui.spacing.sm,
        children: [
          AppButton(
            ProductBarcodesKeys.addFactoryBarcode,
            onPressed: _submit,
          ),
          AppButton(
            CommonKeys.cancel,
            variant: AppButtonVariant.outlined,
            onPressed: widget.onCancel,
          ),
        ],
      ),
    ],
  );
}
