import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/foundation/quick_create/quick_create_launcher.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/quick_add_coordinator.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/quick_create_permissions.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

void main() {
  test(
    'all catalog lookups map to a quick-create kind and master-data permission',
    () {
      final kinds = CatalogLookupKind.values;
      expect(kinds, hasLength(15));
      expect(kinds.map((kind) => kind.table).toSet(), hasLength(kinds.length));

      for (final kind in kinds) {
        final quickKind = QuickAddCoordinator.quickCreateKindFor(kind);
        final expectedQuickKind = switch (kind) {
          CatalogLookupKind.productTypes => QuickCreateKind.productType,
          CatalogLookupKind.brands => QuickCreateKind.brand,
          CatalogLookupKind.categories => QuickCreateKind.category,
          CatalogLookupKind.colors => QuickCreateKind.color,
          CatalogLookupKind.countries => QuickCreateKind.country,
          CatalogLookupKind.genders => QuickCreateKind.gender,
          CatalogLookupKind.units => QuickCreateKind.unit,
          CatalogLookupKind.ageGroups => QuickCreateKind.ageGroup,
          CatalogLookupKind.seasons => QuickCreateKind.season,
          CatalogLookupKind.collections => QuickCreateKind.collection,
          CatalogLookupKind.sports => QuickCreateKind.sport,
          CatalogLookupKind.tags => QuickCreateKind.tag,
          CatalogLookupKind.materials => QuickCreateKind.material,
          CatalogLookupKind.fabricTypes => QuickCreateKind.fabricType,
          CatalogLookupKind.careInstructions => QuickCreateKind.careInstruction,
        };
        expect(quickKind, expectedQuickKind, reason: kind.name);
        expect(
          QuickCreatePermissions.permissionFor(quickKind),
          Permissions.masterData.manage,
          reason: kind.name,
        );
      }
    },
  );

  test(
    'lookup datasource defines select, code projection and ordering per kind',
    () {
      final sourceFile = File(
        [
          Directory.current.path,
          'lib',
          'app',
          'features',
          'catalog',
          'products',
          'data',
          'datasources',
          'catalog_lookup_remote_data_source.dart',
        ].join(Platform.pathSeparator),
      );
      final source = sourceFile.readAsStringSync();

      expect(source, contains(r"AppEndpoint('/rest/v1/${kind.table}')"));
      expect(source, contains('String _selectFor(CatalogLookupKind kind)'));
      expect(source, contains('String _orderFor(CatalogLookupKind kind'));
      expect(source, contains('String _codeColumn(CatalogLookupKind kind)'));

      final selectStart = source.indexOf('String _selectFor');
      final orderStart = source.indexOf('String _orderFor');
      final codeStart = source.indexOf('String _codeColumn');
      final parseStart = source.indexOf('CatalogLookup _parseRow');
      expect(selectStart, greaterThanOrEqualTo(0));
      expect(orderStart, greaterThan(selectStart));
      expect(codeStart, greaterThan(orderStart));
      expect(parseStart, greaterThan(codeStart));
      final parseSection = source.substring(parseStart);
      final selectSection = source.substring(selectStart, orderStart);
      final orderSection = source.substring(orderStart, codeStart);
      final codeSection = source.substring(codeStart, parseStart);
      const sortOrderedKinds = {
        CatalogLookupKind.categories,
        CatalogLookupKind.colors,
        CatalogLookupKind.ageGroups,
        CatalogLookupKind.sports,
        CatalogLookupKind.careInstructions,
        CatalogLookupKind.genders,
        CatalogLookupKind.productTypes,
      };

      for (final kind in CatalogLookupKind.values) {
        expect(
          selectSection,
          contains('CatalogLookupKind.${kind.name}'),
          reason: '${kind.name} must have an explicit select projection',
        );
        if (sortOrderedKinds.contains(kind)) {
          expect(
            orderSection,
            contains('CatalogLookupKind.${kind.name}'),
            reason: '${kind.name} must use sort_order ordering',
          );
        } else {
          expect(
            orderSection,
            contains("_ => 'name.asc,id.asc'"),
            reason: '${kind.name} must have a deterministic default order',
          );
        }
      }

      expect(
        parseSection,
        contains('parentId: kind == CatalogLookupKind.categories'),
      );
      expect(parseSection, contains("sortOrder: parseInt(row['sort_order'])"));

      expect(codeSection, contains("CatalogLookupKind.brands => 'id,name,slug'"));
      expect(
        codeSection,
        contains(
          "CatalogLookupKind.categories => 'id,name,slug,parent_id,sort_order'",
        ),
      );
      expect(
        codeSection,
        contains("CatalogLookupKind.units => 'id,name,symbol,unit_type'"),
      );
      expect(
        codeSection,
        contains(
          "CatalogLookupKind.brands || CatalogLookupKind.categories => 'slug'",
        ),
      );
      expect(codeSection, contains("CatalogLookupKind.units => 'symbol'"));
      expect(codeSection, contains("_ => 'code'"));
      expect(orderSection, contains('sort_order.asc.nullslast,name.asc,id.asc'));
    },
  );

  test(
    'CRUD datasource endpoints are discoverable for each catalog lookup',
    () {
      final featureRoot = Directory(
        [
          Directory.current.path,
          'lib',
          'app',
          'features',
          'catalog',
        ].join(Platform.pathSeparator),
      );
      final files = featureRoot
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart'))
          .where((file) => file.path.contains('/data/datasources/'))
          .where(
            (file) =>
                file.path.contains('remote_data_source') ||
                file.path.contains('remote_datasource'),
          )
          .where(
            (file) =>
                !file.path.endsWith('catalog_lookup_remote_data_source.dart'),
          )
          .toList(growable: false);

      final missing = <String>[];
      for (final kind in CatalogLookupKind.values) {
        final endpoint = "'/rest/v1/${kind.table}'";
        final matches = files
            .where((file) => file.readAsStringSync().contains(endpoint))
            .toList(growable: false);
        if (matches.isEmpty) {
          missing.add(kind.name);
          continue;
        }

        final expectedCodeColumn = switch (kind) {
          CatalogLookupKind.brands || CatalogLookupKind.categories => 'slug',
          CatalogLookupKind.units => 'symbol',
          _ => 'code',
        };
        for (final file in matches) {
          final body = file.readAsStringSync();
          expect(
            body,
            contains(expectedCodeColumn),
            reason:
                '${file.path} should project lookup code column $expectedCodeColumn',
          );
          if (const {
            CatalogLookupKind.productTypes,
            CatalogLookupKind.categories,
            CatalogLookupKind.colors,
            CatalogLookupKind.ageGroups,
            CatalogLookupKind.sports,
            CatalogLookupKind.careInstructions,
            CatalogLookupKind.genders,
          }.contains(kind)) {
            expect(
              body,
              contains('sort_order'),
              reason: '${file.path} should retain sort_order for ${kind.name}',
            );
          }
        }
      }

      expect(
        missing,
        isEmpty,
        reason: 'CRUD datasource endpoints not found for: ${missing.join(', ')}',
      );
    },
  );
}
