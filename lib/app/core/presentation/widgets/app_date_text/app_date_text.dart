import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_formatter.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

/// Localized date/time text using the application's fixed Syria UTC+3 offset.
class AppDateText extends StatelessWidget {
  const AppDateText({
    super.key,
    required this.value,
    this.dateOnly = false,
    this.pattern,
    this.type = AppTextType.bodyMedium,
  });

  final DateTime? value;
  final bool dateOnly;
  final String? pattern;
  final AppTextType type;

  @override
  Widget build(BuildContext context) {
    final date = value;
    if (date == null) return AppText(CommonKeys.noValue, type: type);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final formatted = dateOnly
        ? AppDateFormatter.formatDate(date, locale: locale)
        : AppDateFormatter.format(date, locale: locale, pattern: pattern);
    return AppText.raw(formatted, type: type);
  }
}
