import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/units/domain/entity/catalog_unit.dart';
import 'package:accounting_software/app/features/catalog/units/presentation/units_list_config.dart';
import 'package:accounting_software/app/features/catalog/units/presentation/localization/units_keys.dart';

void main() {
  test(
    'unit list disables duplicate, exposes bulk actions and guards deletion',
    () {
      final config = unitsListConfig;
      expect(config.capabilities.duplicate, isFalse);
      expect(config.capabilities.bulkSelection, isTrue);
      expect(config.bulk, isNotNull);
      expect(config.bulk!.activate, isNotNull);
      expect(config.bulk!.deactivate, isNotNull);
      expect(config.bulk!.delete, isNotNull);
      expect(config.flows!.deleteDisabledReasonKey, UnitsKeys.deleteBlocked);

      final canDelete = config.flows!.canDelete!;
      const unknown = CatalogUnit(
        id: 1,
        name: 'Piece',
        symbol: 'pc',
        type: UnitType.piece,
        isActive: true,
        usageCount: null,
      );
      const used = CatalogUnit(
        id: 2,
        name: 'Kilogram',
        symbol: 'kg',
        type: UnitType.weight,
        isActive: true,
        usageCount: 2,
      );
      const unused = CatalogUnit(
        id: 3,
        name: 'Meter',
        symbol: 'm',
        type: UnitType.length,
        isActive: true,
        usageCount: 0,
      );
      expect(canDelete(unknown), isFalse);
      expect(canDelete(used), isFalse);
      expect(canDelete(unused), isTrue);
    },
  );
}
