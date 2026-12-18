import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_control_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/product_barcode_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/labels/barcode_label_limits.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcode_print_keys.dart';

final class BarcodePrintRequest {
  const BarcodePrintRequest({
    required this.variantIds,
    required this.copies,
    required this.media,
  });

  final Set<int> variantIds;
  final int copies;
  final BarcodeLabelMedia media;
}

class BarcodePrintDialog extends StatefulWidget {
  const BarcodePrintDialog({
    super.key,
    required this.variants,
    this.onSubmitRequest,
  });
  final List<ProductBarcodeVariant> variants;
  final Future<void> Function(BarcodePrintRequest request)? onSubmitRequest;

  @override
  State<BarcodePrintDialog> createState() => _BarcodePrintDialogState();
}

class _BarcodePrintDialogState extends State<BarcodePrintDialog> {
  late final TextEditingController _copiesController;
  late Set<int> _selectedIds;
  BarcodeLabelMedia _media = BarcodeLabelMedia.label;

  int? get _copies => int.tryParse(_copiesController.text);
  int get _total => _selectedIds.length * (_copies ?? 0);

  AppKey? get _validationMessage {
    if (_selectedIds.isEmpty) return BarcodePrintKeys.noSelection;
    final copies = _copies;
    if (copies == null) return BarcodePrintKeys.copiesRequired;
    if (copies < 1 ||
        copies > BarcodeLabelLimits.maxCopiesPerLabel ||
        _total > BarcodeLabelLimits.maxTotalLabels) {
      return BarcodePrintKeys.overLimit;
    }
    return null;
  }

  bool get _valid {
    final copies = _copies;
    return _selectedIds.isNotEmpty &&
        copies != null &&
        copies >= 1 &&
        copies <= BarcodeLabelLimits.maxCopiesPerLabel &&
        _total <= BarcodeLabelLimits.maxTotalLabels;
  }

  @override
  void initState() {
    super.initState();
    _copiesController = TextEditingController(text: '1');
    _selectedIds = widget.variants.map((variant) => variant.id).toSet();
  }

  @override
  void dispose() {
    _copiesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_valid) return;
    final request = BarcodePrintRequest(
      variantIds: Set.unmodifiable(_selectedIds),
      copies: _copies!,
      media: _media,
    );
    final submit = widget.onSubmitRequest;
    if (submit != null) {
      await submit(request);
      return;
    }
    Navigator.of(context).pop(request);
  }

  @override
  Widget build(BuildContext context) {
    final options = [
      for (final variant in widget.variants)
        AppChipOption<int>(
          value: variant.id,
          label: [
            variant.sku,
            if (variant.colorName?.isNotEmpty ?? false) variant.colorName!,
            if (variant.sizeName?.isNotEmpty ?? false) variant.sizeName!,
          ].join(' · '),
        ),
    ];
    final inline = widget.onSubmitRequest != null;
    final fields = <Widget>[
      const AppText(BarcodePrintKeys.selectVariants),
      SizedBox(height: context.ui.spacing.sm),
      AppChipSelect<int>(
        small: inline,
        options: options,
        selected: _selectedIds,
        onChanged: (value) => setState(() => _selectedIds = value),
        multiple: true,
        searchable: true,
      ),
      SizedBox(height: context.ui.spacing.md),
      AppText.raw(BarcodePrintKeys.outputMedia.tr(context: context)),
      AppChipSelect<BarcodeLabelMedia>(
        small: inline,
        options: [
          AppChipOption(
            value: BarcodeLabelMedia.label,
            label: BarcodePrintKeys.mediaLabel.tr(context: context),
          ),
          AppChipOption(
            value: BarcodeLabelMedia.a4,
            label: BarcodePrintKeys.mediaA4.tr(context: context),
          ),
          AppChipOption(
            value: BarcodeLabelMedia.roll,
            label: BarcodePrintKeys.mediaRoll.tr(context: context),
          ),
        ],
        selected: {_media},
        multiple: false,
        onChanged: (value) {
          if (value.isNotEmpty) setState(() => _media = value.first);
        },
      ),
      AppTextField(
        density: inline ? AppDensity.compact : null,
        controller: _copiesController,
        labelKey: BarcodePrintKeys.copies,
        keyboardType: TextInputType.number,
        textDirection: TextDirection.ltr,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        onChanged: (_) => setState(() {}),
      ),
      SizedBox(height: context.ui.spacing.sm),
      AppText.raw(
        BarcodePrintKeys.totalLabels.tr(
          context: context,
          namedArgs: {'count': _total.toString()},
        ),
      ),
      if (_validationMessage != null)
        Padding(
          padding: EdgeInsets.only(top: context.ui.spacing.xs),
          child: _validationMessage == BarcodePrintKeys.overLimit
              ? AppText.raw(
                  BarcodePrintKeys.overLimit.tr(
                    context: context,
                    namedArgs: {
                      'maxCopies': BarcodeLabelLimits.maxCopiesPerLabel
                          .toString(),
                      'maxTotal': BarcodeLabelLimits.maxTotalLabels.toString(),
                    },
                  ),
                )
              : AppText(_validationMessage!),
        ),
    ];
    if (inline) {
      return SalesUnitsPanelForm(
        footer: AppButton(
          BarcodePrintKeys.print,
          size: AppButtonSize.small,
          onPressed: _valid ? _submit : null,
        ),
        children: fields,
      );
    }
    return AppFormDialog(
      titleKey: BarcodePrintKeys.title,
      saveLabelKey: BarcodePrintKeys.print,
      onSave: _submit,
      saveEnabled: _valid,
      dirty: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: fields,
      ),
    );
  }
}
