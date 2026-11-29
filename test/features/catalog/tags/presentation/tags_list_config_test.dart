import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/features/catalog/tags/presentation/tags_list_config.dart';

void main() {
  test('tag list uses shared CRUD with duplicate disabled', () {
    final config = tagsListConfig;
    expect(config.screenId, 'catalog.tags');
    expect(config.manageAccess, Permissions.masterData.manage);
    expect(config.viewModes, [
      AppViewMode.table,
      AppViewMode.cards,
      AppViewMode.grid,
    ]);
    expect(config.capabilities.duplicate, isFalse);
    expect(config.capabilities.bulkSelection, isTrue);
    expect(config.sort.options.map((option) => option.key), ['name', 'slug']);
    expect(config.filterControls, isNotNull);
    expect(config.activeFilters, isNotNull);
    expect(config.flows, isNotNull);
    expect(config.bulk, isNotNull);
    expect(config.dataSection, isNotNull);
  });
}
