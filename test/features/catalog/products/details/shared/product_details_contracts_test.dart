import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_result.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/features/catalog/products/di/products_di.dart';

class _FakeSection extends ChangeNotifier implements ProductSection {
  _FakeSection(
    this.sectionKey, {
    bool dirty = true,
    this.additionalPayload = const {},
  }) : _dirty = dirty;

  @override
  final ProductSectionKey sectionKey;

  bool _dirty;
  bool get dirty => _dirty;
  set dirty(bool value) {
    if (_dirty == value) return;
    _dirty = value;
    notifyListeners();
  }

  final Map<String, Object?> additionalPayload;
  int savedCount = 0;
  ProductDefinitionSaveResult? savedResult;

  @override
  bool get isDirty => dirty;

  @override
  int get dirtyChanges => dirty ? 1 : 0;

  @override
  List<SectionIssue> validate() => const [];

  @override
  Map<String, Object?> buildPayload() => {
    sectionKey.payloadKey: {'sample': true},
    ...additionalPayload,
  };

  Map<String, Object?>? lastSubmittedPayload;

  @override
  void onSaved(
    ProductDefinitionSaveResult result, {
    required Map<String, Object?> submittedPayload,
  }) {
    savedCount++;
    savedResult = result;
    lastSubmittedPayload = submittedPayload;
    dirty = false;
  }

  @override
  void discard() {
    dirty = false;
  }
}

void main() {
  group('ProductDraftRegistry', () {
    test('registers sections and collects dirty sections only', () {
      final registry = ProductDraftRegistry();
      final dirty = _FakeSection(ProductSectionKey.header);
      final clean = _FakeSection(ProductSectionKey.colors, dirty: false);

      registry.register(dirty);
      registry.register(clean);

      expect(registry.dirtyKeys, {ProductSectionKey.header});
      expect(registry.dirtyCount, 1);
      expect(registry.collect(), {
        'header': {'sample': true},
      });
    });

    test(
      'notifies coordinator when a registered Listenable section changes',
      () {
        final registry = ProductDraftRegistry();
        var notifications = 0;
        registry.onChanged = () => notifications++;
        final section = _FakeSection(ProductSectionKey.header);
        registry.register(section);

        section.dirty = false;

        expect(notifications, 1);
        expect(registry.dirtyCount, 0);
        registry.dispose();
      },
    );

    test('flattens additional B-57 keys owned by one section', () {
      final registry = ProductDraftRegistry();
      registry.register(
        _FakeSection(
          ProductSectionKey.attributes,
          additionalPayload: const {'option_values': []},
        ),
      );

      expect(registry.collect().keys, {'attributes', 'option_values'});
    });

    test('rejects duplicate B-57 keys across dirty sections', () {
      final registry = ProductDraftRegistry();
      registry.register(
        _FakeSection(
          ProductSectionKey.header,
          additionalPayload: const {'colors': []},
        ),
      );
      registry.register(_FakeSection(ProductSectionKey.colors));

      expect(registry.collect, throwsStateError);
    });

    test('rejects a second owner for the same section key', () {
      final registry = ProductDraftRegistry();
      registry.register(_FakeSection(ProductSectionKey.header));

      expect(
        () => registry.register(_FakeSection(ProductSectionKey.header)),
        throwsStateError,
      );
    });

    test('applies successful result only to sections listed as applied', () {
      final registry = ProductDraftRegistry();
      final header = _FakeSection(
        ProductSectionKey.header,
        additionalPayload: const {'option_values': []},
      );
      final colors = _FakeSection(ProductSectionKey.colors);
      registry.register(header);
      registry.register(colors);

      final snapshot = registry.snapshot();
      registry.applySaved(
        ProductDefinitionSaveResult(
          productId: 7,
          updatedAt: DateTime.utc(2026, 12, 2),
          colorIdMap: const {'local-color': 11},
          variantIdMap: const {},
          barcodeIdMap: const {},
          generatedBarcodeMap: const {},
          productImageIdMap: const {},
          colorImageIdMap: const {},
          appliedSections: const ['option_values'],
          storageCleanupPaths: const [],
        ),
        snapshot,
      );

      expect(header.savedCount, 1);
      expect(header.savedResult?.colorIdMap, {'local-color': 11});
      expect(header.lastSubmittedPayload, {
        'header': {'sample': true},
        'option_values': [],
      });
      expect(colors.savedCount, 0);
      expect(registry.dirtyKeys, {ProductSectionKey.colors});
    });

    test('keeps a submitted section dirty when applied omits its key', () {
      final registry = ProductDraftRegistry();
      final header = _FakeSection(ProductSectionKey.header);
      registry.register(header);
      final snapshot = registry.snapshot();

      registry.applySaved(
        ProductDefinitionSaveResult(
          productId: 7,
          updatedAt: DateTime.utc(2026, 12, 2),
          colorIdMap: const {},
          variantIdMap: const {},
          barcodeIdMap: const {},
          generatedBarcodeMap: const {},
          productImageIdMap: const {},
          colorImageIdMap: const {},
          appliedSections: const [],
          storageCleanupPaths: const [],
        ),
        snapshot,
      );

      expect(header.savedCount, 0);
      expect(registry.dirtyKeys, {ProductSectionKey.header});
    });

    test('discard is explicit and clears all loaded sections', () {
      final registry = ProductDraftRegistry();
      final section = _FakeSection(ProductSectionKey.header);
      registry.register(section);

      registry.discard();

      expect(registry.dirtyKeys, isEmpty);
    });
  });

  test('scope constructs each section once and registers it lazily', () {
    final registry = ProductDraftRegistry();
    final scope = ProductDetailsScope(
      productId: 7,
      readOnly: false,
      canManage: true,
      registry: registry,
    );
    var creations = 0;

    final first = scope.ensure(ProductSectionKey.header, () {
      creations++;
      return _FakeSection(ProductSectionKey.header);
    });
    final second = scope.ensure(ProductSectionKey.header, () {
      creations++;
      return _FakeSection(ProductSectionKey.header);
    });

    expect(identical(first, second), isTrue);
    expect(creations, 1);
    expect(registry.section(ProductSectionKey.header), same(first));
  });

  test('scope owns and disposes the shared Sales Units view controller', () {
    final registry = ProductDraftRegistry();
    final controller = SalesUnitsViewController();
    final scope = ProductDetailsScope(
      productId: 7,
      readOnly: false,
      canManage: true,
      registry: registry,
      salesUnitsViewController: controller,
    );

    expect(scope.salesUnitsViewController, same(controller));
    scope.dispose();
    expect(() => controller.addListener(() {}), throwsFlutterError);
    expect(
      () => controller.syncFromTab(SalesUnitsTab.price, canViewCosts: false),
      returnsNormally,
    );
    registry.dispose();
  });

  group('preview slice contracts', () {
    test(
      'VariantsPreviewSlice freezes each variant row and its collection',
      () {
        final source = <String, Object?>{
          'product_color_id': 12,
          'product_color_temp_id': null,
          'size_id': 4,
          'variant_name': 'Navy / M',
          'sku': 'TS01-NV-M',
          'is_sku_manual': true,
        };
        final slice = VariantsPreviewSlice([source]);
        source['sku'] = 'MUTATED';

        expect(slice.values.single['sku'], 'TS01-NV-M');
        expect(
          () => slice.values.single['sku'] = 'CHANGED',
          throwsUnsupportedError,
        );
        expect(() => slice.values.add({}), throwsUnsupportedError);
      },
    );

    test('StepStatusSlice source is optional and retained when supplied', () {
      const legacy = StepStatusSlice(3, true, 0);
      const attributed = StepStatusSlice(7, false, 2, source: 'p10');

      expect(legacy.source, isNull);
      expect(attributed.source, 'p10');
      expect(attributed.step, 7);
      expect(attributed.isComplete, isFalse);
      expect(attributed.missingCount, 2);
    });
  });

  test(
    'preview hub and detail event bus publish typed slices/events',
    () async {
      final preview = ProductPreviewHub();
      final events = ProductDetailsEvents();
      final previewFuture = preview.stream.first;
      final eventFuture = events.stream.first;

      preview.publish(IdentityPreviewSlice({'name': 'Sample'}));
      events.publish(const VariantsChanged());

      expect(await previewFuture, isA<IdentityPreviewSlice>());
      expect(await eventFuture, isA<VariantsChanged>());
      await preview.close();
      await events.close();
    },
  );

  test('closed preview and event buses ignore later publishes', () async {
    final preview = ProductPreviewHub();
    final events = ProductDetailsEvents();
    final previewReceived = <ProductPreviewSlice>[];
    final eventsReceived = <ProductDetailsEvent>[];
    final previewSubscription = preview.stream.listen(previewReceived.add);
    final eventsSubscription = events.stream.listen(eventsReceived.add);

    await preview.close();
    await events.close();

    expect(
      () => preview.publish(IdentityPreviewSlice({'name': 'ignored'})),
      returnsNormally,
    );
    expect(() => events.publish(const ImagesChanged()), returnsNormally);
    await Future<void>.delayed(Duration.zero);
    expect(previewReceived, isEmpty);
    expect(eventsReceived, isEmpty);

    await previewSubscription.cancel();
    await eventsSubscription.cancel();
  });

  group('ProductDetailsLocation', () {
    test('valid section forces details tab', () {
      final location = ProductDetailsLocation.fromUri(
        Uri.parse('/catalog/products/7?tab=colors&section=images'),
      );

      expect(location.tab, ProductDetailsTab.details);
      expect(location.section, ProductDetailsSection.images);
    });

    test('invalid tab falls back to basic and invalid section is ignored', () {
      final location = ProductDetailsLocation.fromUri(
        Uri.parse('/catalog/products/7?tab=unknown&section=unknown'),
      );

      expect(location.tab, ProductDetailsTab.basic);
      expect(location.section, isNull);
    });

    test('classification tab parses directly from URI', () {
      final location = ProductDetailsLocation.fromUri(
        Uri.parse('/catalog/products/7?tab=classification'),
      );

      expect(location.tab, ProductDetailsTab.classification);
      expect(location.section, isNull);
      expect(location.anchor, isNull);
    });

    test('location query round-trips', () {
      const expected = ProductDetailsLocation(
        tab: ProductDetailsTab.details,
        section: ProductDetailsSection.descriptive,
        anchor: 'block-01-3',
      );

      final actual = ProductDetailsLocation.fromUri(
        Uri(queryParameters: expected.toQuery()),
      );

      expect(actual, expected);
    });
  });

  test('products DI registers every P1 block exactly once', () async {
    await sl.reset();
    addTearDown(() async => sl.reset());
    initProductsDI();
    final ids = sl<ProductBlockRegistry>().all
        .map((block) => block.id)
        .toList();
    expect(ids, hasLength(16));
    expect(ids.toSet(), {
      '01.1',
      '01.2',
      '01.6',
      '01.3',
      '01.4',
      '01.9',
      '01.8',
      '01.5',
      '01.7',
      '02.1',
      '02.3',
      '03.1',
      '03.2',
      '04.1',
      '04.9',
      '05.1',
    });
    final blocks = sl<ProductBlockRegistry>().all.toList();
    expect(
      blocks
          .where((block) => block.stageGroup == ProductStageGroup.identity)
          .map((block) => block.id)
          .toSet(),
      {'01.1', '01.6', '01.7'},
    );
    expect(
      blocks
          .where(
            (block) => block.stageGroup == ProductStageGroup.classification,
          )
          .map((block) => block.id)
          .toSet(),
      {'01.2'},
    );
    expect(
      blocks
          .where((block) => block.stageGroup == ProductStageGroup.description)
          .map((block) => block.id)
          .toSet(),
      {'01.3', '01.8'},
    );
    expect(
      blocks
          .where((block) => block.stageGroup == ProductStageGroup.attributes)
          .map((block) => block.id)
          .toSet(),
      {'01.4', '01.5', '01.9'},
    );
    expect(ProductStage.values, hasLength(5));
  });

  group('ProductBlockRegistry', () {
    test(
      'matches only the requested subtab while preserving the legacy default',
      () {
        final registry = ProductBlockRegistry();
        final key = ErrorKeys.unknown;
        ProductBlockSpec block(String id, {String? subTab}) => ProductBlockSpec(
          id: id,
          tab: ProductDetailsTab.variants,
          section: null,
          subTab: subTab,
          order: 10,
          builder: (_, _) => const SizedBox.shrink(),
          titleKey: key,
          descriptionKey: key,
          anchorId: id,
          stage: ProductStage.salesUnits,
        );

        registry.register(block('variants'));
        registry.register(block('summary', subTab: 'summary'));
        registry.register(block('quantity', subTab: 'quantity'));

        expect(
          registry
              .forLocation(
                const ProductDetailsLocation(tab: ProductDetailsTab.variants),
              )
              .map((item) => item.id),
          ['variants'],
        );
        expect(
          registry
              .forLocation(
                const ProductDetailsLocation(
                  tab: ProductDetailsTab.variants,
                  subTab: 'summary',
                ),
              )
              .map((item) => item.id),
          ['summary'],
        );
        expect(
          registry
              .forLocation(
                const ProductDetailsLocation(
                  tab: ProductDetailsTab.variants,
                  subTab: 'quantity',
                ),
              )
              .map((item) => item.id),
          ['quantity'],
        );
      },
    );

    test('orders blocks by their explicit order and rejects duplicate ids', () {
      final registry = ProductBlockRegistry();
      final key = ErrorKeys.unknown;
      final later = ProductBlockSpec(
        id: 'later',
        tab: ProductDetailsTab.basic,
        section: null,
        order: 20,
        builder: (_, _) => const SizedBox.shrink(),
        titleKey: key,
        descriptionKey: key,
        anchorId: 'later',
        stage: ProductStage.identity,
      );
      final earlier = ProductBlockSpec(
        id: 'earlier',
        tab: ProductDetailsTab.basic,
        section: null,
        order: 10,
        builder: (_, _) => const SizedBox.shrink(),
        titleKey: key,
        descriptionKey: key,
        anchorId: 'earlier',
        stage: ProductStage.identity,
      );
      registry.register(later);
      registry.register(earlier);

      expect(
        registry.forLocation(const ProductDetailsLocation()).map((e) => e.id),
        ['earlier', 'later'],
      );
      expect(() => registry.register(earlier), throwsStateError);
    });
  });
}
