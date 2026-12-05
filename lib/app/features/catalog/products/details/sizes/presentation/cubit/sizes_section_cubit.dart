import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_snapshot_store.dart';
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
    this.currentProductTypeId,
    this.currentGenderIds = const {},
    this.proposedGroupIds = const {},
    this.proposedSizeIds = const {},
    this.pendingGroupIds = const {},
    this.pendingSizeIds = const {},
    this.showSuggestionComparison = false,
    this.failure,
  });

  final SizesLoadStatus status;
  final List<ProductSizeGroup> groups;
  final List<ProductSizeOption> sizes;
  final Set<int> selectedGroupIds;
  final Set<int> selectedSizeIds;
  final Set<int> variantSizeIds;
  final List<int> suggestedGroupIds;
  final int? currentProductTypeId;
  final Set<int> currentGenderIds;
  final Set<int> proposedGroupIds;
  final Set<int> proposedSizeIds;
  final Set<int> pendingGroupIds;
  final Set<int> pendingSizeIds;
  final bool showSuggestionComparison;
  final Failure? failure;
}

class SizesSectionCubit extends Cubit<SizesSectionState>
    implements ProductSection {
  SizesSectionCubit({
    required int productId,
    required SizesRepository repository,
    required ProductDetailsScope scope,
    required ProductPreviewSnapshotStore previewSnapshots,
  }) : _productId = productId,
       _repository = repository,
       _scope = scope,
       _previewSnapshots = previewSnapshots,
       super(const SizesSectionState()) {
    _latestIdentitySlice =
        _previewSnapshots.latest<IdentityPreviewSlice>();
    final latestVariants =
        _previewSnapshots.latest<VariantsPreviewSlice>();
    if (latestVariants != null) {
      _previewVariantSizeIds = _readVariantSizeIds(latestVariants);
    }
    _previewSubscription = _previewSnapshots.stream.listen(
        _onPreviewSlice,
        onDone: () {
          _previewSubscription = null;
          unawaited(close());
        },
    );
  }

  final int _productId;
  final SizesRepository _repository;
  final ProductDetailsScope _scope;
  final ProductPreviewSnapshotStore _previewSnapshots;
  Set<int> _baselineGroups = {};
  Set<int> _baselineSizes = {};
  Set<int> _databaseVariantSizeIds = {};
  Set<int> _previewVariantSizeIds = {};
  List<SizeGroupSuggestionLink> _suggestionLinks = const [];
  Map<int, String> _groupNames = const {};
  IdentityPreviewSlice? _latestIdentitySlice;
  StreamSubscription<ProductPreviewSlice>? _previewSubscription;
  Future<void>? _closeFuture;
  int _revision = 0;
  int _submittedRevision = 0;
  int _suggestionRequestId = 0;

  Future<void> load() async {
    emit(const SizesSectionState(status: SizesLoadStatus.loading));
    final result = await _repository.load(_productId);
    if (isClosed) return;
    final data = result.fold<SizesSectionData?>(
      (failure) {
        emit(SizesSectionState(status: SizesLoadStatus.error, failure: failure));
        return null;
      },
      (value) => value,
    );
    if (data == null) return;

    _baselineGroups = {...data.selectedGroupIds};
    _baselineSizes = {...data.selectedSizeIds};
    _databaseVariantSizeIds = {...data.variantSizeIds};
    _groupNames = {for (final group in data.groups) group.id: group.name};
    final identity = _latestIdentitySlice?.values;
    final productTypeId = identity != null &&
            identity.containsKey('product_type_id')
        ? _asInt(identity['product_type_id'])
        : data.productTypeId;
    final genderIds = identity != null && identity['gender_ids'] != null
        ? _asIntSet(identity['gender_ids'])
        : {...data.genderIds};

    Failure? suggestionFailure;
    if (productTypeId == null) {
      _suggestionLinks = const [];
    } else if (productTypeId == data.productTypeId) {
      _suggestionLinks = data.suggestionLinks;
    } else {
      final linksResult = await _repository.getSuggestionLinks(productTypeId);
      if (isClosed) return;
      linksResult.fold(
        (failure) {
          suggestionFailure = failure;
          _suggestionLinks = const [];
        },
        (links) => _suggestionLinks = links,
      );
    }

    emit(
      SizesSectionState(
        status: SizesLoadStatus.ready,
        groups: data.groups,
        sizes: data.sizes,
        selectedGroupIds: {...data.selectedGroupIds},
        selectedSizeIds: {...data.selectedSizeIds},
        variantSizeIds: _allVariantSizeIds,
        suggestedGroupIds: _resolveSuggestions(genderIds),
        currentProductTypeId: productTypeId,
        currentGenderIds: genderIds,
        failure: suggestionFailure,
      ),
    );
    _publish();
  }

  /// Refreshes central options after the CAT-07 route without resetting edits.
  Future<void> refreshCatalogOptions({
    int? createdGroupId,
    int? createdSizeId,
  }) async {
    final previous = state;
    if (previous.status != SizesLoadStatus.ready) return;
    final result = await _repository.load(_productId);
    if (isClosed) return;
    final data = result.fold<SizesSectionData?>(
      (failure) {
        emit(_copyState(previous, failure: failure));
        return null;
      },
      (value) => value,
    );
    if (data == null) return;

    _suggestionLinks = data.suggestionLinks;
    _databaseVariantSizeIds = {...data.variantSizeIds};
    _groupNames = {for (final group in data.groups) group.id: group.name};
    final identity = _latestIdentitySlice?.values;
    final productTypeId = identity != null &&
            identity.containsKey('product_type_id')
        ? _asInt(identity['product_type_id'])
        : data.productTypeId;
    final genderIds = identity != null && identity['gender_ids'] != null
        ? _asIntSet(identity['gender_ids'])
        : {...data.genderIds};
    Failure? suggestionFailure;
    if (productTypeId == null) {
      _suggestionLinks = const [];
    } else if (productTypeId != data.productTypeId) {
      final linksResult = await _repository.getSuggestionLinks(productTypeId);
      if (isClosed) return;
      linksResult.fold(
        (failure) {
          suggestionFailure = failure;
          _suggestionLinks = const [];
        },
        (links) => _suggestionLinks = links,
      );
    }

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
    emit(
      SizesSectionState(
        status: SizesLoadStatus.ready,
        groups: data.groups,
        sizes: data.sizes,
        selectedGroupIds: selectedGroups,
        selectedSizeIds: selectedSizes,
        variantSizeIds: _allVariantSizeIds,
        suggestedGroupIds: _resolveSuggestions(genderIds),
        currentProductTypeId: productTypeId,
        currentGenderIds: genderIds,
        proposedGroupIds: previous.proposedGroupIds,
        proposedSizeIds: previous.proposedSizeIds,
        pendingGroupIds: previous.pendingGroupIds,
        pendingSizeIds: previous.pendingSizeIds,
        showSuggestionComparison: previous.showSuggestionComparison,
        failure: suggestionFailure,
      ),
    );
    _publish();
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
    _publish();
  }

  @override
  void discard() {
    _revision++;
    emit(
      _copyState(
        state,
        selectedGroupIds: {..._baselineGroups},
        selectedSizeIds: {..._baselineSizes},
        pendingGroupIds: const {},
        pendingSizeIds: const {},
        showSuggestionComparison: false,
      ),
    );
    _publish();
  }

  void toggleGroup(int id, bool selected) {
    if (_scope.readOnly || state.status != SizesLoadStatus.ready) return;
    final groups = {...state.selectedGroupIds};
    final sizes = {...state.selectedSizeIds};
    if (selected) {
      groups.add(id);
    } else {
      final protected = state.sizes.any(
        (size) => size.groupId == id && _allVariantSizeIds.contains(size.id),
      );
      if (protected) return;
      groups.remove(id);
      sizes.removeAll(
        state.sizes.where((size) => size.groupId == id).map((size) => size.id),
      );
    }
    _emitSelection(groups, sizes);
  }

  void toggleSize(int id, bool selected) {
    if (_scope.readOnly || state.status != SizesLoadStatus.ready) return;
    final matches = state.sizes.where((size) => size.id == id);
    if (matches.isEmpty) return;
    final option = matches.first;
    if (selected &&
        (!option.isActive ||
            !state.groups.any(
              (group) => group.id == option.groupId && group.isActive,
            ))) {
      return;
    }
    final groups = {...state.selectedGroupIds};
    final sizes = {...state.selectedSizeIds};
    if (selected) {
      groups.add(option.groupId);
      sizes.add(id);
    } else {
      if (_allVariantSizeIds.contains(id)) return;
      sizes.remove(id);
    }
    _emitSelection(groups, sizes);
  }

  void toggleProposedGroup(int id, bool selected) {
    if (_scope.readOnly ||
        !state.showSuggestionComparison ||
        !state.proposedGroupIds.contains(id) ||
        !state.groups.any((group) => group.id == id && group.isActive)) {
      return;
    }
    final pending = {...state.pendingGroupIds};
    if (selected) {
      pending.add(id);
    } else {
      pending.remove(id);
    }
    final pendingSizes = {...state.pendingSizeIds}
      ..removeWhere((sizeId) => state.sizes.any(
        (size) => size.id == sizeId && size.groupId == id,
      ));
    emit(
      _copyState(
        state,
        pendingGroupIds: pending,
        pendingSizeIds: pendingSizes,
      ),
    );
  }

  void toggleProposedSize(int id, bool selected) {
    if (_scope.readOnly ||
        !state.showSuggestionComparison ||
        !state.proposedSizeIds.contains(id) ||
        _allVariantSizeIds.contains(id) ||
        !state.sizes.any((size) => size.id == id && size.isActive) ||
        !state.sizes.any(
          (size) =>
              size.id == id &&
              state.groups.any(
                (group) => group.id == size.groupId && group.isActive,
              ),
        )) {
      return;
    }
    final pending = {...state.pendingSizeIds};
    if (selected) {
      pending.add(id);
    } else {
      pending.remove(id);
    }
    emit(_copyState(state, pendingSizeIds: pending));
  }

  /// Applies only the additions explicitly checked by the user.
  void applyProposedAdditions() {
    if (_scope.readOnly || !state.showSuggestionComparison) return;
    final groups = {...state.selectedGroupIds};
    final sizes = {...state.selectedSizeIds};
    for (final groupId in state.pendingGroupIds) {
      if (state.groups.any(
        (group) => group.id == groupId && group.isActive,
      )) {
        groups.add(groupId);
      }
    }
    for (final sizeId in state.pendingSizeIds) {
      final matches = state.sizes.where(
        (size) => size.id == sizeId && size.isActive,
      );
      if (matches.isEmpty) continue;
      final size = matches.first;
      if (_allVariantSizeIds.contains(sizeId) ||
          !state.groups.any(
            (group) => group.id == size.groupId && group.isActive,
          )) {
        continue;
      }
      sizes.add(sizeId);
      groups.add(size.groupId);
    }
    _revision++;
    emit(
      _copyState(
        state,
        selectedGroupIds: groups,
        selectedSizeIds: sizes,
        pendingGroupIds: const {},
        pendingSizeIds: const {},
        showSuggestionComparison: false,
      ),
    );
    _publish();
  }

  void dismissSuggestionComparison() {
    emit(
      _copyState(
        state,
        pendingGroupIds: const {},
        pendingSizeIds: const {},
        showSuggestionComparison: false,
      ),
    );
  }

  void _emitSelection(Set<int> groups, Set<int> sizes) {
    _revision++;
    emit(
      _copyState(
        state,
        selectedGroupIds: groups,
        selectedSizeIds: sizes,
        clearFailure: true,
      ),
    );
    _publish();
  }

  void _onPreviewSlice(ProductPreviewSlice slice) {
    if (slice is IdentityPreviewSlice) {
      _latestIdentitySlice = slice;
      if (state.status == SizesLoadStatus.ready) {
        _applyIdentity(slice);
      }
    } else if (slice is VariantsPreviewSlice) {
      _previewVariantSizeIds = _readVariantSizeIds(slice);
      if (state.status == SizesLoadStatus.ready) {
        emit(_copyState(state, variantSizeIds: _allVariantSizeIds));
      }
    }
  }

  void _applyIdentity(IdentityPreviewSlice slice) {
    final values = slice.values;
    if (!values.containsKey('product_type_id') ||
        !values.containsKey('gender_ids')) {
      return;
    }
    final productTypeId = _asInt(values['product_type_id']);
    final genderIds = _asIntSet(values['gender_ids']);
    if (productTypeId == state.currentProductTypeId &&
        _same(genderIds, state.currentGenderIds)) {
      return;
    }
    if (productTypeId != state.currentProductTypeId && productTypeId != null) {
      final requestId = ++_suggestionRequestId;
      unawaited(_loadSuggestionsForIdentity(
        slice,
        productTypeId,
        requestId,
      ));
      return;
    }
    _suggestionRequestId++;
    _suggestionLinks = const [];
    _emitIdentityChanges(productTypeId, genderIds);
  }

  Future<void> _loadSuggestionsForIdentity(
    IdentityPreviewSlice slice,
    int productTypeId,
    int requestId,
  ) async {
    final requestedGenderIds = _asIntSet(slice.values['gender_ids']);
    final result = await _repository.getSuggestionLinks(productTypeId);
    final latestValues = _latestIdentitySlice?.values;
    if (isClosed ||
        requestId != _suggestionRequestId ||
        latestValues == null ||
        _asInt(latestValues['product_type_id']) != productTypeId ||
        !_same(_asIntSet(latestValues['gender_ids']), requestedGenderIds)) {
      return;
    }
    result.fold(
      (failure) {
        _suggestionLinks = const [];
        final values = slice.values;
        final genderIds = _asIntSet(values['gender_ids']);
        emit(
          SizesSectionState(
            status: state.status,
            groups: state.groups,
            sizes: state.sizes,
            selectedGroupIds: state.selectedGroupIds,
            selectedSizeIds: state.selectedSizeIds,
            variantSizeIds: state.variantSizeIds,
            suggestedGroupIds: const [],
            currentProductTypeId: productTypeId,
            currentGenderIds: genderIds,
            failure: failure,
          ),
        );
        _publish();
      },
      (links) {
        _suggestionLinks = links;
        _emitIdentityChanges(
          productTypeId,
          _asIntSet(slice.values['gender_ids']),
        );
      },
    );
  }

  void _emitIdentityChanges(int? productTypeId, Set<int> genderIds) {
    final suggested = _resolveSuggestions(genderIds);
    final activeGroupIds = state.groups
        .where((group) => group.isActive)
        .map((group) => group.id)
        .toSet();
    final proposedGroups = suggested
        .where(
          (id) =>
              activeGroupIds.contains(id) &&
              !state.selectedGroupIds.contains(id),
        )
        .toSet();
    final proposedSizes = state.sizes
        .where(
          (size) =>
              suggested.contains(size.groupId) &&
              activeGroupIds.contains(size.groupId) &&
              size.isActive &&
              !state.selectedSizeIds.contains(size.id),
        )
        .map((size) => size.id)
        .toSet();
    final showComparison = state.selectedSizeIds.isNotEmpty &&
        (proposedGroups.isNotEmpty || proposedSizes.isNotEmpty);

    emit(
      SizesSectionState(
        status: state.status,
        groups: state.groups,
        sizes: state.sizes,
        selectedGroupIds: state.selectedGroupIds,
        selectedSizeIds: state.selectedSizeIds,
        variantSizeIds: state.variantSizeIds,
        suggestedGroupIds: suggested,
        currentProductTypeId: productTypeId,
        currentGenderIds: genderIds,
        proposedGroupIds: proposedGroups,
        proposedSizeIds: proposedSizes,
        showSuggestionComparison: showComparison,
      ),
    );
    _publish();
  }

  List<int> _resolveSuggestions(Set<int> genderIds) =>
      const SizeGroupSuggestionResolver().resolve(
        selectedGenderIds: genderIds,
        links: _suggestionLinks,
        groupNames: _groupNames,
      );

  Set<int> _readVariantSizeIds(VariantsPreviewSlice slice) {
    final ids = <int>{};
    for (final variant in slice.values) {
      final id = _asInt(variant['size_id']);
      if (id != null) ids.add(id);
    }
    return ids;
  }

  Set<int> get _allVariantSizeIds => {
    ..._databaseVariantSizeIds,
    ..._previewVariantSizeIds,
  };

  String _groupName(int groupId) {
    for (final group in state.groups) {
      if (group.id == groupId) return group.name;
    }
    return '';
  }

  void _publish() {
    final hub = _scope.previewHub;
    if (hub == null) return;
    hub.publish(
      SizesPreviewSlice([
        for (final size in state.sizes)
          if (state.selectedSizeIds.contains(size.id))
            {
              'size_id': size.id,
              'name': size.name,
              'code': size.code,
              'group_id': size.groupId,
              'group_name': _groupName(size.groupId),
              'sort_order': size.sortOrder,
            },
      ]),
    );
    hub.publish(StepStatusSlice(4, state.selectedSizeIds.isNotEmpty, 0));
  }

  SizesSectionState _copyState(
    SizesSectionState source, {
    SizesLoadStatus? status,
    List<ProductSizeGroup>? groups,
    List<ProductSizeOption>? sizes,
    Set<int>? selectedGroupIds,
    Set<int>? selectedSizeIds,
    Set<int>? variantSizeIds,
    List<int>? suggestedGroupIds,
    int? currentProductTypeId,
    Set<int>? currentGenderIds,
    Set<int>? proposedGroupIds,
    Set<int>? proposedSizeIds,
    Set<int>? pendingGroupIds,
    Set<int>? pendingSizeIds,
    bool? showSuggestionComparison,
    Failure? failure,
    bool clearFailure = false,
  }) => SizesSectionState(
    status: status ?? source.status,
    groups: groups ?? source.groups,
    sizes: sizes ?? source.sizes,
    selectedGroupIds: selectedGroupIds ?? source.selectedGroupIds,
    selectedSizeIds: selectedSizeIds ?? source.selectedSizeIds,
    variantSizeIds: variantSizeIds ?? source.variantSizeIds,
    suggestedGroupIds: suggestedGroupIds ?? source.suggestedGroupIds,
    currentProductTypeId: currentProductTypeId ?? source.currentProductTypeId,
    currentGenderIds: currentGenderIds ?? source.currentGenderIds,
    proposedGroupIds: proposedGroupIds ?? source.proposedGroupIds,
    proposedSizeIds: proposedSizeIds ?? source.proposedSizeIds,
    pendingGroupIds: pendingGroupIds ?? source.pendingGroupIds,
    pendingSizeIds: pendingSizeIds ?? source.pendingSizeIds,
    showSuggestionComparison:
        showSuggestionComparison ?? source.showSuggestionComparison,
    failure: clearFailure ? null : failure ?? source.failure,
  );

  int? _asInt(Object? value) =>
      value is int ? value : int.tryParse(value?.toString() ?? '');

  Set<int> _asIntSet(Object? value) {
    if (value is! Iterable<Object?>) return {};
    return {
      for (final item in value)
        if (_asInt(item) case final id?) id,
    };
  }

  static bool _same(Set<int> a, Set<int> b) =>
      a.length == b.length && a.containsAll(b);

  @override
  Future<void> close() {
    final existing = _closeFuture;
    if (existing != null) return existing;
    final subscription = _previewSubscription;
    _previewSubscription = null;
    if (subscription != null) {
      unawaited(subscription.cancel());
    }
    final closing = super.close();
    _closeFuture = closing;
    return closing;
  }
}
