import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/keys/print_template_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

import '../localization/print_template_editor_keys.dart';
import 'print_template_editor_field_catalog.dart';

class PrintTemplatePreview extends StatefulWidget {
  const PrintTemplatePreview({
    super.key,
    required this.template,
    required this.renderer,
  });

  final PrintTemplate template;
  final PrintTemplateRenderer renderer;

  @override
  State<PrintTemplatePreview> createState() => _PrintTemplatePreviewState();
}

class _PrintTemplatePreviewState extends State<PrintTemplatePreview> {
  late Future<RenderedPrintDocument> _render;
  Locale? _locale;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = Localizations.localeOf(context);
    if (_locale != locale) {
      _locale = locale;
      _render = _buildPreview();
    }
  }

  @override
  void didUpdateWidget(PrintTemplatePreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.template != widget.template ||
        oldWidget.renderer != widget.renderer) {
      _render = _buildPreview();
    }
  }

  Future<RenderedPrintDocument> _buildPreview() {
    final definitions = <String, PrintFieldDefinition>{};
    final values = <String, PrintValue>{};
    void collect(PrintTemplateElement element) {
      switch (element) {
        case PrintTextFieldElement(:final fieldId):
          definitions.putIfAbsent(
            fieldId,
            () => PrintFieldDefinition(
              id: fieldId,
              group: 'preview',
              type:
                  PrintTemplateEditorFieldCatalog.types[fieldId] ??
                  PrintFieldType.text,
              labelKey: PrintTemplateKeys.preview,
            ),
          );
          values.putIfAbsent(fieldId, () => _sampleValue(fieldId));
          break;
        case PrintBarcodeElement(:final fieldId):
          definitions[fieldId] = PrintFieldDefinition(
            id: fieldId,
            group: 'preview',
            type: PrintFieldType.barcode,
            labelKey: PrintTemplateKeys.preview,
          );
          values[fieldId] = const PrintBarcodeValue('5901234123457');
          break;
        case PrintTwoColumnRowElement(:final left, :final right):
          collect(left);
          collect(right);
          break;
        case PrintSectionElement(:final children):
          children.forEach(collect);
          break;
        case PrintStaticTextElement():
        case PrintDividerElement():
        case PrintImageElement():
          break;
      }
    }

    widget.template.elements.forEach(collect);
    final registry = PrintFieldRegistry(definitions.values);
    final document = PrintComposer.compose(
      template: widget.template,
      records: [PrintRecord(values)],
      registry: registry,
    );
    return widget.renderer.render(document, dpi: 203);
  }

  PrintValue _sampleValue(String id) {
    if (_locale?.languageCode == 'ar') {
      final localized = switch (id) {
        'productName' => const PrintTextValue('سترة رحلات'),
        'color' => const PrintTextValue('أسود'),
        'origin' => const PrintTextValue('ألمانيا'),
        'description' => const PrintTextValue('ملابس للأنشطة الخارجية'),
        'colorParts' => PrintListValue(['أسود', 'رمادي']),
        'materials' => PrintListValue(['بولي أميد 80٪', 'إيلاستين 20٪']),
        'fabrics' => PrintListValue(['بوليستر معاد تدويره']),
        'care' => PrintListValue(['الغسل على 30 درجة']),
        _ => null,
      };
      if (localized != null) return localized;
    }
    return switch (PrintTemplateEditorFieldCatalog.types[id]) {
      PrintFieldType.text when id == 'productName' => const PrintTextValue(
        'VAUDE Outdoor Jacket',
      ),
      PrintFieldType.text when id == 'sku' => const PrintTextValue(
        'VD-2048-BLK',
      ),
      PrintFieldType.money when id == 'previousPrice' => PrintMoneyValue(
        Money.parse('159.00', 1),
        const CurrencyDisplay(currencyId: 1, decimalPlaces: 2, label: 'USD'),
        strikeThrough: true,
      ),
      PrintFieldType.money => PrintMoneyValue(
        Money.parse('129.00', 1),
        const CurrencyDisplay(currencyId: 1, decimalPlaces: 2, label: 'USD'),
      ),
      PrintFieldType.text when id == 'brand' => const PrintTextValue('VAUDE'),
      PrintFieldType.text when id == 'modelCode' => const PrintTextValue(
        '2048',
      ),
      PrintFieldType.text when id == 'size' => const PrintTextValue('M'),
      PrintFieldType.text when id == 'color' => const PrintTextValue('Black'),
      PrintFieldType.text when id == 'origin' => const PrintTextValue(
        'Germany',
      ),
      PrintFieldType.text when id == 'description' => const PrintTextValue(
        'Technical outdoor equipment',
      ),
      PrintFieldType.list when id == 'colorParts' => PrintListValue([
        'Black',
        'Graphite',
      ]),
      PrintFieldType.list when id == 'materials' => PrintListValue([
        'Polyamide 80%',
        'Elastane 20%',
      ]),
      PrintFieldType.list when id == 'fabrics' => PrintListValue([
        'Recycled polyester',
      ]),
      PrintFieldType.list when id == 'care' => PrintListValue(['Wash at 30°']),
      PrintFieldType.list when id == 'priceAll' => PrintListValue([
        '129.00 USD',
      ]),
      PrintFieldType.list => PrintListValue([id]),
      PrintFieldType.barcode => const PrintBarcodeValue('5901234123457'),
      _ => PrintTextValue(
        PrintTemplateEditorFieldCatalog.label(id).tr(context: context),
      ),
    };
  }

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText(
          PrintTemplateEditorKeys.samplePreview,
          type: AppTextType.titleMedium,
        ),
        context.ui.spacing.gap(AppSpacing.md),
        FutureBuilder<RenderedPrintDocument>(
          future: _render,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const AppSkeleton.block();
            }
            if (snapshot.hasError || !snapshot.hasData) {
              return AppText(PrintTemplateKeys.layout);
            }
            final document = snapshot.data!;
            if (document.pages.isEmpty) {
              return AppText(PrintTemplateKeys.layout);
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (document.issues.any(
                  (issue) =>
                      issue.reason ==
                      PrintLayoutIssueReason.brandLogoUnavailable,
                ))
                  const AppText(PrintTemplateKeys.brandLogoUnavailable),
                if (document.hasBlockingIssues)
                  AppText(PrintTemplateEditorKeys.previewUnavailable),
                FutureBuilder<Uint8List>(
                  future: document.pages.first.toPng(),
                  builder: (context, image) {
                    if (image.connectionState != ConnectionState.done) {
                      return const AppSkeleton.block();
                    }
                    if (image.hasError || !image.hasData) {
                      return AppText(PrintTemplateKeys.layout);
                    }
                    return AspectRatio(
                      aspectRatio:
                          widget.template.widthMm /
                          (widget.template.resolvedHeightMm ??
                              widget.template.widthMm),
                      child: InteractiveViewer(
                        child: Image.memory(
                          image.data!,
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.high,
                          gaplessPlayback: true,
                        ),
                      ),
                    );
                  },
                ),
              ],
            );
          },
        ),
      ],
    ),
  );
}
