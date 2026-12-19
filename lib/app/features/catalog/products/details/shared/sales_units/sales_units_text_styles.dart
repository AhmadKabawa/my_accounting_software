import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

abstract final class SalesUnitsTextStyles {
  static const cellTitle = AppTextType.bodyMedium;
  static const secondary = AppTextType.labelSmall;
  static const number = AppTextType.bodyMedium;
  static const sectionTitle = AppTextType.titleSmall;
  static const description = AppTextType.bodySmall;
}

TextStyle salesUnitsNumberStyle(BuildContext context) => SalesUnitsTextStyles
    .number
    .resolve(context)
    .copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
