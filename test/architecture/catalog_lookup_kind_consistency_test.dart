import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/foundation/quick_create/quick_create_launcher.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/quick_add_coordinator.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/quick_create_permissions.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

const _featureFolders = <CatalogLookupKind, String>{
  CatalogLookupKind.productTypes: 'product_types',
  CatalogLookupKind.brands: 'brands',
  CatalogLookupKind.countries: 'countries',
  CatalogLookupKind.categories: 'categories',
  CatalogLookupKind.genders: 'genders',
  CatalogLookupKind.colors: 'colors',
  CatalogLookupKind.units: 'units',
  CatalogLookupKind.ageGroups: 'age_groups',
  CatalogLookupKind.seasons: 'seasons',
  CatalogLookupKind.collections: 'collections',
  CatalogLookupKind.sports: 'sports',
  CatalogLookupKind.tags: 'tags',
  CatalogLookupKind.materials: 'materials',
  CatalogLookupKind.fabricTypes: 'fabric_types',
  CatalogLookupKind.careInstructions: 'care_instructions',
};

void main() {
  test(
    'all catalog lookups map to a quick-create kind and master-data permission',
    () {
      final kinds = CatalogLookupKind.values;
      expect(kinds, hasLength(15));
      expect(kinds.map((kind) => kind.table).toSet(), hasLength(kinds.length));
      expect(_featureFolders.keys.toSet(), kinds.toSet());

      for (final kind in kinds) {
        final quickKind = QuickAddCoordinator.quickCreateKindFor(kind);
        expect(QuickCreateKind.values, contains(quickKind), reason: kind.name);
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

      for (final kind in CatalogLookupKind.values) {
        expect(
          source,
          contains('CatalogLookupKind.${kind.name}'),
          reason: '${kind.name} must be covered by the lookup query contract',
        );
      }

      expect(source, contains("CatalogLookupKind.brands => 'id,name,slug'"));
      expect(
        source,
        contains(
          "CatalogLookupKind.categories => 'id,name,slug,parent_id,sort_order'",
        ),
      );
      expect(
        source,
        contains("CatalogLookupKind.units => 'id,name,symbol,unit_type'"),
      );
      expect(
        source,
        contains(
          "CatalogLookupKind.brands || CatalogLookupKind.categories => 'slug'",
        ),
      );
      expect(source, contains("CatalogLookupKind.units => 'symbol'"));
      expect(source, contains("_ => 'code'"));
      expect(source, contains('sort_order.asc.nullslast,name.asc,id.asc'));
    },
  );

  test(
    'each lookup kind resolves to its CRUD endpoint and full CRUD transport',
    () {
      final catalogRoot = Directory(
        [
          Directory.current.path,
          'lib',
          'app',
          'features',
          'catalog',
        ].join(Platform.pathSeparator),
      );
      final missing = <String>[];

      for (final entry in _featureFolders.entries) {
        final kind = entry.key;
        final featureRoot = Directory(
          '${catalogRoot.path}${Platform.pathSeparator}${entry.value}',
        );
        if (!featureRoot.existsSync()) {
          missing.add('${kind.name}: feature directory missing');
          continue;
        }

        final endpointFiles = featureRoot
            .listSync(recursive: true)
            .whereType<File>()
            .where((file) =>
              file.path.endsWith('_endpoint.dart') ||
              file.path.endsWith('_endpoints.dart'))
            .toList(growable: false);
        final expectedPath = "'/rest/v1/${kind.table}'";
        final endpointMatches = endpointFiles.where(
          (file) => file.readAsStringSync().contains(expectedPath),
        );
        if (endpointMatches.isEmpty) {
          missing.add('${kind.name}: endpoint $expectedPath');
          continue;
        }

        final endpointSource = endpointMatches.first.readAsStringSync();
        final endpointClass = RegExp(
          r'abstract final class (\w+Endpoints?)',
        ).firstMatch(endpointSource)?.group(1);
        if (endpointClass == null) {
          missing.add('${kind.name}: endpoint class');
          continue;
        }

        final datasourceRoot = Directory(
          '${featureRoot.path}${Platform.pathSeparator}data${Platform.pathSeparator}datasources',
        );
        if (!datasourceRoot.existsSync()) {
          missing.add('${kind.name}: datasource directory');
          continue;
        }
        final implementations = datasourceRoot
            .listSync(recursive: true)
            .whereType<File>()
            .where((file) => file.path.endsWith('_remote_data_source_impl.dart'))
            .toList(growable: false);
        final implementation = implementations.where(
          (file) => file.readAsStringSync().contains('$endpointClass.collection'),
        );
        if (implementation.isEmpty) {
          missing.add('${kind.name}: CRUD implementation for $endpointClass');
          continue;
        }

        final source = implementation.first.readAsStringSync();
        for (final operation in ['getPaginated<', '.post', '.patch', '.delete(']) {
          if (!source.contains(operation)) {
            missing.add('${kind.name}: missing $operation');
          }
        }
      }

      expect(
        missing,
        isEmpty,
        reason: 'CRUD lookup mappings are incomplete: ${missing.join('; ')}',
      );
    },
  );
}
