import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

/// Displays a meaningful value or the shared em dash for absent values.
class ValueOrDash extends StatelessWidget {
  const ValueOrDash({
    super.key,
    required this.value,
    this.type = AppTextType.bodyMedium,
    this.maxLines,
  });

  final String? value;
  final AppTextType type;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final normalized = value?.trim();
    if (normalized == null || normalized.isEmpty) {
      return AppText(CommonKeys.noValue, type: type, maxLines: maxLines);
    }
    return AppText.raw(normalized, type: type, maxLines: maxLines);
  }
}
