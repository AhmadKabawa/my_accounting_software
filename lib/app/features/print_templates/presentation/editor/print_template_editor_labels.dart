import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/print_template_keys.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';

abstract final class PrintTemplateEditorLabels {
  static String barcodeSymbology(BuildContext context, BarcodeSymbology value) =>
      switch (value) {
        BarcodeSymbology.code128 => PrintTemplateKeys.code128.tr(context: context),
        BarcodeSymbology.code39 => PrintTemplateKeys.code39.tr(context: context),
        BarcodeSymbology.ean13 => PrintTemplateKeys.ean13.tr(context: context),
        BarcodeSymbology.ean8 => PrintTemplateKeys.ean8.tr(context: context),
        BarcodeSymbology.upcA => PrintTemplateKeys.upcA.tr(context: context),
        BarcodeSymbology.upcE => PrintTemplateKeys.upcE.tr(context: context),
        BarcodeSymbology.itf14 => PrintTemplateKeys.itf14.tr(context: context),
      };

  static String imageFit(BuildContext context, PrintImageFit value) =>
      switch (value) {
        PrintImageFit.contain => PrintTemplateKeys.contain.tr(context: context),
        PrintImageFit.cover => PrintTemplateKeys.cover.tr(context: context),
        PrintImageFit.fill => PrintTemplateKeys.fill.tr(context: context),
      };

  static String printerRole(BuildContext context, PrinterRole value) =>
      switch (value) {
        PrinterRole.label => PrintTemplateKeys.label.tr(context: context),
        PrinterRole.receipt => PrintTemplateKeys.receipt.tr(context: context),
        PrinterRole.document => PrintTemplateKeys.document.tr(context: context),
      };

  static String element(BuildContext context, PrintTemplateElement element) =>
      switch (element) {
        PrintTextFieldElement(:final fieldId) =>
          '${PrintTemplateKeys.field.tr(context: context)} · $fieldId',
        PrintStaticTextElement(:final text) =>
          '${PrintTemplateKeys.staticText.tr(context: context)} · $text',
        PrintBarcodeElement(:final fieldId, :final symbology) =>
          '${PrintTemplateKeys.barcode.tr(context: context)} · $fieldId · ${barcodeSymbology(context, symbology)}',
        PrintImageElement(:final assetPath) =>
          '${PrintTemplateKeys.image.tr(context: context)} · $assetPath',
        PrintTwoColumnRowElement() =>
          PrintTemplateKeys.twoColumnRow.tr(context: context),
      };
}
