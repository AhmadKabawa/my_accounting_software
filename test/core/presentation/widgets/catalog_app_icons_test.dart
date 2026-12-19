import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon_data.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';

void main() {
  test('catalog areas expose distinct material icons', () {
    final icons = [
      AppIcons.brands,
      AppIcons.productTypes,
      AppIcons.units,
      AppIcons.optionSets,
      AppIcons.attributes,
      AppIcons.colors,
      AppIcons.categories,
      AppIcons.materials,
      AppIcons.fabricTypes,
      AppIcons.tags,
      AppIcons.sports,
      AppIcons.genders,
      AppIcons.ageGroups,
    ];

    expect(icons, everyElement(isA<MaterialIconData>()));
    expect(icons.toSet(), hasLength(icons.length));
  });

  test('catalog icon mappings retain their intended outlined symbols', () {
    void expectIcon(AppIconData icon, IconData data) {
      expect(
        icon,
        isA<MaterialIconData>().having((value) => value.data, 'data', data),
      );
    }

    expectIcon(AppIcons.materials, Icons.layers_outlined);
    expectIcon(AppIcons.genders, Icons.wc_outlined);
    expectIcon(AppIcons.ageGroups, Icons.child_care_outlined);
    expectIcon(AppIcons.careInstructions, Icons.local_laundry_service_outlined);
    expectIcon(AppIcons.collections, Icons.collections_bookmark_outlined);
    expectIcon(AppIcons.countries, Icons.public_outlined);
    expectIcon(AppIcons.sizeSystems, Icons.square_foot_outlined);
    expectIcon(AppIcons.fabricTypes, Icons.texture);
    expectIcon(AppIcons.categories, Icons.account_tree_outlined);
  });
}
