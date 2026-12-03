import 'size_suggestion_resolver.dart';

class ProductSizeGroup {
  const ProductSizeGroup({
    required this.id,
    required this.name,
    required this.code,
    required this.genderId,
    required this.isActive,
  });
  final int id;
  final String name;
  final String code;
  final int? genderId;
  final bool isActive;
}

class ProductSizeOption {
  const ProductSizeOption({
    required this.id,
    required this.groupId,
    required this.name,
    required this.code,
    required this.sortOrder,
    required this.isActive,
  });
  final int id;
  final int groupId;
  final String name;
  final String code;
  final int sortOrder;
  final bool isActive;
}

class SizesSectionData {
  const SizesSectionData({
    required this.groups,
    required this.sizes,
    required this.selectedGroupIds,
    required this.selectedSizeIds,
    required this.variantSizeIds,
    required this.productTypeId,
    required this.genderIds,
    required this.suggestionLinks,
  });
  final List<ProductSizeGroup> groups;
  final List<ProductSizeOption> sizes;
  final Set<int> selectedGroupIds;
  final Set<int> selectedSizeIds;
  final Set<int> variantSizeIds;
  final int? productTypeId;
  final Set<int> genderIds;
  final List<SizeGroupSuggestionLink> suggestionLinks;
}
