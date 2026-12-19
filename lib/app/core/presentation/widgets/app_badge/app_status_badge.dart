import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';

/// Shared active/inactive presentation for master-data records.
class AppStatusBadge extends StatelessWidget {
  const AppStatusBadge({
    super.key,
    required this.isActive,
    required this.activeLabel,
    required this.inactiveLabel,
    this.size = AppBadgeSize.small,
  });

  final bool isActive;
  final AppKey activeLabel;
  final AppKey inactiveLabel;
  final AppBadgeSize size;

  @override
  Widget build(BuildContext context) => AppBadge(
    label: isActive ? activeLabel : inactiveLabel,
    tone: isActive ? AppBadgeTone.success : AppBadgeTone.neutral,
    size: size,
  );
}
