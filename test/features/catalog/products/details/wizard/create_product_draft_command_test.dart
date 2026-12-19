import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/create_product_draft_command.dart';

void main() {
  test('uses the atomic RPC arguments and never sends backend status', () {
    final command = CreateProductDraftCommand(
      header: const {
        'name': 'Sample product',
        'slug': 'vaude-ts-000001',
        'product_type_id': 4,
        'authenticity_status': 'unknown',
      },
      categories: const [
        {'category_id': 8, 'is_primary': true},
      ],
      genderIds: const [2, 3],
    );

    final json = command.toJson();
    expect(json['p_copy_size_groups'], isTrue);
    expect(json['p_copy_sizes'], isFalse);
    expect(json['p_gender_ids'], [2, 3]);
    expect(json['p_categories'], [
      {'category_id': 8, 'is_primary': true},
    ]);
    expect((json['p_header'] as Map).containsKey('status'), isFalse);
  });

  test(
    'rejects unknown keys, missing required values, and multiple primaries',
    () {
      expect(
        () => CreateProductDraftCommand(
          header: const {
            'name': 'Product',
            'product_type_id': 1,
            'status': 'draft',
          },
        ),
        throwsArgumentError,
      );
      expect(
        () => CreateProductDraftCommand(header: const {'name': 'Product'}),
        throwsArgumentError,
      );
      expect(
        () => CreateProductDraftCommand(
          header: const {'name': 'Product', 'product_type_id': 1},
          categories: const [
            {'category_id': 1, 'is_primary': true},
            {'category_id': 2, 'is_primary': true},
          ],
        ),
        throwsArgumentError,
      );
    },
  );
}
