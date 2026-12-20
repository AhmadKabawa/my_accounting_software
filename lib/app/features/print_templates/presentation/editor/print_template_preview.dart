import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/print_template_keys.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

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

  @override
  void initState() {
    super.initState();
    _render = _buildPreview();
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
          definitions.putIfAbsent(fieldId, () => PrintFieldDefinition(
            id: fieldId,
            group: 'preview',
            type: PrintFieldType.text,
            labelKey: PrintTemplateKeys.preview,
          ));
          values.putIfAbsent(fieldId, () => PrintTextValue(_sampleValue(fieldId)));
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
        case PrintStaticTextElement():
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

  String _sampleValue(String id) => switch (id) {
    'productName' => 'VAUDE Outdoor Jacket',
    'sku' => 'VD-2048-BLK',
    'price' => '129.00 USD',
    'brand' => 'VAUDE',
    'modelCode' => '2048',
    'size' => 'M',
    'color' => 'Black',
    'origin' => 'Germany',
    'description' => 'Technical outdoor equipment',
    'colorParts' => 'Black · Graphite',
    'materials' => 'Polyamide 80% · Elastane 20%',
    'fabrics' => 'Recycled polyester',
    'care' => 'Wash at 30°',
    'priceAll' => '129.00 USD',
    _ => id,
  };

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText(PrintTemplateKeys.preview, type: AppTextType.titleMedium),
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
                if (document.hasBlockingIssues)
                  AppText(PrintTemplateKeys.previewUnavailable),
                FutureBuilder<Uint8List>(
              future: document.pages.first.toPng(),
              builder: (context, image) {
                if (image.connectionState != ConnectionState.done) {
                  return const AppSkeleton.block();
                }
                if (image.hasError || !image.hasData) {
                  return AppText(PrintTemplateKeys.layout);
                }
                return Center(
                  child: Image.memory(
                    image.data!,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.high,
                    gaplessPlayback: true,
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
