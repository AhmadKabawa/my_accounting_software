import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/catalog/age_groups/domain/entity/age_group.dart';
import 'package:accounting_software/app/features/catalog/age_groups/presentation/localization/age_groups_keys.dart';

String ageGroupRangeLabel(BuildContext context, AgeGroup group) {
  if (group.minAge == null && group.maxAge == null) {
    return CommonKeys.noValue.tr(context: context);
  }
  final min = group.minAge?.toString() ?? '…';
  final max = group.maxAge?.toString() ?? '…';
  return '$min–$max ${AgeGroupsKeys.years.tr(context: context)}';
}
