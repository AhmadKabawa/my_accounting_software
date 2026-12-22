import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/product_print_keys.dart';
import 'package:accounting_software/app/core/localization/keys/print_template_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';

import 'print_template_editor_field_catalog.dart';
import '../localization/print_template_editor_keys.dart';
import '../localization/print_template_editor_property_keys.dart';

abstract final class PrintTemplateEditorLabels {
  static String barcodeSymbology(
    BuildContext context,
    BarcodeSymbology value,
  ) => switch (value) {
    BarcodeSymbology.code128 => PrintTemplateEditorPropertyKeys.code128.tr(
      context: context,
    ),
    BarcodeSymbology.code39 => PrintTemplateEditorPropertyKeys.code39.tr(
      context: context,
    ),
    BarcodeSymbology.ean13 => PrintTemplateEditorPropertyKeys.ean13.tr(
      context: context,
    ),
    BarcodeSymbology.ean8 => PrintTemplateEditorPropertyKeys.ean8.tr(
      context: context,
    ),
    BarcodeSymbology.upcA => PrintTemplateEditorPropertyKeys.upcA.tr(
      context: context,
    ),
    BarcodeSymbology.upcE => PrintTemplateEditorPropertyKeys.upcE.tr(
      context: context,
    ),
    BarcodeSymbology.itf14 => PrintTemplateEditorPropertyKeys.itf14.tr(
      context: context,
    ),
  };

  static String imageFit(BuildContext context, PrintImageFit value) =>
      switch (value) {
        PrintImageFit.contain => PrintTemplateEditorPropertyKeys.contain.tr(
          context: context,
        ),
        PrintImageFit.cover => PrintTemplateEditorPropertyKeys.cover.tr(
          context: context,
        ),
        PrintImageFit.fill => PrintTemplateEditorPropertyKeys.fill.tr(
          context: context,
        ),
      };

  static String alignment(BuildContext context, PrintTextAlignment value) =>
      switch (value) {
        PrintTextAlignment.start => PrintTemplateEditorPropertyKeys.start.tr(
          context: context,
        ),
        PrintTextAlignment.center => PrintTemplateEditorPropertyKeys.center.tr(
          context: context,
        ),
        PrintTextAlignment.end => PrintTemplateEditorPropertyKeys.end.tr(
          context: context,
        ),
      };

  static String printerRole(BuildContext context, PrinterRole value) =>
      switch (value) {
        PrinterRole.label => PrintTemplateKeys.label.tr(context: context),
        PrinterRole.receipt => PrintTemplateKeys.receipt.tr(context: context),
        PrinterRole.document => PrintTemplateKeys.document.tr(context: context),
      };

  static String element(
    BuildContext context,
    PrintTemplateElement element,
  ) => switch (element) {
    PrintTextFieldElement(:final fieldId) =>
      '${PrintTemplateEditorPropertyKeys.field.tr(context: context)} · ${PrintTemplateEditorFieldCatalog.label(fieldId).tr(context: context)}',
    PrintStaticTextElement(:final text) =>
      '${PrintTemplateEditorPropertyKeys.staticText.tr(context: context)} · $text',
    PrintBarcodeElement(:final fieldId, :final symbology) =>
      '${PrintTemplateEditorPropertyKeys.barcode.tr(context: context)} · ${PrintTemplateEditorFieldCatalog.label(fieldId).tr(context: context)} · ${barcodeSymbology(context, symbology)}',
    PrintImageElement(source: PrintImageSource.brandLogo) =>
      ProductPrintKeys.brandLogo.tr(context: context),
    PrintDividerElement() => PrintTemplateEditorKeys.divider.tr(
      context: context,
    ),
    PrintSectionElement(:final title) =>
      title.trim().isEmpty
          ? PrintTemplateEditorKeys.section.tr(context: context)
          : title,
    PrintImageElement(:final assetPath) =>
      '${PrintTemplateEditorPropertyKeys.image.tr(context: context)} · $assetPath',
    PrintTwoColumnRowElement() => PrintTemplateEditorKeys.twoColumnRow.tr(
      context: context,
    ),
  };
}
