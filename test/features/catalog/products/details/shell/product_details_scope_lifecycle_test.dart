import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_result.dart';

class _Section implements ProductSection {
  _Section(this.sectionKey, {this.dirty = false});

  bool dirty;

  @override
  final ProductSectionKey sectionKey;

  @override
  bool get isDirty => dirty;

  @override
  int get dirtyChanges => dirty ? 2 : 0;

  @override
  List<SectionIssue> validate() => const [];

  @override
  Map<String, Object?> buildPayload() => {};

  @override
  void onSaved(
    ProductDefinitionSaveResult result, {
    required Map<String, Object?> submittedPayload,
  }) {}

  @override
  void discard() => dirty = false;
}

void main() {
  group('ProductDetailsScope lazy section lifecycle', () {
    late ProductDraftRegistry registry;
    late ProductDetailsScope scope;

    setUp(() {
      registry = ProductDraftRegistry();
      scope = ProductDetailsScope(
        productId: 42,
        readOnly: false,
        canManage: true,
        registry: registry,
      );
    });

    test('does not instantiate or register sections before first access', () {
      var creations = 0;
      ProductSection create() {
        creations++;
        return _Section(ProductSectionKey.colors);
      }

      expect(scope.loadedSections, isEmpty);
      expect(registry.sections, isEmpty);
      expect(creations, 0);

      final section = scope.ensure(ProductSectionKey.colors, create);
      expect(creations, 1);
      expect(scope.loadedSections, [same(section)]);
      expect(registry.section(ProductSectionKey.colors), same(section));
    });

    test('reuses one instance after navigation away and back', () {
      var colorsCreations = 0;
      var sizesCreations = 0;

      final colors = scope.ensure(ProductSectionKey.colors, () {
        colorsCreations++;
        return _Section(ProductSectionKey.colors);
      });

      // Moving to another tab does not dispose the shared details scope.
      scope.ensure(ProductSectionKey.sizes, () {
        sizesCreations++;
        return _Section(ProductSectionKey.sizes);
      });
      final colorsAgain = scope.ensure(ProductSectionKey.colors, () {
        colorsCreations++;
        return _Section(ProductSectionKey.colors);
      });

      expect(identical(colorsAgain, colors), isTrue);
      expect(colorsCreations, 1);
      expect(sizesCreations, 1);
      expect(scope.loadedSections, hasLength(2));
      expect(registry.sections, hasLength(2));
    });

    test(
      'rejects a factory returning a different key without registration',
      () {
        expect(
          () => scope.ensure(
            ProductSectionKey.colors,
            () => _Section(ProductSectionKey.sizes),
          ),
          throwsStateError,
        );
        expect(scope.loadedSections, isEmpty);
        expect(registry.sections, isEmpty);
      },
    );


    test('registry aggregates dirty state across all loaded sections', () {
      final header = scope.ensure(
        ProductSectionKey.header,
        () => _Section(ProductSectionKey.header, dirty: true),
      );
      final colors = scope.ensure(
        ProductSectionKey.colors,
        () => _Section(ProductSectionKey.colors, dirty: true),
      );

      expect(registry.dirtyKeys, {
        ProductSectionKey.header,
        ProductSectionKey.colors,
      });
      expect(registry.dirtyCount, 4);

      header.discard();
      expect(registry.dirtyKeys, {ProductSectionKey.colors});
      expect(registry.dirtyCount, 2);

      colors.discard();
      expect(registry.dirtyKeys, isEmpty);
      expect(registry.dirtyCount, 0);
    });


    test('a fresh scope starts clean and creates new section instances', () {
      final original = scope.ensure(
        ProductSectionKey.header,
        () => _Section(ProductSectionKey.header, dirty: true),
      );
      expect(registry.dirtyKeys, {ProductSectionKey.header});

      final refreshedRegistry = ProductDraftRegistry();
      final refreshedScope = ProductDetailsScope(
        productId: 42,
        readOnly: false,
        canManage: true,
        registry: refreshedRegistry,
      );
      final refreshed = refreshedScope.ensure(
        ProductSectionKey.header,
        () => _Section(ProductSectionKey.header),
      );

      expect(refreshed, isNot(same(original)));
      expect(refreshed.isDirty, isFalse);
      expect(refreshedRegistry.dirtyKeys, isEmpty);
    });

    test('same-key ensure is stable even when the second factory throws', () {
      final original = scope.ensure(
        ProductSectionKey.header,
        () => _Section(ProductSectionKey.header),
      );

      final result = scope.ensure(ProductSectionKey.header, () {
        fail('A cached section must not be reconstructed');
      });

      expect(result, same(original));
    });
  });

  test('block registry filters only the requested section', () {
    final registry = ProductBlockRegistry();
    const key = ErrorKeys.unknown;
    ProductBlockSpec block(
      String id,
      ProductDetailsSection section,
      int order,
    ) => ProductBlockSpec(
      id: id,
      tab: ProductDetailsTab.details,
      section: section,
      order: order,
      builder: (_, _) => const SizedBox.shrink(),
      titleKey: key,
      descriptionKey: key,
      anchorId: id,
      stage: ProductStage.identity,
    );

    registry
      ..register(block('barcodes', ProductDetailsSection.barcodes, 1))
      ..register(block('images', ProductDetailsSection.images, 2))
      ..register(block('descriptive', ProductDetailsSection.descriptive, 3));

    expect(
      registry
          .forLocation(
            const ProductDetailsLocation(
              tab: ProductDetailsTab.details,
              section: ProductDetailsSection.images,
            ),
          )
          .map((item) => item.id),
      ['images'],
    );
    expect(
      registry
          .forLocation(
            const ProductDetailsLocation(tab: ProductDetailsTab.details),
          )
          .map((item) => item.id),
      ['barcodes', 'images', 'descriptive'],
    );
  });
}
