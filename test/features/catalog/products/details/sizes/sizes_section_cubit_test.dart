import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/domain/size_suggestion_resolver.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/domain/sizes_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/domain/sizes_section_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/presentation/cubit/sizes_section_cubit.dart';

void main() {
  test('refreshes catalog options without resetting the dirty product draft', () async {
    final repository = _SizesRepository([
      _data(
        groups: const [_group(1), _group(2)],
        sizes: const [_size(11, 1), _size(12, 1)],
        selectedGroups: const {1},
        selectedSizes: const {11},
      ),
      _data(
        groups: const [_group(1), _group(2), _group(3)],
        sizes: const [_size(11, 1), _size(12, 1), _size(30, 3)],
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
  });
}

class _SizesRepository implements SizesRepository {
  _SizesRepository(this._data);
  final List<SizesSectionData> _data;
  int _index = 0;

  @override
  Future<Either<Failure, SizesSectionData>> load(int productId) async =>
      Right(_data[_index++]);
}

SizesSectionData _data({
  required List<ProductSizeGroup> groups,
  required List<ProductSizeOption> sizes,
  required Set<int> selectedGroups,
  required Set<int> selectedSizes,
}) => SizesSectionData(
  groups: groups,
  sizes: sizes,
  selectedGroupIds: selectedGroups,
  selectedSizeIds: selectedSizes,
  variantSizeIds: const {},
  productTypeId: 1,
  genderIds: const {},
  suggestionLinks: const [],
);

const ProductSizeGroup _group(int id) => ProductSizeGroup(
  id: id,
  name: 'Group $id',
  code: 'G$id',
  genderId: null,
  isActive: true,
);

const ProductSizeOption _size(int id, int groupId) => ProductSizeOption(
  id: id,
  groupId: groupId,
  name: 'Size $id',
  code: 'S$id',
  sortOrder: id,
  isActive: true,
);
