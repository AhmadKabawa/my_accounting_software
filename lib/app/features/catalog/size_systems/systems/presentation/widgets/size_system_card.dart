import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_status_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_card.dart';
import 'package:accounting_software/app/features/catalog/size_systems/presentation/localization/size_systems_keys.dart';
import 'package:accounting_software/app/features/catalog/size_systems/systems/domain/entity/size_system.dart';

Widget buildSizeSystemCard(BuildContext context, SizeSystem system) => CrudCard(
  title: system.name,
  subtitle: system.code,
  subtitleDirection: TextDirection.ltr,
  status: AppStatusBadge(
    isActive: system.isActive,
    activeLabel: SizeSystemsKeys.active,
    inactiveLabel: SizeSystemsKeys.inactive,
  ),
  info: [
    CrudCardInfo(
      label: SizeSystemsKeys.groupCount,
      value:
          system.groupCount?.toString() ??
          CommonKeys.noValue.tr(context: context),
    ),
  ],
);
