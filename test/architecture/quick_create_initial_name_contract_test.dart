import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  String readRepositoryFile(String relativePath) {
    final file = File(
      '${Directory.current.path}${Platform.pathSeparator}'
      '${relativePath.replaceAll('/', Platform.pathSeparator)}',
    );
    expect(file.existsSync(), isTrue, reason: relativePath);
    return file.readAsStringSync();
  }

  group('quick-create initialName editor contracts', () {
    const editorNameOwners = <String, String>{
      'lib/app/features/catalog/countries/presentation/dialogs/country_editor_dialog.dart':
          'item?.name ??',
      'lib/app/features/catalog/genders/presentation/dialogs/gender_editor_dialog.dart':
          'gender?.name ??',
      'lib/app/features/catalog/units/presentation/dialogs/unit_editor_dialog.dart':
          'unit?.name ??',
      'lib/app/features/catalog/age_groups/presentation/dialogs/age_group_editor_dialog.dart':
          'x?.name ??',
      'lib/app/features/catalog/seasons/presentation/dialogs/seasons_editor_dialog.dart':
          'item?.name ??',
      'lib/app/features/catalog/collections/presentation/dialogs/collections_editor_dialog.dart':
          'item?.name ??',
      'lib/app/features/catalog/materials/presentation/dialogs/materials_editor_dialog.dart':
          'item?.name ??',
      'lib/app/features/catalog/fabric_types/presentation/dialogs/fabric_types_editor_dialog.dart':
          'item?.name ??',
      'lib/app/features/catalog/care_instructions/presentation/dialogs/care_instruction_editor_dialog.dart':
          'item?.name ??',
    };

    test(
      'all nine remaining editors preserve edit values before quick-create name',
      () {
        for (final entry in editorNameOwners.entries) {
          final source = readRepositoryFile(entry.key);
          expect(
            source,
            contains('final String? initialName;'),
            reason: entry.key,
          );
          expect(
            source,
            contains('widget.initialName!.trim()'),
            reason: entry.key,
          );
          expect(source, contains(entry.value), reason: entry.key);
          expect(
            source.indexOf(entry.value),
            lessThan(source.indexOf('widget.initialName!.trim()')),
            reason:
                'Existing entity values must take precedence in ${entry.key}',
          );
        }
      },
    );

    test('every quick-create kind forwards initialName to its editor', () {
      final source = readRepositoryFile(
        'lib/app/quick_create/app_quick_create_launcher.dart',
      );
      const handlers = <String, String>{
        'productType': 'showProductTypeEditor',
        'brand': 'showBrandEditor',
        'category': 'showCategoryEditor',
        'color': 'showColorEditor',
        'country': 'showCountryEditor',
        'gender': 'showGenderEditor',
        'unit': 'showUnitEditor',
        'ageGroup': 'showAgeGroupEditor',
        'season': 'showSeasonEditor',
        'collection': 'showCollectionEditor',
        'sport': 'showSportEditor',
        'tag': 'showTagEditor',
        'material': 'showMaterialEditor',
        'fabricType': 'showFabricTypeEditor',
        'careInstruction': 'showCareInstructionEditor',
      };

      for (final entry in handlers.entries) {
        expect(
          source,
          contains('QuickCreateKind.${entry.key}:'),
          reason: 'Missing handler for ${entry.key}',
        );
        expect(
          source,
          contains('${entry.value}(context, initialName: initialName)'),
          reason: 'initialName is not forwarded by ${entry.key}',
        );
      }
    });
  });
}
