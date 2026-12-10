import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/product_categories_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/localization/product_basic_keys.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/domain/basic_sections_loader.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_result.dart';

class ProductCategoriesSection extends Cubit<ProductCategoriesState>
    implements ProductSection {
  ProductCategoriesSection({required this.loader})
    : super(const ProductCategoriesState()) {
    unawaited(_load());
  }

  final BasicSectionsLoader loader;
  Set<int> _baselineCategoryIds = const {};
  Set<int> _baselineGenderIds = const {};
  Map<int, String> _baselineCategoryNames = const {};
  Map<int, String>? _submittedCategoryNames;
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
        _baselineCategoryNames = Map.unmodifiable(names);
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

  void setCategories(Set<int> ids, Map<int, String> names, int? primaryId) {
    int? resolvedPrimary;
    if (primaryId != null && ids.contains(primaryId)) {
      resolvedPrimary = primaryId;
    } else if (ids.length == 1) {
      resolvedPrimary = ids.first;
    }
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
  List<SectionIssue> validate() =>
      state.categoryIds.isNotEmpty && state.primaryCategoryId == null
      ? const [
          SectionIssue(
            sectionKey: ProductSectionKey.categories,
            fieldKey: 'primary_category_id',
            messageKey: ProductBasicKeys.primaryCategoryRequired,
          ),
        ]
      : const [];

  @override
  Map<String, Object?> buildPayload() {
    _submittedCategoryNames = Map.unmodifiable(state.categoryNames);
    return {
      'categories': [
        for (final id in state.categoryIds)
          {'category_id': id, 'is_primary': id == state.primaryCategoryId},
      ],
      'genders': state.genderIds.toList(growable: false),
    };
  }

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
      _baselineCategoryNames = _submittedCategoryNames ?? state.categoryNames;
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
    _submittedCategoryNames = null;
    onChanged?.call();
  }

  @override
  void discard() {
    final ids = Set<int>.from(_baselineCategoryIds);
    final names = <int, String>{
      for (final entry in _baselineCategoryNames.entries)
        if (ids.contains(entry.key)) entry.key: entry.value,
    };
    _submittedCategoryNames = null;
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
