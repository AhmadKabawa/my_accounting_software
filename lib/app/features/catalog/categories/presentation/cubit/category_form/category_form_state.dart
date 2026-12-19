import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/categories/domain/entity/category_tree.dart';

class CategoryFormState extends Equatable {
  const CategoryFormState({
    this.parentId,
    this.name = '',
    this.slug = '',
    this.description = '',
    this.image = '',
    this.sortOrder = '0',
    this.slugManuallyEdited = false,
    this.isActive = true,
    this.saving = false,
    this.tree,
    this.treeLoading = false,
    this.treeFailure,
    this.errors = const {},
  });

  final int? parentId;
  final String name;
  final String slug;
  final String description;
  final String image;
  final String sortOrder;
  final bool slugManuallyEdited;
  final bool isActive;
  final bool saving;
  final CategoryTree? tree;
  final bool treeLoading;
  final Failure? treeFailure;
  final Map<String, String?> errors;

  bool get isValid => errors.values.every((message) => message == null);

  String? errorFor(String field) => errors[field];

  CategoryFormState copyWith({
    int? parentId,
    bool clearParent = false,
    String? name,
    String? slug,
    String? description,
    String? image,
    String? sortOrder,
    bool? slugManuallyEdited,
    bool? isActive,
    bool? saving,
    CategoryTree? tree,
    bool? treeLoading,
    Failure? treeFailure,
    bool clearTreeFailure = false,
    Map<String, String?>? errors,
  }) => CategoryFormState(
    parentId: clearParent ? null : parentId ?? this.parentId,
    name: name ?? this.name,
    slug: slug ?? this.slug,
    description: description ?? this.description,
    image: image ?? this.image,
    sortOrder: sortOrder ?? this.sortOrder,
    slugManuallyEdited: slugManuallyEdited ?? this.slugManuallyEdited,
    isActive: isActive ?? this.isActive,
    saving: saving ?? this.saving,
    tree: tree ?? this.tree,
    treeLoading: treeLoading ?? this.treeLoading,
    treeFailure: clearTreeFailure ? null : treeFailure ?? this.treeFailure,
    errors: errors ?? this.errors,
  );

  @override
  List<Object?> get props => [
    parentId,
    name,
    slug,
    description,
    image,
    sortOrder,
    slugManuallyEdited,
    isActive,
    saving,
    tree,
    treeLoading,
    treeFailure,
    errors,
  ];
}
