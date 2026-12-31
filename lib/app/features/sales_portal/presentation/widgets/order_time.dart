import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:flutter/material.dart';

Widget orderTime(BuildContext context, DateTime? value) {
  if (value == null) return const AppText(CommonKeys.noValue);
  final l10n = MaterialLocalizations.of(context);
  final local = value.toLocal();
  final time = l10n.formatTimeOfDay(TimeOfDay.fromDateTime(local));
  return AppText.raw('${l10n.formatCompactDate(local)} · $time');
}
