class ProductDescriptiveData {
  const ProductDescriptiveData({
    required this.ageGroups,
    required this.seasons,
    required this.collections,
    required this.sports,
    required this.tags,
    required this.materials,
    required this.fabrics,
    required this.careInstructions,
  });

  final List<int> ageGroups;
  final List<int> seasons;
  final List<int> collections;
  final List<int> sports;
  final List<int> tags;
  final List<Map<String, Object?>> materials;
  final List<Map<String, Object?>> fabrics;
  final List<Map<String, Object?>> careInstructions;
}
