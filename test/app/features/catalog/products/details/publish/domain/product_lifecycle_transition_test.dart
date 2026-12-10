import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/entities/product_lifecycle_action.dart';

void main() {
  group('ProductLifecycleTransition', () {
    test('draft can be published or archived', () {
      expect(
        ProductLifecycleTransition.targetStatus(
          'draft',
          ProductLifecycleAction.publish,
        ),
        'published',
      );
      expect(
        ProductLifecycleTransition.targetStatus(
          'draft',
          ProductLifecycleAction.archive,
        ),
        'archived',
      );
    });

    test('published can only be archived from the UI lifecycle', () {
      expect(
        ProductLifecycleTransition.targetStatus(
          'published',
          ProductLifecycleAction.archive,
        ),
        'archived',
      );
      expect(
        ProductLifecycleTransition.targetStatus(
          'published',
          ProductLifecycleAction.restore,
        ),
        isNull,
      );
      expect(
        ProductLifecycleTransition.targetStatus(
          'published',
          ProductLifecycleAction.publish,
        ),
        isNull,
      );
    });

    test('archived can only be restored to draft', () {
      expect(
        ProductLifecycleTransition.targetStatus(
          'archived',
          ProductLifecycleAction.restore,
        ),
        'draft',
      );
      expect(
        ProductLifecycleTransition.targetStatus(
          'archived',
          ProductLifecycleAction.publish,
        ),
        isNull,
      );
      expect(
        ProductLifecycleTransition.targetStatus(
          'archived',
          ProductLifecycleAction.archive,
        ),
        isNull,
      );
    });
  });
}
