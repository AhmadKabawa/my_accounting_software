import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_result.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/entities/product_color.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/repositories/product_color_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/use_cases/product_color_use_cases.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/cubit/product_colors_cubit.dart';

class _FakeProductColorRepository implements ProductColorRepository {
  _FakeProductColorRepository({
    this.colors = const [],
    this.references = const [],
    this.usedIds = const {},
  });

  final List<ProductColor> colors;
  final List<ProductColorReference> references;
  final Set<int> usedIds;

  @override
  Future<Either<Failure, List<ProductColor>>> getProductColors(
    int productId,
  ) async => Right(colors);

  @override
  Future<Either<Failure, List<ProductColorReference>>>
  getActiveReferenceColors() async => Right(references);

  @override
  Future<Either<Failure, Set<int>>> getColorIdsUsedByVariants(
    int productId,
  ) async => Right(usedIds);
}

ProductColor _savedColor() => const ProductColor(
  id: 4,
  name: 'Navy',
  sortOrder: 0,
  parts: [
    ProductColorPart(
      components: [
        ProductColorComponent(
          colorId: 12,
          colorName: 'Navy',
          percentage: 100,
          isPrimary: true,
          sortOrder: 0,
          isActive: true,
          hex: '#112233',
          code: 'NVY',
          persistedColorId: 12,
        ),
      ],
    ),
  ],
);

ProductDefinitionSaveResult _saveResult(Map<String, int> colorIdMap) =>
    ProductDefinitionSaveResult(
      productId: 7,
      updatedAt: DateTime.utc(2026, 12, 3),
      colorIdMap: colorIdMap,
      variantIdMap: const {},
      barcodeIdMap: const {},
      generatedBarcodeMap: const {},
      productImageIdMap: const {},
      colorImageIdMap: const {},
      appliedSections: const ['colors'],
      storageCleanupPaths: const [],
    );

void main() {
  late ProductPreviewHub hub;
  late ProductColorsCubit cubit;

  ProductColorsCubit createCubit(_FakeProductColorRepository repository) =>
      ProductColorsCubit(
        productId: 7,
        getProductColors: GetProductColorsUseCase(repository),
        getReferences: GetActiveReferenceColorsUseCase(repository),
        getUsedColors: GetColorIdsUsedByVariantsUseCase(repository),
        previewHub: hub,
      );

  setUp(() {
    hub = ProductPreviewHub();
  });

  tearDown(() async {
    if (!cubit.isClosed) await cubit.close();
    await hub.close();
  });

  test(
    'loads colors, references, and stored variant usage then publishes slices',
    () async {
      final repository = _FakeProductColorRepository(
        colors: [_savedColor()],
        references: const [
          ProductColorReference(
            id: 12,
            name: 'Navy',
            isActive: true,
            hex: '#112233',
          ),
        ],
        usedIds: const {4},
      );
      cubit = createCubit(repository);
      final slices = <ProductPreviewSlice>[];
      final subscription = hub.stream.listen(slices.add);

      await cubit.load();
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.colors, hasLength(1));
      expect(cubit.state.references.single.id, 12);
      expect(cubit.isUsed(_savedColor()), isTrue);
      final colorPreview = slices
          .whereType<ColorsPreviewSlice>()
          .single
          .values
          .single;
      final parts = colorPreview['parts']! as List<Map<String, Object?>>;
      final components =
          parts.single['components']! as List<Map<String, Object?>>;
      expect(colorPreview['key'], 'id:4');
      expect(components.single['code'], 'NVY');
      expect(slices.whereType<StepStatusSlice>().last.step, 3);
      await subscription.cancel();
    },
  );

  test(
    'builds full color payload with stable temp ID and grouped part label',
    () async {
      cubit = createCubit(_FakeProductColorRepository());
      await cubit.load();
      const color = ProductColor(
        tempId: 'tmp-stable-1',
        name: 'Two tone',
        sortOrder: 0,
        parts: [
          ProductColorPart(
            partName: 'Body',
            components: [
              ProductColorComponent(
                colorId: 12,
                colorName: 'Navy',
                percentage: 60,
                isPrimary: true,
                sortOrder: 0,
                isActive: true,
              ),
              ProductColorComponent(
                colorId: 13,
                colorName: 'White',
                percentage: 40,
                isPrimary: false,
                sortOrder: 1,
                isActive: true,
              ),
            ],
          ),
        ],
      );
      cubit.add(color);

      final payload = cubit.buildPayload();
      final colors = payload['colors']! as List<Map<String, Object?>>;
      final components =
          colors.single['components']! as List<Map<String, Object?>>;

      expect(colors.single['temp_id'], 'tmp-stable-1');
      expect(components, hasLength(2));
      expect(components.map((row) => row['part_name']), everyElement('Body'));
      expect(components.map((row) => row['percentage']), [60, 40]);
    },
  );

  test(
    'maps submitted temp IDs but keeps edits made while save was in flight dirty',
    () async {
      cubit = createCubit(_FakeProductColorRepository());
      await cubit.load();
      const submitted = ProductColor(
        tempId: 'tmp-map',
        name: 'Navy',
        sortOrder: 0,
        parts: [
          ProductColorPart(
            components: [
              ProductColorComponent(
                colorId: 12,
                colorName: 'Navy',
                percentage: 100,
                isPrimary: true,
                sortOrder: 0,
                isActive: true,
              ),
            ],
          ),
        ],
      );
      cubit.add(submitted);
      final payload = cubit.buildPayload();
      cubit.update(
        const ProductColor(
          tempId: 'tmp-map',
          name: 'Midnight navy',
          sortOrder: 0,
          parts: [
            ProductColorPart(
              components: [
                ProductColorComponent(
                  colorId: 12,
                  colorName: 'Navy',
                  percentage: 100,
                  isPrimary: true,
                  sortOrder: 0,
                  isActive: true,
                ),
              ],
            ),
          ],
        ),
      );
      cubit.add(
        const ProductColor(
          tempId: 'tmp-added-after-submit',
          name: 'White',
          sortOrder: 1,
          parts: [],
        ),
      );

      cubit.onSaved(
        _saveResult(const {'tmp-map': 88}),
        submittedPayload: payload,
      );

      expect(cubit.state.colors.first.id, 88);
      expect(cubit.state.colors.first.name, 'Midnight navy');
      expect(cubit.state.colors.last.id, isNull);
      expect(cubit.state.colors.last.tempId, 'tmp-added-after-submit');
      expect(cubit.isDirty, isTrue);
    },
  );

  test(
    'prevents removal when stored variants or the latest preview reference a color',
    () async {
      cubit = createCubit(_FakeProductColorRepository());
      await cubit.load();
      hub.publish(
        VariantsPreviewSlice([
          {'product_color_id': 4},
          {'product_color_temp_id': 'tmp-linked'},
        ]),
      );
      await Future<void>.delayed(Duration.zero);

      expect(cubit.isUsed(_savedColor()), isTrue);
      expect(
        cubit.remove(
          const ProductColor(
            tempId: 'tmp-linked',
            name: 'Linked',
            sortOrder: 1,
            parts: [],
          ),
        ),
        isFalse,
      );
    },
  );

  test(
    'validates duplicate product-color names before the atomic save',
    () async {
      cubit = createCubit(_FakeProductColorRepository());
      await cubit.load();
      const first = ProductColor(
        tempId: 'tmp-one',
        name: 'Navy',
        sortOrder: 0,
        parts: [
          ProductColorPart(
            components: [
              ProductColorComponent(
                colorId: 12,
                colorName: 'Navy',
                percentage: 100,
                isPrimary: true,
                sortOrder: 0,
                isActive: true,
              ),
            ],
          ),
        ],
      );
      const second = ProductColor(
        tempId: 'tmp-two',
        name: 'Navy',
        sortOrder: 1,
        parts: [
          ProductColorPart(
            components: [
              ProductColorComponent(
                colorId: 13,
                colorName: 'Navy',
                percentage: 100,
                isPrimary: true,
                sortOrder: 0,
                isActive: true,
              ),
            ],
          ),
        ],
      );
      cubit.add(first);
      cubit.add(second);

      expect(
        cubit.validate().map((issue) => issue.messageKey.key),
        contains('cat02.colors.nameDuplicate'),
      );
    },
  );

  test('discard restores the loaded baseline and clears dirty state', () async {
    cubit = createCubit(_FakeProductColorRepository(colors: [_savedColor()]));
    await cubit.load();
    cubit.add(
      const ProductColor(
        tempId: 'tmp-new',
        name: 'White',
        sortOrder: 1,
        parts: [],
      ),
    );

    cubit.discard();

    expect(cubit.state.colors, [_savedColor()]);
    expect(cubit.isDirty, isFalse);
  });

  test('payload preserves the same black reference across two parts', () async {
    cubit = createCubit(_FakeProductColorRepository());
    await cubit.load();
    cubit.add(
      const ProductColor(
        tempId: 'tmp-all-black',
        name: 'All black',
        sortOrder: 0,
        parts: [
          ProductColorPart(
            partName: 'Top',
            components: [
              ProductColorComponent(
                colorId: 1,
                colorName: 'Black',
                percentage: 100,
                isPrimary: true,
                sortOrder: 0,
                isActive: true,
              ),
            ],
          ),
          ProductColorPart(
            partName: 'Trousers',
            components: [
              ProductColorComponent(
                colorId: 1,
                colorName: 'Black',
                percentage: 100,
                isPrimary: false,
                sortOrder: 1,
                isActive: true,
              ),
            ],
          ),
        ],
      ),
    );

    final rows =
        (cubit.buildPayload()['colors']! as List<Map<String, Object?>>)
                .single['components']!
            as List<Map<String, Object?>>;
    expect(rows.map((row) => row['part_name']), ['Top', 'Trousers']);
    expect(rows.map((row) => row['color_id']), [1, 1]);
    expect(rows.map((row) => row['percentage']), [100, 100]);
  });

  test('payload maps black trousers and red top to their own parts', () async {
    cubit = createCubit(_FakeProductColorRepository());
    await cubit.load();
    cubit.add(
      const ProductColor(
        tempId: 'tmp-black-red',
        name: 'Black trousers red top',
        sortOrder: 0,
        parts: [
          ProductColorPart(
            partName: 'Top',
            components: [
              ProductColorComponent(
                colorId: 2,
                colorName: 'Red',
                percentage: 100,
                isPrimary: true,
                sortOrder: 0,
                isActive: true,
              ),
            ],
          ),
          ProductColorPart(
            partName: 'Trousers',
            components: [
              ProductColorComponent(
                colorId: 1,
                colorName: 'Black',
                percentage: 100,
                isPrimary: false,
                sortOrder: 1,
                isActive: true,
              ),
            ],
          ),
        ],
      ),
    );

    final rows =
        (cubit.buildPayload()['colors']! as List<Map<String, Object?>>)
                .single['components']!
            as List<Map<String, Object?>>;
    expect(rows.map((row) => '${row['part_name']}:${row['color_id']}'), [
      'Top:2',
      'Trousers:1',
    ]);
  });

  test('payload supports a two-color top and one-color trousers', () async {
    cubit = createCubit(_FakeProductColorRepository());
    await cubit.load();
    cubit.add(
      const ProductColor(
        tempId: 'tmp-two-one',
        name: 'Two tone top',
        sortOrder: 0,
        parts: [
          ProductColorPart(
            partName: 'Top',
            components: [
              ProductColorComponent(
                colorId: 2,
                colorName: 'Red',
                percentage: 60,
                isPrimary: true,
                sortOrder: 0,
                isActive: true,
              ),
              ProductColorComponent(
                colorId: 1,
                colorName: 'Black',
                percentage: 40,
                isPrimary: false,
                sortOrder: 1,
                isActive: true,
              ),
            ],
          ),
          ProductColorPart(
            partName: 'Trousers',
            components: [
              ProductColorComponent(
                colorId: 1,
                colorName: 'Black',
                percentage: 100,
                isPrimary: false,
                sortOrder: 2,
                isActive: true,
              ),
            ],
          ),
        ],
      ),
    );

    final rows =
        (cubit.buildPayload()['colors']! as List<Map<String, Object?>>)
                .single['components']!
            as List<Map<String, Object?>>;
    expect(rows.map((row) => row['part_name']), ['Top', 'Top', 'Trousers']);
    expect(rows.map((row) => row['color_id']), [2, 1, 1]);
    expect(rows.map((row) => row['percentage']), [60, 40, 100]);
  });

  test(
    'renames saved product color without changing its identity or composition',
    () async {
      cubit = createCubit(_FakeProductColorRepository(colors: [_savedColor()]));
      await cubit.load();

      final result = cubit.renameColor('id:4', '  Midnight Navy  ');

      expect(result, isNull);
      expect(cubit.state.colors.single.id, 4);
      expect(cubit.state.colors.single.name, 'Midnight Navy');
      expect(cubit.state.colors.single.parts, _savedColor().parts);
      expect(cubit.isDirty, isTrue);
      final payload =
          cubit.buildPayload()['colors']! as List<Map<String, Object?>>;
      expect(payload.single['id'], 4);
      expect(payload.single['name'], 'Midnight Navy');
    },
  );

  test(
    'renames a draft product color and rejects empty or duplicate names',
    () async {
      cubit = createCubit(_FakeProductColorRepository());
      await cubit.load();
      cubit.add(
        const ProductColor(
          tempId: 'draft-blue',
          name: 'Blue',
          sortOrder: 0,
          parts: [],
        ),
      );
      cubit.add(
        const ProductColor(
          tempId: 'draft-red',
          name: 'Red',
          sortOrder: 1,
          parts: [],
        ),
      );

      expect(cubit.renameColor('temp:draft-blue', '   '), isNotNull);
      expect(cubit.renameColor('temp:draft-blue', ' red '), isNotNull);
      expect(cubit.renameColor('temp:draft-blue', ' rEd '), isNotNull);
      expect(cubit.renameColor('temp:draft-blue', 'Azure'), isNull);
      expect(cubit.state.colors.first.name, 'Azure');
      expect(cubit.state.colors.first.tempId, 'draft-blue');
    },
  );
}
