import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_result.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_snapshot_store.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/domain/size_suggestion_resolver.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/domain/sizes_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/domain/sizes_section_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/presentation/cubit/sizes_section_cubit.dart';

void main() {
  test(
    'uses the latest identity preview when the sizes tab opens later',
    () async {
      final hub = ProductPreviewHub();
      final snapshots = ProductPreviewSnapshotStore(hub);
      hub.publish(
        IdentityPreviewSlice({
          'product_type_id': 2,
          'gender_ids': [5],
        }),
      );
      await pumpEventQueue();
      final published = <ProductPreviewSlice>[];
      final subscription = hub.stream.listen(published.add);
      final cubit = SizesSectionCubit(
        productId: 7,
        repository: _SizesRepository([
          _data(
            groups: [_group(1), _group(2), _group(3)],
            sizes: [_size(11, 1), _size(22, 2), _size(33, 3)],
            selectedGroups: const {1},
            selectedSizes: const {11},
            suggestionLinks: const [
              SizeGroupSuggestionLink(
                sizeGroupId: 1,
                genderId: null,
                sortOrder: 1,
              ),
              SizeGroupSuggestionLink(
                sizeGroupId: 2,
                genderId: 5,
                sortOrder: 2,
              ),
              SizeGroupSuggestionLink(
                sizeGroupId: 3,
                genderId: 6,
                sortOrder: 3,
              ),
            ],
          ),
        ]),
        scope: ProductDetailsScope(
          productId: 7,
          readOnly: false,
          canManage: true,
          registry: ProductDraftRegistry(),
          previewHub: hub,
        ),
        previewSnapshots: snapshots,
      );

      final identityApplied = cubit.stream.firstWhere(
        (state) =>
            state.status == SizesLoadStatus.ready &&
            state.currentProductTypeId == 2,
      );
      await cubit.load();
      await identityApplied;
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.currentProductTypeId, 2);
      expect(cubit.state.currentGenderIds, {5});
      expect(cubit.state.suggestedGroupIds, [2]);
      expect(cubit.state.showSuggestionComparison, isFalse);
      expect(cubit.state.selectedGroupIds, {1});
      expect(cubit.state.selectedSizeIds, {11});
      final sizePreview = published
          .whereType<SizesPreviewSlice>()
          .single
          .values
          .single;
      expect(sizePreview, containsPair('group_name', 'Group 1'));
      expect(sizePreview['code'], isNotEmpty);
      expect(sizePreview['sort_order'], 11);
      expect(
        published.whereType<StepStatusSlice>().any(
          (slice) => slice.step == 4 && slice.isComplete,
        ),
        isTrue,
      );

      await cubit.close();
      await subscription.cancel();
      await snapshots.close();
      await hub.close();
    },
  );

  test(
    'shows changed suggestions without changing selections until confirmed',
    () async {
      final hub = ProductPreviewHub();
      final snapshots = ProductPreviewSnapshotStore(hub);
      final cubit = SizesSectionCubit(
        productId: 7,
        repository: _SizesRepository([
          _data(
            groups: [_group(1), _group(2)],
            sizes: [_size(11, 1), _size(22, 2)],
            selectedGroups: const {1},
            selectedSizes: const {11},
            suggestionLinks: const [
              SizeGroupSuggestionLink(
                sizeGroupId: 1,
                genderId: null,
                sortOrder: 1,
              ),
              SizeGroupSuggestionLink(
                sizeGroupId: 2,
                genderId: 5,
                sortOrder: 2,
              ),
            ],
          ),
        ]),
        scope: ProductDetailsScope(
          productId: 7,
          readOnly: false,
          canManage: true,
          registry: ProductDraftRegistry(),
          previewHub: hub,
        ),
        previewSnapshots: snapshots,
      );
      await cubit.load();

      final comparisonVisible = cubit.stream.firstWhere(
        (state) => state.showSuggestionComparison,
      );
      hub.publish(
        IdentityPreviewSlice({
          'product_type_id': 2,
          'gender_ids': [5],
        }),
      );
      await comparisonVisible;

      expect(cubit.state.showSuggestionComparison, isTrue);
      expect(cubit.state.proposedGroupIds, {2});
      expect(cubit.state.proposedSizeIds, {22});
      expect(cubit.state.selectedGroupIds, {1});
      expect(cubit.state.selectedSizeIds, {11});

      cubit.toggleProposedGroup(2, true);
      cubit.toggleProposedSize(22, true);
      expect(cubit.state.selectedGroupIds, {1});
      expect(cubit.state.selectedSizeIds, {11});

      cubit.applyProposedAdditions();

      expect(cubit.state.selectedGroupIds, {1, 2});
      expect(cubit.state.selectedSizeIds, {11, 22});
      expect(cubit.state.showSuggestionComparison, isFalse);
      expect(cubit.isDirty, isTrue);

      await cubit.close();
      await snapshots.close();
      await hub.close();
    },
  );

  test('variant preview protects selected sizes from removal', () async {
    final hub = ProductPreviewHub();
    final snapshots = ProductPreviewSnapshotStore(hub);
    hub.publish(
      VariantsPreviewSlice([
        {'size_id': 11},
      ]),
    );
    final cubit = SizesSectionCubit(
      productId: 7,
      repository: _SizesRepository([
        _data(
          groups: [_group(1)],
          sizes: [_size(11, 1), _size(12, 1)],
          selectedGroups: const {1},
          selectedSizes: const {11, 12},
        ),
      ]),
      scope: ProductDetailsScope(
        productId: 7,
        readOnly: false,
        canManage: true,
        registry: ProductDraftRegistry(),
        previewHub: hub,
      ),
      previewSnapshots: snapshots,
    );
    await cubit.load();
    final variantsUpdated = cubit.stream.firstWhere(
      (state) => state.variantSizeIds.contains(12),
    );
    hub.publish(
      VariantsPreviewSlice([
        {'size_id': 11},
        {'size_id': 12},
      ]),
    );
    await variantsUpdated;

    cubit.toggleSize(11, false);
    cubit.toggleGroup(1, false);

    expect(cubit.state.selectedGroupIds, {1});
    expect(cubit.state.selectedSizeIds, {11, 12});
    expect(cubit.state.variantSizeIds, {11, 12});

    await cubit.close();
    await snapshots.close();
    await hub.close();
  });

  test('builds the complete size_groups and sizes payload', () async {
    final hub = ProductPreviewHub();
    final snapshots = ProductPreviewSnapshotStore(hub);
    final cubit = SizesSectionCubit(
      productId: 7,
      repository: _SizesRepository([
        _data(
          groups: [_group(1), _group(2)],
          sizes: [_size(11, 1), _size(22, 2)],
          selectedGroups: const {1, 2},
          selectedSizes: const {11, 22},
        ),
      ]),
      scope: ProductDetailsScope(
        productId: 7,
        readOnly: false,
        canManage: true,
        registry: ProductDraftRegistry(),
      ),
      previewSnapshots: snapshots,
    );
    await cubit.load();

    final payload = cubit.buildPayload();

    expect(payload.keys, containsAll(['size_groups', 'sizes']));
    expect(payload['size_groups'], [
      {'size_group_id': 1, 'is_default': true, 'sort_order': 0},
      {'size_group_id': 2, 'is_default': false, 'sort_order': 1},
    ]);
    expect(payload['sizes'], [
      {'size_id': 11, 'is_additional': false, 'sort_order': 0},
      {'size_id': 22, 'is_additional': false, 'sort_order': 1},
    ]);

    await cubit.close();
    await snapshots.close();
    await hub.close();
  });

  test('dirty, discard, and onSaved update only the saved baseline', () async {
    final hub = ProductPreviewHub();
    final snapshots = ProductPreviewSnapshotStore(hub);
    final cubit = SizesSectionCubit(
      productId: 7,
      repository: _SizesRepository([
        _data(
          groups: [_group(1), _group(2)],
          sizes: [_size(11, 1), _size(22, 2)],
          selectedGroups: const {1},
          selectedSizes: const {11},
        ),
      ]),
      scope: ProductDetailsScope(
        productId: 7,
        readOnly: false,
        canManage: true,
        registry: ProductDraftRegistry(),
      ),
      previewSnapshots: snapshots,
    );
    await cubit.load();

    cubit.toggleGroup(2, true);
    cubit.toggleSize(22, true);
    expect(cubit.isDirty, isTrue);
    expect(cubit.dirtyChanges, 2);

    cubit.discard();
    expect(cubit.isDirty, isFalse);
    expect(cubit.state.selectedGroupIds, {1});
    expect(cubit.state.selectedSizeIds, {11});

    cubit.toggleSize(22, true);
    final submitted = cubit.buildPayload();
    cubit.onSaved(_saveResult(), submittedPayload: submitted);
    expect(cubit.isDirty, isFalse);

    await cubit.close();
    await snapshots.close();
    await hub.close();
  });

  test('edits made during B-57 remain dirty after onSaved', () async {
    final hub = ProductPreviewHub();
    final snapshots = ProductPreviewSnapshotStore(hub);
    final cubit = SizesSectionCubit(
      productId: 7,
      repository: _SizesRepository([
        _data(
          groups: [_group(1)],
          sizes: [_size(11, 1), _size(12, 1), _size(13, 1)],
          selectedGroups: const {1},
          selectedSizes: const {11},
        ),
      ]),
      scope: ProductDetailsScope(
        productId: 7,
        readOnly: false,
        canManage: true,
        registry: ProductDraftRegistry(),
      ),
      previewSnapshots: snapshots,
    );
    await cubit.load();

    cubit.toggleSize(12, true);
    final submitted = cubit.buildPayload();
    cubit.toggleSize(13, true);
    cubit.onSaved(_saveResult(), submittedPayload: submitted);

    expect(cubit.state.selectedSizeIds, {11, 12, 13});
    expect(cubit.isDirty, isTrue);

    await cubit.close();
    await snapshots.close();
    await hub.close();
  });

  test(
    'refreshes catalog options without resetting the dirty product draft',
    () async {
      final hub = ProductPreviewHub();
      final snapshots = ProductPreviewSnapshotStore(hub);
      final repository = _SizesRepository([
        _data(
          groups: [_group(1), _group(2)],
          sizes: [_size(11, 1), _size(12, 1)],
          selectedGroups: const {1},
          selectedSizes: const {11},
        ),
        _data(
          groups: [_group(1), _group(2), _group(3)],
          sizes: [_size(11, 1), _size(12, 1), _size(30, 3)],
          selectedGroups: const {1},
          selectedSizes: const {11},
        ),
      ]);
      final cubit = SizesSectionCubit(
        productId: 7,
        repository: repository,
        scope: ProductDetailsScope(
          productId: 7,
          readOnly: false,
          canManage: true,
          registry: ProductDraftRegistry(),
        ),
        previewSnapshots: snapshots,
      );

      await cubit.load();
      cubit.toggleSize(12, true);
      expect(cubit.isDirty, isTrue);

      await cubit.refreshCatalogOptions(createdSizeId: 30);

      expect(cubit.state.groups.map((group) => group.id), contains(3));
      expect(cubit.state.sizes.map((size) => size.id), contains(30));
      expect(cubit.state.selectedGroupIds, {1, 3});
      expect(cubit.state.selectedSizeIds, {11, 12, 30});
      expect(cubit.isDirty, isTrue);
      await cubit.close();
      await snapshots.close();
      await hub.close();
    },
  );
}

class _SizesRepository implements SizesRepository {
  _SizesRepository(this._data);
  final List<SizesSectionData> _data;
  int _index = 0;

  @override
  Future<Either<Failure, SizesSectionData>> load(int productId) async =>
      Right(_data[_index++]);

  @override
  Future<Either<Failure, List<SizeGroupSuggestionLink>>> getSuggestionLinks(
    int productTypeId,
  ) async => Right(_data.last.suggestionLinks);
}

SizesSectionData _data({
  required List<ProductSizeGroup> groups,
  required List<ProductSizeOption> sizes,
  required Set<int> selectedGroups,
  required Set<int> selectedSizes,
  List<SizeGroupSuggestionLink> suggestionLinks = const [],
}) => SizesSectionData(
  groups: groups,
  sizes: sizes,
  selectedGroupIds: selectedGroups,
  selectedSizeIds: selectedSizes,
  variantSizeIds: const {},
  productTypeId: 1,
  genderIds: const {},
  suggestionLinks: suggestionLinks,
);

ProductDefinitionSaveResult _saveResult() => ProductDefinitionSaveResult(
  productId: 7,
  updatedAt: DateTime.utc(2026, 12, 4),
  colorIdMap: const {},
  variantIdMap: const {},
  barcodeIdMap: const {},
  generatedBarcodeMap: const {},
  productImageIdMap: const {},
  colorImageIdMap: const {},
  appliedSections: const ['size_groups', 'sizes'],
  storageCleanupPaths: const [],
);

ProductSizeGroup _group(int id) => ProductSizeGroup(
  id: id,
  name: 'Group $id',
  code: 'G$id',
  genderId: null,
  isActive: true,
);

ProductSizeOption _size(int id, int groupId) => ProductSizeOption(
  id: id,
  groupId: groupId,
  name: 'Size $id',
  code: 'S$id',
  sortOrder: id,
  isActive: true,
);
