import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/product_print_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';

import '../localization/print_template_editor_keys.dart';
import '../localization/print_template_editor_property_keys.dart';
import 'print_template_editor_labels.dart';
import 'print_template_input_formatters.dart';

class PrintTemplateImageProperties extends StatelessWidget {
  const PrintTemplateImageProperties({
    super.key,
    required this.item,
    required this.enabled,
    required this.assetKeys,
    required this.heightController,
    required this.widthController,
    required this.onChanged,
    this.onUpload,
  });

  final PrintImageElement item;
  final bool enabled;
  final Set<String> assetKeys;
  final TextEditingController heightController;
  final TextEditingController widthController;
  final ValueChanged<PrintTemplateElement> onChanged;
  final Future<String?> Function()? onUpload;

  PrintImageElement _image(
    PrintImageSource source, {
    String? path,
    double? height,
    double? width,
    bool clearWidth = false,
    PrintImageFit? fit,
  }) {
    final nextWidth = clearWidth ? null : width ?? item.widthMm;
    return source == PrintImageSource.brandLogo
        ? PrintImageElement.brandLogo(
            heightMm: height ?? item.heightMm,
            widthMm: nextWidth,
            fit: fit ?? item.fit,
          )
        : PrintImageElement(
            assetPath: path ?? item.assetPath,
            heightMm: height ?? item.heightMm,
            widthMm: nextWidth,
            fit: fit ?? item.fit,
          );
  }

  @override
  Widget build(BuildContext context) => Column(
    spacing: context.ui.spacing.md,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppChipSelect<PrintImageSource>(
        multiple: false,
        selected: {item.source},
        enabled: enabled,
        options: [
          AppChipOption(
            value: PrintImageSource.asset,
            label: PrintTemplateEditorPropertyKeys.assetKey.tr(
              context: context,
            ),
          ),
          AppChipOption(
            value: PrintImageSource.brandLogo,
            label: ProductPrintKeys.brandLogo.tr(context: context),
          ),
        ],
        onChanged: (values) {
          final source = values.firstOrNull;
          if (source == null || source == item.source) return;
          if (source == PrintImageSource.asset && assetKeys.isEmpty) return;
          onChanged(_image(source, path: assetKeys.firstOrNull));
        },
      ),
      if (item.source == PrintImageSource.asset) ...[
        AppChipSelect<String>(
          multiple: false,
          searchable: true,
          selected: {if (assetKeys.contains(item.assetPath)) item.assetPath},
          enabled: enabled && assetKeys.isNotEmpty,
          options: [
            for (final key in assetKeys) AppChipOption(value: key, label: key),
          ],
          onChanged: (values) {
            if (values.firstOrNull case final key?) {
              onChanged(_image(PrintImageSource.asset, path: key));
            }
          },
        ),
        if (!assetKeys.contains(item.assetPath))
          const AppText(PrintTemplateEditorKeys.assetKeyMissing),
      ],
      AppButtonGroup(
        buttons: [
          AppButton(
            PrintTemplateEditorPropertyKeys.uploadAsset,
            variant: AppButtonVariant.outlined,
            onPressed: !enabled || onUpload == null
                ? null
                : () async {
                    final key = await onUpload!();
                    if (key != null && context.mounted) {
                      onChanged(_image(PrintImageSource.asset, path: key));
                    }
                  },
          ),
        ],
      ),
      AppTextField(
        controller: heightController,
        labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
        fieldWidth: AppFieldWidth.small,
        enabled: enabled,
        keyboardType: TextInputType.number,
        inputFormatters: [PrintTemplateInputFormatters.decimal],
        textDirection: TextDirection.ltr,
        onChanged: (text) {
          if (double.tryParse(text) case final height?) {
            onChanged(_image(item.source, height: height));
          }
        },
      ),
      AppTextField(
        controller: widthController,
        labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
        fieldWidth: AppFieldWidth.small,
        enabled: enabled,
        keyboardType: TextInputType.number,
        inputFormatters: [PrintTemplateInputFormatters.optionalDecimal],
        textDirection: TextDirection.ltr,
        onChanged: (text) => onChanged(
          _image(
            item.source,
            width: double.tryParse(text),
            clearWidth: text.isEmpty,
          ),
        ),
      ),
      AppChipSelect<PrintImageFit>(
        multiple: false,
        selected: {item.fit},
        enabled: enabled,
        options: [
          for (final fit in PrintImageFit.values)
            AppChipOption(
              value: fit,
              label: PrintTemplateEditorLabels.imageFit(context, fit),
            ),
        ],
        onChanged: (values) {
          if (values.firstOrNull case final fit?) {
            onChanged(_image(item.source, fit: fit));
          }
        },
      ),
    ],
  );
}
