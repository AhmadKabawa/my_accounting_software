import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/features/catalog/size_systems/groups/domain/entity/gender_option.dart';
import 'package:accounting_software/app/features/catalog/size_systems/groups/domain/entity/size_group.dart';
import 'package:accounting_software/app/features/catalog/size_systems/shared/domain/size_delete_policy.dart';
import 'package:accounting_software/app/features/catalog/size_systems/sizes/domain/entity/catalog_size.dart';
import 'package:accounting_software/app/features/catalog/size_systems/systems/domain/entity/size_system.dart';

void main() {
  group('size deletion explanations', () {
    test('system distinguishes unknown, positive and zero group counts', () {
      expect(
        sizeSystemDeleteDisabledReason(_system(null)),
        CommonKeys.deleteBlockedUsageUnknown,
      );
      expect(
        sizeSystemDeleteDisabledReason(_system(2)),
        CommonKeys.deleteBlockedInUse,
      );
      expect(sizeSystemDeleteDisabledReason(_system(0)), isNull);
    });

    test('group gives positive usage priority over unknown relations', () {
      expect(
        sizeGroupDeleteDisabledReason(
          _group(sizes: null, types: 1, usage: null),
        ),
        CommonKeys.deleteBlockedInUse,
      );
      expect(
        sizeGroupDeleteDisabledReason(_group(sizes: 0, types: 0, usage: null)),
        CommonKeys.deleteBlockedUsageUnknown,
      );
      expect(
        sizeGroupDeleteDisabledReason(_group(sizes: 0, types: 0, usage: 0)),
        isNull,
      );
    });

    test('size distinguishes unknown, positive and zero product counts', () {
      expect(
        catalogSizeDeleteDisabledReason(_size(null)),
        CommonKeys.deleteBlockedUsageUnknown,
      );
      expect(
        catalogSizeDeleteDisabledReason(_size(3)),
        CommonKeys.deleteBlockedInUse,
      );
      expect(catalogSizeDeleteDisabledReason(_size(0)), isNull);
    });
  });

  test('gender names are projected once by id', () {
    final names = genderNamesById(const [
      GenderOption(id: 1, name: 'Men', isActive: true),
      GenderOption(id: 2, name: 'Women', isActive: false),
    ]);
    expect(names, {1: 'Men', 2: 'Women'});
  });
}

SizeSystem _system(int? count) => SizeSystem(
  id: 1,
  name: 'EU',
  code: 'EU',
  isActive: true,
  groupCount: count,
);

SizeGroup _group({int? sizes, int? types, int? usage}) => SizeGroup(
  id: 2,
  sizeSystemId: 1,
  name: 'Shoes',
  code: 'SH',
  isActive: true,
  sizeCount: sizes,
  productTypeCount: types,
  productUsageCount: usage,
);

CatalogSize _size(int? count) => CatalogSize(
  id: 3,
  sizeGroupId: 2,
  name: '36',
  code: 'EU36',
  sortOrder: 10,
  isActive: true,
  productCount: count,
);
