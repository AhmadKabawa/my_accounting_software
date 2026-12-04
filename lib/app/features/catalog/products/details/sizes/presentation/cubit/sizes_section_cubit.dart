import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_result.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/domain/size_suggestion_resolver.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/domain/sizes_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/domain/sizes_section_data.dart';

enum SizesLoadStatus { initial, loading, ready, error }

class SizesSectionState {
  const SizesSectionState({
    this.status = SizesLoadStatus.initial,
    this.groups = const [],
    this.sizes = const [],
    this.selectedGroupIds = const {},
    this.selectedSizeIds = const {},
    this.variantSizeIds = const {},
    this.suggestedGroupIds = const [],
    this.failure,
  });
  final SizesLoadStatus status;
  final List<ProductSizeGroup> groups;
  final List<ProductSizeOption> sizes;
  final Set<int> selectedGroupIds;
  final Set<int> selectedSizeIds;
  final Set<int> variantSizeIds;
  final List<int> suggestedGroupIds;
  final Failure? failure;
}

class SizesSectionCubit extends Cubit<SizesSectionState>
    implements ProductSection {
  SizesSectionCubit({
    required int productId,
    required SizesRepository repository,
    required ProductDetailsScope scope,
  }) : _productId = productId,
       _repository = repository,
       _scope = scope,
       super(const SizesSectionState());

  final int _productId;
  final SizesRepository _repository;
  final ProductDetailsScope _scope;
  Set<int> _baselineGroups = {};
  Set<int> _baselineSizes = {};
  int _revision = 0;
  int _submittedRevision = 0;

  Future<void> load() async {
    emit(const SizesSectionState(status: SizesLoadStatus.loading));
    final result = await _repository.load(_productId);
    if (isClosed) return;
    result.fold(
      (failure) => emit(
        SizesSectionState(status: SizesLoadStatus.error, failure: failure),
      ),
      (data) {
        _baselineGroups = {...data.selectedGroupIds};
        _baselineSizes = {...data.selectedSizeIds};
        final suggested = const SizeGroupSuggestionResolver().resolve(
          selectedGenderIds: data.genderIds,
          links: data.suggestionLinks,
        );
        emit(
          SizesSectionState(
            status: SizesLoadStatus.ready,
            groups: data.groups,
            sizes: data.sizes,
            selectedGroupIds: {...data.selectedGroupIds},
            selectedSizeIds: {...data.selectedSizeIds},
            variantSizeIds: {...data.variantSizeIds},
            suggestedGroupIds: suggested,
          ),
        );
      },
    );
  }

  /// Refreshes catalog options without resetting the user's dirty product draft.
  Future<void> refreshCatalogOptions({
    int? createdGroupId,
    int? createdSizeId,
  }) async {
    final previous = state;
    if (previous.status != SizesLoadStatus.ready) return;
    final result = await _repository.load(_productId);
    if (isClosed) return;
    result.fold(
      (failure) => emit(
        SizesSectionState(
          status: SizesLoadStatus.ready,
          groups: previous.groups,
          sizes: previous.sizes,
          selectedGroupIds: previous.selectedGroupIds,
          selectedSizeIds: previous.selectedSizeIds,
          variantSizeIds: previous.variantSizeIds,
          suggestedGroupIds: previous.suggestedGroupIds,
          failure: failure,
        ),
      ),
      (data) {
        final selectedGroups = {...previous.selectedGroupIds};
        final selectedSizes = {...previous.selectedSizeIds};
        if (createdGroupId != null &&
            data.groups.any((group) => group.id == createdGroupId)) {
          selectedGroups.add(createdGroupId);
        }
        if (createdSizeId != null) {
          final created = data.sizes.where((size) => size.id == createdSizeId);
          if (created.isNotEmpty) {
            selectedSizes.add(createdSizeId);
            selectedGroups.add(created.first.groupId);
          }
        }
        final suggested = const SizeGroupSuggestionResolver().resolve(
          selectedGenderIds: data.genderIds,
          links: data.suggestionLinks,
        );
        emit(
          SizesSectionState(
            status: SizesLoadStatus.ready,
            groups: data.groups,
            sizes: data.sizes,
            selectedGroupIds: selectedGroups,
            selectedSizeIds: selectedSizes,
            variantSizeIds: data.variantSizeIds,
            suggestedGroupIds: suggested,
          ),
        );
      },
    );
  }

  @override
  ProductSectionKey get sectionKey => ProductSectionKey.sizeGroups;
  @override
  bool get isDirty =>
      !_same(_baselineGroups, state.selectedGroupIds) ||
      !_same(_baselineSizes, state.selectedSizeIds);
  @override
  int get dirtyChanges =>
      _baselineGroups.difference(state.selectedGroupIds).length +
      state.selectedGroupIds.difference(_baselineGroups).length +
      _baselineSizes.difference(state.selectedSizeIds).length +
      state.selectedSizeIds.difference(_baselineSizes).length;
  @override
  List<SectionIssue> validate() => const [];

  @override
  Map<String, Object?> buildPayload() {
    _submittedRevision = _revision;
    final groups = state.selectedGroupIds.toList()..sort();
    final sizes = state.selectedSizeIds.toList()..sort();
    return {
      'size_groups': [
        for (var i = 0; i < groups.length; i++)
          {'size_group_id': groups[i], 'is_default': i == 0, 'sort_order': i},
      ],
      'sizes': [
        for (var i = 0; i < sizes.length; i++)
          {'size_id': sizes[i], 'is_additional': false, 'sort_order': i},
      ],
    };
  }

  @override
  void onSaved(
    ProductDefinitionSaveResult result, {
    required Map<String, Object?> submittedPayload,
  }) {
    if (_revision != _submittedRevision) return;
    _baselineGroups = {...state.selectedGroupIds};
    _baselineSizes = {...state.selectedSizeIds};
  }

  @override
  void discard() {
    _revision++;
    emit(
      SizesSectionState(
        status: state.status,
        groups: state.groups,
        sizes: state.sizes,
        selectedGroupIds: {..._baselineGroups},
        selectedSizeIds: {..._baselineSizes},
        variantSizeIds: state.variantSizeIds,
        suggestedGroupIds: state.suggestedGroupIds,
      ),
    );
  }

  void toggleGroup(int id, bool selected) {
    if (_scope.readOnly || state.status != SizesLoadStatus.ready) return;
    final groups = {...state.selectedGroupIds};
    final sizes = {...state.selectedSizeIds};
    if (selected) {
      groups.add(id);
    } else {
      final protected = state.sizes.any(
        (size) => size.groupId == id && state.variantSizeIds.contains(size.id),
      );
      if (protected) return;
      groups.remove(id);
      sizes.removeAll(
        state.sizes.where((size) => size.groupId == id).map((size) => size.id),
      );
    }
    _emit(groups, sizes);
  }

  void toggleSize(int id, bool selected) {
    if (_scope.readOnly || state.status != SizesLoadStatus.ready) return;
    final matches = state.sizes.where((size) => size.id == id);
    if (matches.isEmpty) return;
    final option = matches.first;
    final groups = {...state.selectedGroupIds};
    final sizes = {...state.selectedSizeIds};
    if (selected) {
      groups.add(option.groupId);
      sizes.add(id);
    } else {
      if (state.variantSizeIds.contains(id)) return;
      sizes.remove(id);
    }
    _emit(groups, sizes);
  }

  void _emit(Set<int> groups, Set<int> sizes) {
    _revision++;
    emit(
      SizesSectionState(
        status: state.status,
        groups: state.groups,
        sizes: state.sizes,
        selectedGroupIds: groups,
        selectedSizeIds: sizes,
        variantSizeIds: state.variantSizeIds,
        suggestedGroupIds: state.suggestedGroupIds,
      ),
    );
  }

  static bool _same(Set<int> a, Set<int> b) =>
      a.length == b.length && a.containsAll(b);
}
