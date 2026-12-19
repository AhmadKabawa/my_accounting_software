import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/features/catalog/sports/domain/entity/sport_list_query.dart';
import 'package:accounting_software/app/features/catalog/sports/presentation/sports_list_config.dart';

void main() {
  test(
    'sports list uses database-backed order column and shared CRUD cards',
    () {
      final config = sportsListConfig;
      expect(config.screenId, 'catalog.sports');
      expect(config.manageAccess, Permissions.masterData.manage);
      expect(config.viewModes, [
        AppViewMode.table,
        AppViewMode.cards,
        AppViewMode.grid,
      ]);
      expect(config.capabilities.duplicate, isFalse);
      expect(config.sort.options.map((option) => option.key), [
        'order',
        'name',
        'code',
      ]);
      expect(config.sort.tableKey(const SportListQuery()), 'sort_order');
      expect(config.filterControls, isNotNull);
      expect(config.activeFilters, isNotNull);
      expect(config.flows, isNotNull);
      expect(config.bulk, isNotNull);
      expect(config.dataSection, isNotNull);
    },
  );
}
