import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/catalog/size_systems/groups/domain/entity/gender_option.dart';
import 'package:accounting_software/app/features/catalog/size_systems/groups/domain/entity/size_group.dart';
import 'package:accounting_software/app/features/catalog/size_systems/sizes/domain/entity/catalog_size.dart';
import 'package:accounting_software/app/features/catalog/size_systems/systems/domain/entity/size_system.dart';

AppKey? sizeSystemDeleteDisabledReason(SizeSystem system) {
  final count = system.groupCount;
  if (count == null) return CommonKeys.deleteBlockedUsageUnknown;
  return count > 0 ? CommonKeys.deleteBlockedInUse : null;
}

AppKey? sizeGroupDeleteDisabledReason(SizeGroup group) {
  final counts = [
    group.sizeCount,
    group.productTypeCount,
    group.productUsageCount,
  ];
  if (counts.any((count) => count != null && count > 0)) {
    return CommonKeys.deleteBlockedInUse;
  }
  if (counts.any((count) => count == null)) {
    return CommonKeys.deleteBlockedUsageUnknown;
  }
  return null;
}

AppKey? catalogSizeDeleteDisabledReason(CatalogSize size) {
  final count = size.productCount;
  if (count == null) return CommonKeys.deleteBlockedUsageUnknown;
  return count > 0 ? CommonKeys.deleteBlockedInUse : null;
}

Map<int, String> genderNamesById(Iterable<GenderOption> genders) => {
  for (final gender in genders) gender.id: gender.name,
};
