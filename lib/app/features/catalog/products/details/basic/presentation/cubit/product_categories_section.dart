import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/domain/basic_sections_loader.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_result.dart';

class ProductCategoriesState {
  const ProductCategoriesState({
    this.loading = true,
    this.failure,
    this.categories = const [],
    this.genders = const [],
    this.categoryIds = const {},
    this.categoryNames = const {},
    this.genderIds = const {},
    this.primaryCategoryId,
  });

  final bool loading;
  final Failure? failure;
  final List<CatalogLookup> categories;
  final List<CatalogLookup> genders;
  final Set<int> categoryIds;
  final Map<int, String> categoryNames;
  final Set<int> genderIds;
  final int? primaryCategoryId;

  ProductCategoriesState copyWith({
    bool? loading,
    Failure? failure,
    bool clearFailure = false,
    List<CatalogLookup>? categories,
    List<CatalogLookup>? genders,
    Set<int>? categoryIds,
    Map<int, String>? categoryNames,
    Set<int>? genderIds,
    int? primaryCategoryId,
    bool clearPrimary = false,
  }) => ProductCategoriesState(
    loading: loading ?? this.loading,
    failure: clearFailure ? null : failure ?? this.failure,
    categories: categories ?? this.categories,
    genders: genders ?? this.genders,
    categoryIds: categoryIds ?? this.categoryIds,
    categoryNames: categoryNames ?? this.categoryNames,
    genderIds: genderIds ?? this.genderIds,
    primaryCategoryId: clearPrimary
        ? null
        : primaryCategoryId ?? this.primaryCategoryId,
  );
}

class ProductCategoriesSection extends Cubit<ProductCategoriesState>
    implements ProductSection {
  ProductCategoriesSection({required this.loader})
    : super(const ProductCategoriesState()) {
    unawaited(_load());
  }

  final BasicSectionsLoader loader;
  Set<int> _baselineCategoryIds = const {};
  Set<int> _baselineGenderIds = const {};
  int? _baselinePrimaryId;
  VoidCallback? onChanged;

  @override
  ProductSectionKey get sectionKey => ProductSectionKey.categories;

  @override
  bool get isDirty =>
      !setEquals(state.categoryIds, _baselineCategoryIds) ||
      !setEquals(state.genderIds, _baselineGenderIds) ||
      state.primaryCategoryId != _baselinePrimaryId;

  @override
  int get dirtyChanges =>
      (setEquals(state.categoryIds, _baselineCategoryIds) ? 0 : 1) +
      (setEquals(state.genderIds, _baselineGenderIds) ? 0 : 1) +
      (state.primaryCategoryId == _baselinePrimaryId ? 0 : 1);

  Future<void> _load() async {
    final result = await loader.load();
    if (isClosed) return;
    result.fold(
      (failure) => emit(state.copyWith(loading: false, failure: failure)),
      (data) {
        final ids = data.categories.map((item) => item.id).toSet();
        final names = {for (final item in data.categories) item.id: item.name};
        final genderIds = data.genders.map((item) => item.id).toSet();
        _baselineCategoryIds = ids;
        _baselineGenderIds = genderIds;
        _baselinePrimaryId = data.primaryCategoryId;
        emit(
          ProductCategoriesState(
            loading: false,
            categories: data.categories,
            genders: data.genders,
            categoryIds: ids,
            categoryNames: names,
            genderIds: genderIds,
            primaryCategoryId: data.primaryCategoryId,
          ),
        );
        onChanged?.call();
      },
    );
  }

  Future<void> reload() async {
    emit(state.copyWith(loading: true));
    final result = await loader.reload();
    if (isClosed) return;
    result.fold(
      (failure) => emit(state.copyWith(loading: false, failure: failure)),
      (data) {
        final ids = data.categories.map((item) => item.id).toSet();
        final names = {for (final item in data.categories) item.id: item.name};
        final genderIds = data.genders.map((item) => item.id).toSet();
        _baselineCategoryIds = ids;
        _baselineGenderIds = genderIds;
        _baselinePrimaryId = data.primaryCategoryId;
        emit(ProductCategoriesState(
          loading: false,
          categories: data.categories,
          genders: data.genders,
          categoryIds: ids,
          categoryNames: names,
          genderIds: genderIds,
          primaryCategoryId: data.primaryCategoryId,
        ));
        onChanged?.call();
      },
    );
  }

  void setCategories(
    Set<int> ids,
    Map<int, String> names,
    int? primaryId,
  ) {
    final resolvedPrimary = primaryId != null && ids.contains(primaryId)
        ? primaryId
        : (ids.isEmpty ? null : ids.first);
    emit(
      state.copyWith(
        categoryIds: Set.unmodifiable(ids),
        categoryNames: Map.unmodifiable(names),
        primaryCategoryId: resolvedPrimary,
        clearPrimary: resolvedPrimary == null,
        clearFailure: true,
      ),
    );
    onChanged?.call();
  }

  void setPrimaryCategory(int? id) {
    if (id != null && !state.categoryIds.contains(id)) return;
    emit(
      state.copyWith(
        primaryCategoryId: id,
        clearPrimary: id == null,
        clearFailure: true,
      ),
    );
    onChanged?.call();
  }

  void setGenders(Set<int> ids) {
    emit(state.copyWith(genderIds: Set.unmodifiable(ids), clearFailure: true));
    onChanged?.call();
  }

  @override
  List<SectionIssue> validate() {
    final primary = state.primaryCategoryId;
    if (primary != null && !state.categoryIds.contains(primary)) {
      return const [];
    }
    return const [];
  }

  @override
  Map<String, Object?> buildPayload() => {
    'categories': [
      for (final id in state.categoryIds)
        {'category_id': id, 'is_primary': id == state.primaryCategoryId},
    ],
    'genders': state.genderIds.toList(growable: false),
  };

  @override
  void onSaved(
    ProductDefinitionSaveResult result, {
    required Map<String, Object?> submittedPayload,
  }) {
    final categoryRows = submittedPayload['categories'];
    if (categoryRows is List) {
      _baselineCategoryIds = {
        for (final row in categoryRows)
          if (row is Map<String, Object?> && row['category_id'] is int)
            row['category_id'] as int,
      };
      _baselinePrimaryId = null;
      for (final row in categoryRows) {
        if (row is Map<String, Object?> && row['is_primary'] == true) {
          _baselinePrimaryId = row['category_id'] as int?;
          break;
        }
      }
    }
    final genderRows = submittedPayload['genders'];
    if (genderRows is List) {
      _baselineGenderIds = genderRows.whereType<int>().toSet();
    }
    onChanged?.call();
  }

  @override
  void discard() {
    final ids = Set<int>.from(_baselineCategoryIds);
    final names = <int, String>{
      for (final item in state.categories)
        if (ids.contains(item.id)) item.id: item.name,
    };
    emit(
      state.copyWith(
        categoryIds: ids,
        categoryNames: names,
        genderIds: Set<int>.from(_baselineGenderIds),
        primaryCategoryId: _baselinePrimaryId,
        clearPrimary: _baselinePrimaryId == null,
      ),
    );
    onChanged?.call();
  }
}
