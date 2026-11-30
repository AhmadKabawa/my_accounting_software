import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/colors/domain/entity/catalog_color.dart';
import 'package:accounting_software/app/features/catalog/colors/domain/entity/color_list_query.dart';
import 'package:accounting_software/app/features/catalog/colors/domain/colors_capabilities.dart';
import 'package:accounting_software/app/features/catalog/colors/presentation/widgets/colors_filter_bar.dart';
import 'package:accounting_software/app/features/catalog/colors/presentation/colors_list_config.dart';
import 'package:accounting_software/app/features/catalog/colors/presentation/localization/colors_keys.dart';

void main() {
  test('Hue sorting stays hidden until the backend capability is enabled', () {
    expect(ColorsCapabilities.serverHue, isFalse);
    expect(
      ColorsFilterBar.sortOptions.map((option) => option.key),
      isNot(contains('hue')),
    );
  });

  test('color list keeps usage-gated deletion and database sort keys', () {
    final config = colorsListConfig;
    expect(config.capabilities.duplicate, isFalse);
    expect(config.flows!.deleteDisabledReasonKey, ColorsKeys.deleteBlocked);
    expect(config.sort.tableKey(const ColorListQuery()), 'sort_order');
    expect(
      config.sort.tableKey(
        const ColorListQuery().withSort(ColorSortField.newest, true),
      ),
      isNull,
    );

    final canDelete = config.flows!.canDelete!;
    const unknown = CatalogColor(
      id: 1,
      name: 'Black',
      code: 'BLACK',
      isActive: true,
      sortOrder: 1,
    );
    const used = CatalogColor(
      id: 2,
      name: 'White',
      code: 'WHITE',
      isActive: true,
      sortOrder: 2,
      productCount: 1,
      componentCount: 0,
    );
    const unused = CatalogColor(
      id: 3,
      name: 'Blue',
      code: 'BLUE',
      isActive: true,
      sortOrder: 3,
      productCount: 0,
      componentCount: 0,
    );
    expect(canDelete(unknown), isFalse);
    expect(canDelete(used), isFalse);
    expect(canDelete(unused), isTrue);
  });
}
