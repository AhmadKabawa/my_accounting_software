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
  CatalogLookupKind.sizeGroups: 'size_systems/groups',
  CatalogLookupKind.sizes: 'size_systems/sizes',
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
    'lookup kinds map to a CRUD feature or an explicit entity-picker exception',
    () {
      final kinds = CatalogLookupKind.values;
      expect(kinds, hasLength(18));
      expect(
        _featureFolders.keys.toSet(),
        kinds.where((kind) => kind != CatalogLookupKind.products).toSet(),
      );
      expect(kinds.map((kind) => kind.table).toSet(), hasLength(18));

      for (final kind in kinds) {
        final quickKind = QuickAddCoordinator.quickCreateKindFor(kind);
        if (quickKind == null) {
          expect({
            CatalogLookupKind.products,
            CatalogLookupKind.sizeGroups,
            CatalogLookupKind.sizes,
          }, contains(kind));
          continue;
        }
        expect(QuickCreateKind.values, contains(quickKind));
        expect(
          QuickCreatePermissions.permissionFor(quickKind),
          Permissions.masterData.manage,
        );
      }
    },
  );

  test('size lookups are local and scoped by their parent group', () {
    expect(CatalogLookupKind.sizeGroups.capabilities.serverPaged, isFalse);
    expect(CatalogLookupKind.sizes.capabilities.serverPaged, isFalse);
    expect(CatalogLookupKind.sizes.capabilities.supportsParentFilter, isTrue);
    expect(
      CatalogLookupKind.sizeGroups.capabilities.supportsParentFilter,
      isFalse,
    );
  });

  test('lookup datasource covers each kind and its query projection', () {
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
    final source = sourceFile.readAsStringSync().replaceAll('\r\n', '\n');

    expect(source, contains(r"AppEndpoint('/rest/v1/${kind.table}')"));
    expect(source, contains('String _selectFor(CatalogLookupKind kind)'));
    expect(source, contains('String _orderFor(CatalogLookupKind kind'));
    expect(source, contains('String _codeColumn(CatalogLookupKind kind)'));

    for (final kind in CatalogLookupKind.values) {
      expect(source, contains('CatalogLookupKind.' + kind.name));
    }

    expect(
      source,
      contains("CatalogLookupKind.products => 'id,name,model_code,status'"),
    );
    expect(source, contains("CatalogLookupKind.brands => 'id,name,slug'"));
    expect(
      source,
      contains("CatalogLookupKind.sizeGroups => 'id,name,code,is_active'"),
    );
    expect(
      source,
      contains(
        "CatalogLookupKind.sizes =>\n      'id,name,code,size_group_id,sort_order,is_active'",
      ),
    );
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
    final normalizedSource = source.replaceAll(RegExp(r'\\s+'), ' ');
    expect(
      normalizedSource,
      contains(
        "CatalogLookupKind.brands || CatalogLookupKind.categories || CatalogLookupKind.tags => 'slug'",
      ),
    );
    expect(source, contains("CatalogLookupKind.products => 'model_code'"));
    expect(source, contains("CatalogLookupKind.units => 'symbol'"));
    expect(source, contains("_ => 'code'"));
    expect(source, contains('sort_order.asc.nullslast,name.asc,id.asc'));
  });

  test('each lookup kind has a matching CRUD endpoint and implementation', () {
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
        catalogRoot.path + Platform.pathSeparator + entry.value,
      );
      if (!featureRoot.existsSync()) {
        missing.add(kind.name + ': feature directory');
        continue;
      }

      final endpointFiles = <File>[];
      final featureEntries = featureRoot.listSync(recursive: true);
      final featureFiles = featureEntries.whereType<File>();
      for (final file in featureFiles) {
        if (file.path.endsWith('_endpoint.dart') ||
            file.path.endsWith('_endpoints.dart')) {
          endpointFiles.add(file);
        }
      }

      final expectedPath = "'/rest/v1/" + kind.table + "'";
      File? endpointFile;
      for (final file in endpointFiles) {
        if (file.readAsStringSync().contains(expectedPath)) {
          endpointFile = file;
          break;
        }
      }
      if (endpointFile == null) {
        missing.add(kind.name + ': endpoint ' + expectedPath);
        continue;
      }

      final endpointSource = endpointFile.readAsStringSync();
      final endpointClass = RegExp(
        r'abstract final class (\w+Endpoints?)',
      ).firstMatch(endpointSource)?.group(1);
      if (endpointClass == null) {
        missing.add(kind.name + ': endpoint class');
        continue;
      }

      final datasourceRoot = Directory(
        featureRoot.path +
            Platform.pathSeparator +
            'data' +
            Platform.pathSeparator +
            'datasources',
      );
      if (!datasourceRoot.existsSync()) {
        missing.add(kind.name + ': datasource directory');
        continue;
      }

      const operations = ['getPaginated<', '.post', '.patch', '.delete('];
      final datasourceEntries = datasourceRoot.listSync(recursive: true);
      final datasourceFiles = datasourceEntries.whereType<File>();
      final candidates = <File>[];
      for (final file in datasourceFiles) {
        if (!file.path.endsWith('_remote_data_source_impl.dart')) continue;
        if (file.readAsStringSync().contains(endpointClass + '.collection')) {
          candidates.add(file);
        }
      }

      final hasCompleteCrud = candidates.any((file) {
        final source = file.readAsStringSync();
        return operations.every(source.contains);
      });
      if (!hasCompleteCrud) {
        missing.add(kind.name + ': CRUD implementation is incomplete');
      }
    }

    expect(missing, isEmpty);
  });
}
