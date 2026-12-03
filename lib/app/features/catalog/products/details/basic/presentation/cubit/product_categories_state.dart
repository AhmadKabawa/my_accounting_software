import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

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
