import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _package = 'package:accounting_software/';
const _detailsRoot = 'lib/app/features/catalog/products/details/';
final _directive = RegExp(
  r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''',
  multiLine: true,
);
final _ownerPath = RegExp(
  r'^lib/app/features/catalog/products/details/([^/]+)/',
);

String _posix(String path) => path.replaceAll(r'\', '/');

String? _resolve(String importer, String spec) {
  if (spec.startsWith('dart:')) return null;
  if (spec.startsWith('package:')) {
    return spec.startsWith(_package)
        ? 'lib/${spec.substring(_package.length)}'
        : null;
  }
  final segments = importer.split('/')..removeLast();
  for (final part in spec.split('/')) {
    if (part == '..') {
      if (segments.isNotEmpty) segments.removeLast();
    } else if (part != '.' && part.isNotEmpty) {
      segments.add(part);
    }
  }
  return segments.join('/');
}

Map<String, String> _readDetailsSources() => {
  for (final file
      in Directory(_detailsRoot)
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart')))
    _posix(file.path): file.readAsStringSync(),
};

bool _isAllowedWizardPickerImport(String importer, String target) =>
    importer.startsWith('lib/app/features/catalog/products/details/wizard/') &&
    (target ==
            'lib/app/features/catalog/products/details/pickers/presentation/pickers.dart' ||
        target ==
            'lib/app/features/catalog/products/details/pickers/di/pickers_di.dart');

// Attribute-value and product option-set editors use the shared catalog picker wrapper.
bool _isAllowedCatalogEntityPickerImport(String importer, String target) =>
    target ==
        'lib/app/features/catalog/shared/presentation/widgets/catalog_entity_picker_field.dart' &&
    (importer ==
            'lib/app/features/catalog/products/details/shared/presentation/lookup_picker_field.dart' ||
        importer ==
            'lib/app/features/catalog/products/details/attributes/presentation/sections/type_attributes_block.dart' ||
        importer ==
            'lib/app/features/catalog/products/details/attributes/presentation/sections/product_option_set_editor.dart' ||
        importer ==
            'lib/app/features/catalog/products/details/attributes/presentation/sections/product_attribute_field.dart');

// CAT-09: explicitly approved shared contracts used by product details.
// Keep this exact-file allow-list narrow; sibling feature implementations remain forbidden.
bool _isApprovedSharedContractImport(String importer, String target) =>
    const <String, Set<String>>{
      'lib/app/features/catalog/products/details/shared/sales_units/sales_units_summary_calculator.dart': {
        'lib/app/features/catalog/shared/domain/variant_rollup_calculator.dart',
        'lib/app/features/catalog/shared/domain/variant_scope.dart',
      },
      'lib/app/features/catalog/products/details/shared/sales_units/sales_units_control_panel.dart': {
        'lib/app/features/catalog/shared/domain/variant_scope.dart',
        'lib/app/features/catalog/shared/presentation/widgets/scope_picker.dart',
        'lib/app/features/catalog/shared/presentation/widgets/scope_lookup_field.dart',
      },
      'lib/app/features/catalog/products/details/shell/presentation/widgets/product_details_header_summary.dart': {
        'lib/app/features/catalog/shared/presentation/tasks/product_quick_actions.dart',
      },
      'lib/app/features/catalog/products/details/shell/presentation/widgets/product_details_page_content.dart': {
        'lib/app/features/catalog/products/details/wizard/presentation/localization/wizard_keys.dart',
        'lib/app/features/catalog/products/details/wizard/presentation/product_quick_setup_access.dart',
      },
      'lib/app/features/catalog/products/details/shell/presentation/widgets/product_details_rollup_header.dart': {
        'lib/app/features/catalog/shared/domain/product_context.dart',
        'lib/app/features/catalog/shared/domain/product_context_repository.dart',
        'lib/app/features/catalog/shared/domain/product_rollup_repository.dart',
        'lib/app/features/catalog/shared/presentation/line/product_line.dart',
        'lib/app/features/catalog/shared/presentation/line/product_line_profile.dart',
        'lib/app/features/catalog/shared/presentation/tasks/product_task_keys.dart',
      },
      'lib/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_product_line.dart': {
        'lib/app/features/catalog/shared/domain/product_rollup_repository.dart',
        'lib/app/features/catalog/shared/presentation/line/product_line.dart',
        'lib/app/features/catalog/shared/presentation/line/product_line_profile.dart',
        'lib/app/features/catalog/shared/presentation/tasks/product_task_keys.dart',
      },
      'lib/app/features/catalog/products/details/pricing/domain/product_price_rollups.dart': {
        'lib/app/features/catalog/shared/domain/product_rollup_repository.dart',
        'lib/app/features/catalog/shared/domain/variant_rollup_calculator.dart',
        'lib/app/features/catalog/shared/domain/variant_scope.dart',
      },
      'lib/app/features/catalog/products/details/variants/presentation/logic/variant_matrix_inheritance.dart': {
        'lib/app/features/catalog/shared/domain/allowed_price_list.dart',
        'lib/app/features/catalog/shared/domain/product_variant_facts_repository.dart',
        'lib/app/features/catalog/shared/domain/variant_inheritance.dart',
        'lib/app/features/catalog/shared/domain/variant_rollup_calculator.dart',
        'lib/app/features/catalog/shared/domain/variant_scope.dart',
      },
      'lib/app/features/catalog/products/details/variants/presentation/sections/variant_matrix_inheritance_fields.dart': {
        'lib/app/features/catalog/shared/domain/variant_inheritance.dart',
      },
      'lib/app/features/catalog/products/details/variants/domain/product_variant_batch.dart': {
        'lib/app/features/catalog/products/details/barcodes/domain/entities/product_barcode_data.dart',
      },
    }[importer]?.contains(target) ??
    false;

Set<String> catalogDetailsBoundaryViolations(Map<String, String> sources) {
  final violations = <String>{};
  for (final entry in sources.entries) {
    final importer = entry.key;
    final owner = _ownerPath.firstMatch(importer)?.group(1);
    if (owner == null) continue;

    for (final match in _directive.allMatches(entry.value)) {
      final target = _resolve(importer, match.group(1)!);
      if (target == null) continue;

      final targetOwner = _ownerPath.firstMatch(target)?.group(1);
      if (targetOwner != null &&
          targetOwner != 'shared' &&
          targetOwner != owner &&
          !_isAllowedWizardPickerImport(importer, target) &&
          !_isApprovedSharedContractImport(importer, target)) {
        violations.add('$importer -> $target (sibling owner import)');
      }

      if (target.startsWith('lib/app/features/catalog/') &&
          !target.startsWith(_detailsRoot) &&
          !target.startsWith('lib/app/features/catalog/products/domain/') &&
          !target.startsWith('lib/app/features/catalog/products/di/') &&
          target !=
              'lib/app/features/catalog/products/presentation/product_details_header_access.dart' &&
          !target.startsWith(
            'lib/app/features/catalog/products/presentation/routing/',
          ) &&
          !_isAllowedCatalogEntityPickerImport(importer, target) &&
          !_isApprovedSharedContractImport(importer, target)) {
        violations.add('$importer -> $target (catalog feature boundary)');
      }
    }
  }
  return violations;
}

void main() {
  test('CAT-02 detail owners communicate through shared contracts only', () {
    final sources = _readDetailsSources();
    expect(sources, isNotEmpty, reason: 'CAT-02 details source was not found');

    expect(
      catalogDetailsBoundaryViolations(sources),
      isEmpty,
      reason:
          'Sibling details owners must communicate through details/shared. '
          'Do not import other catalog feature implementations.',
    );
  });

  test('wizard may import only the two approved picker entry points', () {
    final sources = {
      'lib/app/features/catalog/products/details/wizard/example.dart': """
import 'package:accounting_software/app/features/catalog/products/details/pickers/presentation/pickers.dart';
import 'package:accounting_software/app/features/catalog/products/details/pickers/di/pickers_di.dart';
""",
    };
    expect(catalogDetailsBoundaryViolations(sources), isEmpty);
  });

  test('other picker implementation files remain forbidden to wizard', () {
    final sources = {
      'lib/app/features/catalog/products/details/wizard/example.dart': """
import 'package:accounting_software/app/features/catalog/products/details/pickers/data/picker_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/pickers/presentation/cubit/lookup_picker_cubit.dart';
""",
    };
    expect(catalogDetailsBoundaryViolations(sources), hasLength(2));
  });

  test(
    'only approved detail consumers may use the catalog entity picker contract',
    () {
      const target =
          'package:accounting_software/app/features/catalog/shared/presentation/widgets/catalog_entity_picker_field.dart';
      final allowed = catalogDetailsBoundaryViolations({
        'lib/app/features/catalog/products/details/shared/presentation/lookup_picker_field.dart':
            "import '$target';",
        'lib/app/features/catalog/products/details/attributes/presentation/sections/type_attributes_block.dart':
            "import '$target';",
      });
      expect(allowed, isEmpty);

      final forbidden = catalogDetailsBoundaryViolations({
        'lib/app/features/catalog/products/details/basic/example.dart':
            "import '$target';",
      });
      expect(forbidden, isNotEmpty);
    },
  );

  test('the boundary rule detects sibling imports', () {
    expect(
      catalogDetailsBoundaryViolations({
        'lib/app/features/catalog/products/details/basic/example.dart': '''
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/sections/product_blocks.dart';
''',
      }),
      isNotEmpty,
    );
  });
}
