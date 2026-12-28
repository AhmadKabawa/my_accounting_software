import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../localization/accounting_keys.dart';
import '../localization/ledger_keys.dart';

Widget ledgerText(String? value) => value == null || value.trim().isEmpty
  ? const AppText(LedgerKeys.restricted) : AppText.raw(value);

Widget ledgerStatus(String status) => AppBadge(
  label: LedgerKeys.statusKey(status),
  tone: switch (status) {
    'POSTED' || 'OPEN' => AppBadgeTone.success,
    'DRAFT' || 'CLOSED' => AppBadgeTone.warning,
    _ => AppBadgeTone.info,
  },
);

String sourceLabel(BuildContext context, String? source) =>
  LedgerKeys.sourceKey(source)?.tr(context: context) ?? source ?? LedgerKeys.restricted.tr(context: context);

Widget ledgerBreadcrumb(BuildContext context, AppKey section, {bool detail = false}) =>
    AppBreadcrumb(items: [
      AppBreadcrumbItem(label: NavKeys.finance, onTap: () => context.go('/finance')),
      const AppBreadcrumbItem(label: AccountingKeys.title),
      AppBreadcrumbItem(label: section, onTap: detail ? () => context.go('/accounting/journal') : null),
      if (detail) const AppBreadcrumbItem(label: LedgerKeys.detail),
    ]);
